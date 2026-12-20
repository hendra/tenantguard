# frozen_string_literal: true

module TenantGuard
  module Instrumentation
    class QueryTracker
      attr_reader :violations

      def initialize(config = TenantGuard.configuration)
        @config = config
        @violations = []
        @subscribed = false
        @subscriber = nil
      end

      def enabled?
        @config.runtime_mode != :disabled
      end

      def subscribe!
        return false unless enabled?
        return true if @subscribed
        return false unless defined?(ActiveSupport::Notifications)

        @subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |*args|
          event = ActiveSupport::Notifications::Event.new(*args)
          handle_event(event)
        end
        @subscribed = true
      rescue StandardError
        false
      end

      def unsubscribe!
        return unless @subscribed && @subscriber
        ActiveSupport::Notifications.unsubscribe(@subscriber) if defined?(ActiveSupport::Notifications)
        @subscribed = false
        @subscriber = nil
      end

      def handle_event(event)
        return unless enabled?

        payload = event.payload || {}
        sql = payload[:sql].to_s
        name = payload[:name].to_s
        return if skip?(name, sql)

        tenant = Context.current_tenant
        table = extract_table(sql)
        protected = protected_table?(table, payload_name: name, sql: sql)

        if protected && tenant.nil?
          record_violation(
            type: "missing_tenant_context",
            message: "Query on protected table `#{table || name}` executed without tenant context.",
            sql_name: name,
            table: table,
            sql: sql
          )
        end

        # Cross-tenant detection: if SQL includes tenant column with a different literal/value hint
        # we cannot safely parse bind values; we do a conservative check only when explicit tenant id appears.
        if protected && tenant && tenant_mismatch?(sql, tenant[:id], payload: payload)
          record_violation(
            type: "cross_tenant_query",
            message: "Query on protected table `#{table || name}` appears to reference a different tenant than current context.",
            sql_name: name,
            table: table,
            sql: sql
          )
        end
      end

      def record_violation(type:, message:, sql_name: nil, table: nil, sql: nil)
        violation = {
          "type" => type,
          "message" => message,
          "sql_name" => sql_name,
          "table" => table,
          "tenant_id" => Context.current_tenant_id,
          "sql" => sql
        }
        @violations << violation
        case @config.runtime_mode
        when :strict
          raise TenantMismatchError, message if type == "cross_tenant_query"
          raise MissingTenantContextError, message if type == "missing_tenant_context"
        when :report
          @config.logger&.warn("[TenantGuard] #{type}: #{message}")
        end
        violation
      end

      private

      def skip?(name, sql)
        return true if name == "SCHEMA" || name == "TRANSACTION"
        return true if sql.empty?

        sql.start_with?("PRAGMA", "BEGIN", "COMMIT", "ROLLBACK", "SAVEPOINT", "RELEASE")
      end

      def extract_table(sql)
        m = sql.match(/\b(?:from|update|into|join)\s+["`]?([a-zA-Z0-9_]+)["`]?/i)
        m && m[1]
      end

      def protected_table?(table, payload_name: nil, sql: nil)
        names = @config.protected_model_names
        return false if names.empty?

        # Match by payload name like "RuntimeProject Load"
        if payload_name
          model_from_payload = payload_name.to_s.sub(/\s+(Load|Pluck|Exists\?|Count|Update|Delete|Destroy|Create).*\z/, "")
          return true if names.include?(model_from_payload)
        end

        return false unless table

        # Best-effort: map configured protected model names to underscored/pluralized table names.
        names.any? do |n|
          u = underscore(n)
          table == u || table == "#{u}s" || table == u.sub(/y\z/, "ies") || table.end_with?("_#{u}s") || table.end_with?("_#{u}")
        end
      end

      def tenant_mismatch?(sql, current_id, payload: nil)
        col = @config.normalized_tenant_column.to_s
        # conservative: look for `col = <number>` or `col = '<uuid>'` patterns
        # only flag when a different literal is present and current id is present nowhere?
        # We avoid false positives by only flagging when we find a literal different from current.
        return false unless sql.match?(/\b#{Regexp.escape(col)}\b/i)

        literals = sql.scan(/\b#{Regexp.escape(col)}\s*=\s*'?([0-9a-fA-F-]+)'?/i).flatten
        # Also inspect bound params when available (ActiveRecord uses type_casted_binds)
        if literals.empty? && payload
          binds = Array(payload[:type_casted_binds])
          # type_casted_binds may be a proc-like in some AR versions; handle common cases
          binds = binds.call if binds.respond_to?(:call) && !binds.is_a?(Array)
          Array(binds).each do |b|
            # binds may be arrays [attr, value] or just values
            val = b.is_a?(Array) ? b.last : b
            # only consider scalar values that could be tenant ids
            literals << val.to_s if val.is_a?(Integer) || val.is_a?(String) || val.is_a?(Numeric)
          end
          # If we got binds but couldn't confidently map to tenant column, avoid guessing.
          # Only use bind-based detection when SQL has exactly one tenant-column comparison and one candidate.
          if literals.any?
            tenant_refs = sql.scan(/\b#{Regexp.escape(col)}\b/i).length
            return false unless tenant_refs == 1 && literals.size == 1
          end
        end
        return false if literals.empty?

        current = current_id.to_s
        literals.any? { |lit| lit.to_s != current }
      end

      def underscore(name)
        name.to_s
            .gsub("::", "/")
            .gsub(/([A-Z]+)([A-Z][a-z])/, '\1_\2')
            .gsub(/([a-z\d])([A-Z])/, '\1_\2')
            .tr("-", "_")
            .downcase
            .split("/")
            .last
      end
    end
  end
end
