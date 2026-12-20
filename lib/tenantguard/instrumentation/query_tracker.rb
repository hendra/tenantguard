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

        sql = event.payload[:sql].to_s
        name = event.payload[:name].to_s
        return if skip?(name, sql)

        tenant = Context.current_tenant
        table = extract_table(sql)
        protected = protected_table?(table)

        if protected && tenant.nil?
          record_violation(
            type: "missing_tenant_context",
            message: "Query on protected table `#{table}` executed without tenant context.",
            sql_name: name,
            table: table
          )
        end

        # Cross-tenant detection: if SQL includes tenant column with a different literal/value hint
        # we cannot safely parse bind values; we do a conservative check only when explicit tenant id appears.
        if protected && tenant && tenant_mismatch?(sql, tenant[:id])
          record_violation(
            type: "cross_tenant_query",
            message: "Query on protected table `#{table}` appears to reference a different tenant than current context.",
            sql_name: name,
            table: table
          )
        end
      end

      def record_violation(type:, message:, sql_name: nil, table: nil)
        violation = {
          "type" => type,
          "message" => message,
          "sql_name" => sql_name,
          "table" => table,
          "tenant_id" => Context.current_tenant_id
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

      def protected_table?(table)
        return false unless table

        # Best-effort: map configured protected model names to underscored table names.
        names = @config.protected_model_names
        return false if names.empty?

        names.any? { |n| underscore(n) + "s" == table || underscore(n) == table }
      end

      def tenant_mismatch?(sql, current_id)
        col = @config.normalized_tenant_column.to_s
        # conservative: look for `col = <number>` or `col = '<uuid>'` patterns
        # only flag when a different literal is present and current id is present nowhere? 
        # We avoid false positives by only flagging when we find a literal different from current.
        return false unless sql.match?(/\b#{Regexp.escape(col)}\b/i)

        literals = sql.scan(/\b#{Regexp.escape(col)}\s*=\s*'?([0-9a-fA-F-]+)'?/i).flatten
        return false if literals.empty?

        current = current_id.to_s
        literals.any? { |lit| lit != current }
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
