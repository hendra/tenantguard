# frozen_string_literal: true

module TenantGuard
  module Database
    class Auditor
      def initialize(config = TenantGuard.configuration, connection: nil)
        @config = config
        @connection = connection
      end

      def audit
        result = Result.new
        unless active_record_available?
          result.errors << { "path" => "database", "error" => "ActiveRecord not loaded" }
          return result
        end

        conn = @connection || ActiveRecord::Base.connection
        column = @config.normalized_tenant_column.to_s
        models = protected_models

        models.each do |model|
          table = model.table_name
          columns = conn.columns(table).map(&:name)

          unless columns.include?(column)
            result.add_finding(finding(
              rule_id: "TGDB001",
              title: "Protected table missing tenant column",
              severity: "critical",
              confidence: "high",
              path: table,
              message: "Table `#{table}` for model #{model.name} is missing tenant column `#{column}`.",
              evidence: "columns=#{columns.join(',')}",
              remediation: "Add `#{column}` to `#{table}` and backfill with correct tenant values before enforcing constraints."
            ))
            next
          end

          col = conn.columns(table).find { |c| c.name == column }
          if col.null
            result.add_finding(finding(
              rule_id: "TGDB002",
              title: "Tenant column allows NULL",
              severity: "high",
              confidence: "high",
              path: table,
              message: "Tenant column `#{table}.#{column}` allows NULL values.",
              evidence: "null=true",
              remediation: "Backfill NULLs and add NOT NULL constraint for `#{table}.#{column}`."
            ))
          end

          indexes = conn.indexes(table)
          has_tenant_index = indexes.any? { |idx| Array(idx.columns).include?(column) }
          unless has_tenant_index
            result.add_finding(finding(
              rule_id: "TGDB003",
              title: "Missing tenant index",
              severity: "medium",
              confidence: "high",
              path: table,
              message: "Table `#{table}` has no index including tenant column `#{column}`.",
              evidence: "indexes=#{indexes.map(&:name).join(',')}",
              remediation: "Add an index on `#{table}(#{column})` or a composite index matching query patterns."
            ))
          end

          # Foreign key check
          if conn.respond_to?(:foreign_keys)
            fks = conn.foreign_keys(table)
            tenant_fk = fks.find { |fk| Array(fk.options[:column] || fk.column).map(&:to_s).include?(column) }
            unless tenant_fk
              result.add_finding(finding(
                rule_id: "TGDB004",
                title: "Missing foreign key on tenant column",
                severity: "medium",
                confidence: "medium",
                path: table,
                message: "Table `#{table}` has no foreign key constraint for tenant column `#{column}`.",
                evidence: "foreign_keys=#{fks.map { |fk| fk.column }.join(',')}",
                remediation: "Add a foreign key from `#{table}.#{column}` to the tenant table primary key."
              ))
            end
          end

          # PostgreSQL RLS checks
          if postgres?(conn)
            audit_rls(conn, table, result)
          end
        end

        result
      rescue StandardError => e
        result.errors << { "path" => "database", "error" => e.message }
        result
      end

      private

      def active_record_available?
        defined?(ActiveRecord::Base)
      end

      def postgres?(conn)
        conn.adapter_name.to_s.downcase.include?("postgres")
      rescue StandardError
        false
      end

      def protected_models
        names = @config.protected_model_names
        if names.empty? && defined?(ActiveRecord::Base)
          column = @config.normalized_tenant_column.to_s
          return ActiveRecord::Base.descendants.select do |m|
            !m.abstract_class? && m.table_exists? && m.column_names.include?(column)
          end
        end

        names.filter_map do |name|
          name.constantize
        rescue StandardError
          nil
        end.select { |m| m < ActiveRecord::Base }
      end

      def audit_rls(conn, table, result)
        row = conn.select_one("SELECT relrowsecurity, relforcerowsecurity FROM pg_class WHERE relname = #{conn.quote(table)}")
        return unless row

        enabled = row["relrowsecurity"]
        forced = row["relforcerowsecurity"]
        enabled = [true, "t", 1].include?(enabled)
        forced = [true, "t", 1].include?(forced)

        unless enabled
          result.add_finding(finding(
            rule_id: "TGDB010",
            title: "Row-Level Security not enabled",
            severity: "low",
            confidence: "high",
            path: table,
            message: "PostgreSQL RLS is not enabled for `#{table}`. RLS can provide defense-in-depth for tenant isolation.",
            evidence: "relrowsecurity=#{row['relrowsecurity']}",
            remediation: "Evaluate enabling RLS and creating tenant policies for `#{table}`. Test with non-superuser roles before production rollout."
          ))
          return
        end

        policies = conn.select_all("SELECT polname, polcmd, polpermissive, polroles, pg_get_expr(polqual, polrelid) AS using_expr, pg_get_expr(polwithcheck, polrelid) AS check_expr FROM pg_policy WHERE polrelid = #{conn.quote(table)}::regclass")
        if policies.count == 0
          result.add_finding(finding(
            rule_id: "TGDB011",
            title: "RLS enabled but no policies found",
            severity: "high",
            confidence: "high",
            path: table,
            message: "RLS is enabled on `#{table}` but no policies were found. This may block access or indicate incomplete configuration.",
            evidence: "relrowsecurity=#{enabled}, policies=0",
            remediation: "Define appropriate tenant isolation policies for `#{table}` and test with application roles."
          ))
        end

        unless forced
          result.add_finding(finding(
            rule_id: "TGDB012",
            title: "RLS not forced for table owner",
            severity: "info",
            confidence: "high",
            path: table,
            message: "RLS is enabled on `#{table}` but not forced for table owner.",
            evidence: "relforcerowsecurity=#{row['relforcerowsecurity']}",
            remediation: "Consider FORCE ROW LEVEL SECURITY when appropriate, and ensure application does not run as table owner/superuser."
          ))
        end
      rescue StandardError => e
        result.errors << { "path" => table, "error" => "RLS inspection failed: #{e.message}" }
      end

      def finding(rule_id:, title:, severity:, confidence:, path:, message:, evidence:, remediation:)
        Finding.new(
          rule_id: rule_id,
          title: title,
          severity: severity,
          confidence: confidence,
          classification: "verified",
          path: path,
          line: nil,
          message: message,
          evidence: evidence,
          remediation: remediation,
          model: nil,
          tenant_column: @config.normalized_tenant_column.to_s,
          metadata: { "source" => "database" }
        )
      end
    end
  end
end
