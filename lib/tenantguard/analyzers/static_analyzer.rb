# frozen_string_literal: true

require "prism"
require "set"

module TenantGuard
  module Analyzers
    class StaticAnalyzer < Base
      RULES = {
        "TG001" => { title: "Unscoped protected model lookup via find", severity: "high", confidence: "medium" },
        "TG002" => { title: "Protected model queried without explicit tenant scope", severity: "medium", confidence: "low" },
        "TG003" => { title: "Unscoped relation bypasses tenant isolation", severity: "high", confidence: "high" },
        "TG004" => { title: "Bulk mutation without tenant scoping", severity: "high", confidence: "medium" },
        "TG005" => { title: "Raw SQL may omit tenant condition", severity: "medium", confidence: "low" },
        "TG006" => { title: "Potentially unsafe join/association traversal", severity: "medium", confidence: "low" },
        "TG007" => { title: "Tenant identifier assigned from request params", severity: "critical", confidence: "high" },
        "TG008" => { title: "Potential unsafe background job lookup", severity: "medium", confidence: "low" },
        "TG009" => { title: "Potential unsafe export/report query", severity: "medium", confidence: "low" },
        "TG010" => { title: "Default scope bypass may expose cross-tenant data", severity: "high", confidence: "medium" }
      }.freeze

      QUERY_METHODS = %w[find find_by find_by! where take take! first first! last last! pluck ids exists?].freeze
      BULK_METHODS = %w[update_all delete_all destroy_all].freeze
      RAW_SQL_METHODS = %w[find_by_sql execute exec_query select_all select_one select_value select_rows].freeze
      BYPASS_METHODS = %w[unscoped unscope].freeze
      EXPORT_HINTS = %w[csv export report download].freeze

      def scan_path(path, exclude: [])
        result = Result.new
        files = ruby_files(path, exclude: exclude)
        files.each do |file|
          result.scanned_files << file
          result = result.merge(scan_file(file))
        end
        result
      end

      def scan_file(path)
        result = Result.new(scanned_files: [path.to_s])
        source = File.read(path)
        parsed = Prism.parse(source)
        parsed.value.accept(Visitor.new(path.to_s, source, config, result))
        result
      rescue StandardError => e
        result.errors << { "path" => path.to_s, "error" => e.message }
        result
      end

      private

      def ruby_files(path, exclude:)
        p = Pathname.new(path)
        if p.file?
          return [] if p.symlink?
          return [p.to_s] if p.to_s.end_with?(".rb")
          return []
        end

        root = p.expand_path
        files = Dir.glob(p.join("**", "*.rb").to_s)
        excludes = Array(exclude) + Array(config.excluded_paths)
        files.select do |f|
          fp = Pathname.new(f)
          rel = f.to_s
          next false unless rel.end_with?(".rb")
          next false if fp.symlink?
          next false unless inside_root?(fp, root)
          !excludes.any? { |ex| rel.include?(ex.to_s) }
        end.sort
      end

      def inside_root?(path, root)
        expanded = path.expand_path.to_s
        root_s = root.to_s
        expanded == root_s || expanded.start_with?(root_s + File::SEPARATOR)
      rescue StandardError
        false
      end

      class Visitor < Prism::Visitor
        def initialize(path, source, config, result)
          @path = path
          @source = source
          @config = config
          @result = result
          @protected = config.protected_model_names.to_set
          @tenant_column = config.normalized_tenant_column.to_s
          @in_job = path.include?("/jobs/") || path.end_with?("_job.rb")
          @in_controller = path.include?("/controllers/") || path.end_with?("_controller.rb")
          @in_export_context = EXPORT_HINTS.any? { |h| path.downcase.include?(h) }
        end

        def visit_call_node(node)
          check_find(node)
          check_query_without_scope(node)
          check_unscoped(node)
          check_bulk(node)
          check_raw_sql(node)
          check_join(node)
          check_tenant_assignment(node)
          check_job_lookup(node)
          check_export(node)
          super
        end

        def visit_assoc_node(node)
          check_tenant_assoc_assignment(node)
          super
        end

        private

        attr_reader :path, :source, :config, :result

        def check_find(node)
          return unless %w[find find_by find_by!].include?(node.name.to_s)
          return unless protected_receiver?(node) || protected_receiver_chain?(node)
          return if scoped_by_tenant_arg?(node)

          # Flag Model.find(params[:id]) and also plain Model.find(id) as potential unscoped.
          add(node, "TG001",
              evidence: node_source(node),
              message: "Protected model `#{receiver_name(node) || 'unknown'}` is looked up directly. Ensure the lookup is scoped to the current tenant.",
              model: receiver_name(node),
              classification: "potential")
        end

        def check_query_without_scope(node)
          return unless %w[where first last take pluck ids exists? all find_each].include?(node.name.to_s)
          return unless protected_receiver?(node) || protected_receiver_chain?(node)
          return if scoped_by_tenant_arg?(node)

          add(node, "TG002",
              evidence: node_source(node),
              message: "Query on protected model `#{receiver_name(node) || 'unknown'}` does not show an explicit tenant constraint. Verify tenant scoping.",
              model: receiver_name(node),
              classification: "potential")
        end

        def check_unscoped(node)
          return unless BYPASS_METHODS.include?(node.name.to_s)
          return unless protected_receiver?(node) || protected_receiver_chain?(node)

          rule = node.name.to_s == "unscope" ? "TG010" : "TG003"
          add(node, rule,
              evidence: node_source(node),
              message: "`#{node.name}` bypasses default query scoping and may expose cross-tenant records.",
              model: receiver_name(node) || "unknown",
              classification: "potential")
        end

        def check_bulk(node)
          return unless BULK_METHODS.include?(node.name.to_s)
          return unless protected_receiver?(node) || protected_receiver_chain?(node)
          return if scoped_by_tenant_arg?(node)

          add(node, "TG004",
              evidence: node_source(node),
              message: "Bulk operation `#{node.name}` on protected data may affect records outside the current tenant scope.",
              model: receiver_name(node) || "unknown",
              classification: "potential")
        end

        def check_raw_sql(node)
          return unless RAW_SQL_METHODS.include?(node.name.to_s)
          arg = node.arguments&.arguments&.first
          return unless arg

          text = node_source(arg)
          return unless sql_like?(text)
          return if text.include?(@tenant_column)

          # Only flag when targeting likely protected tables/models or generic SQL exec.
          model = receiver_name(node)
          relevant = protected_receiver?(node) || protected_receiver_chain?(node) || %w[execute exec_query select_all select_one select_value select_rows find_by_sql].include?(node.name.to_s)
          return unless relevant

          add(node, "TG005",
              evidence: truncate(text, 200),
              message: "Raw SQL appears to omit tenant column `#{@tenant_column}`. Review for tenant isolation.",
              model: model,
              classification: "potential")
        end

        def check_join(node)
          return unless %w[joins left_joins includes eager_load preload].include?(node.name.to_s)
          return unless protected_receiver?(node) || protected_receiver_chain?(node)

          # joins/includes can traverse associations; flag as low-confidence review point when no tenant arg visible.
          return if scoped_by_tenant_arg?(node)

          add(node, "TG006",
              evidence: node_source(node),
              message: "Association traversal or join on protected data should be reviewed for tenant boundary enforcement.",
              model: receiver_name(node) || "unknown",
              classification: "potential",
              confidence_override: "low",
              severity_override: "low")
        end

        def check_tenant_assignment(node)
          return unless node.name.to_s.end_with?("=")
          attr = node.name.to_s.delete_suffix("=")
          return unless tenant_attr?(attr)

          arg = node.arguments&.arguments&.first
          return unless arg
          src = node_source(arg)
          return unless untrusted_input?(src)

          add(node, "TG007",
              evidence: node_source(node),
              message: "Tenant identifier appears to be assigned from request params. Tenant assignment must come from trusted server-side context.",
              model: receiver_name(node),
              classification: "potential")
        end

        def check_tenant_assoc_assignment(node)
          key = node.key
          key_name = case key
                     when Prism::SymbolNode then key.unescaped.to_s
                     when Prism::StringNode then key.unescaped.to_s
                     else nil
                     end
          return unless key_name && tenant_attr?(key_name)

          value_src = node_source(node.value)
          return unless untrusted_input?(value_src)

          add(node, "TG007",
              evidence: node_source(node),
              message: "Tenant identifier appears to be assigned from request params. Tenant assignment must come from trusted server-side context.",
              model: nil,
              classification: "potential")
        end

        def tenant_attr?(attr)
          attr == @tenant_column || attr == "tenant" || attr == "tenant_id"
        end

        def untrusted_input?(src)
          return false if src.nil? || src.empty?

          src.include?("params") || src.include?("request.")
        end

        def check_job_lookup(node)
          return unless @in_job
          return unless %w[find find_by find_by! where].include?(node.name.to_s)
          return unless protected_receiver?(node)
          return if scoped_by_tenant_arg?(node)

          add(node, "TG008",
              evidence: node_source(node),
              message: "Background job performs a protected-model lookup without an explicit tenant scope. Verify tenant context propagation.",
              model: receiver_name(node),
              classification: "potential")
        end

        def check_export(node)
          return unless @in_export_context || @in_controller
          return unless %w[all find_each to_csv].include?(node.name.to_s) || export_name?(node)
          return unless protected_receiver?(node) || protected_receiver_chain?(node) || export_name?(node)

          if export_name?(node) || (protected_receiver?(node) && %w[all find_each].include?(node.name.to_s))
            return if scoped_by_tenant_arg?(node)
            add(node, "TG009",
                evidence: node_source(node),
                message: "Export/report operation may expose data outside tenant scope. Ensure tenant filtering is applied before export.",
                model: receiver_name(node),
                classification: "potential")
          end
        end

        def export_name?(node)
          n = node.name.to_s.downcase
          EXPORT_HINTS.any? { |h| n.include?(h) }
        end

        def protected_receiver?(node)
          name = receiver_name(node)
          return false unless name

          @protected.include?(name)
        end

        def protected_receiver_chain?(node)
          # Handle chains like Project.unscoped.where(...) by inspecting receiver source.
          recv = node.receiver
          return false unless recv

          src = node_source(recv)
          @protected.any? { |m| src == m || src.start_with?("#{m}.") || src.include?("::#{m}.") }
        end

        def receiver_name(node)
          recv = node.receiver
          case recv
          when Prism::ConstantReadNode
            recv.name.to_s
          when Prism::ConstantPathNode
            recv.slice
          when Prism::CallNode
            # try to get leftmost constant in chain
            leftmost_constant(recv)
          else
            nil
          end
        end

        def leftmost_constant(node)
          cur = node
          while cur.is_a?(Prism::CallNode)
            r = cur.receiver
            return r.name.to_s if r.is_a?(Prism::ConstantReadNode)
            return r.slice if r.is_a?(Prism::ConstantPathNode)
            return nil if r.nil?

            cur = r
          end
          nil
        end

        def scoped_by_tenant_arg?(node)
          args = node.arguments&.arguments || []
          args.any? { |a| mentions_tenant?(a) } || mentions_tenant?(node.receiver)
        end

        def mentions_tenant?(node)
          return false unless node

          src = node_source(node)
          return false if src.nil? || src.empty?

          src.include?(@tenant_column) ||
            src.include?("current_tenant") ||
            src.include?("tenant_scope") ||
            src.include?("for_tenant") ||
            src.include?("with_tenant")
        end

        def sql_like?(text)
          t = text.downcase
          t.include?("select") || t.include?("update") || t.include?("delete") || t.include?("from ") || t.include?("where ")
        end

        def node_source(node)
          node.slice.to_s
        rescue StandardError
          ""
        end

        def add(node, rule_id, evidence:, message:, model: nil, classification: "potential", confidence_override: nil, severity_override: nil)
          meta = RULES.fetch(rule_id)
          loc = node.location
          result.add_finding(
            Finding.new(
              rule_id: rule_id,
              title: meta[:title],
              severity: severity_override || meta[:severity],
              confidence: confidence_override || meta[:confidence],
              classification: classification,
              path: path,
              line: loc.start_line,
              column: loc.start_column,
              message: message,
              evidence: truncate(evidence.to_s, 300),
              remediation: remediation_for(rule_id),
              model: model,
              tenant_column: config.normalized_tenant_column.to_s,
              metadata: { "source" => "static" }
            )
          )
        end

        def remediation_for(rule_id)
          case rule_id
          when "TG001", "TG002", "TG008", "TG009"
            "Scope the query through the current tenant (e.g. current_tenant.#{'records'} or where(tenant_column: current_tenant.id)) and authorize access."
          when "TG003", "TG010"
            "Avoid unscoped/unscope on protected models. If required, re-apply explicit tenant constraints immediately."
          when "TG004"
            "Restrict bulk mutations to tenant-scoped relations and verify affected rows belong to the current tenant."
          when "TG005"
            "Add an explicit tenant predicate to raw SQL and pass tenant identifiers as bound parameters."
          when "TG006"
            "Ensure joined/traversed records are constrained to the same tenant and enforce authorization on nested access."
          when "TG007"
            "Do not accept tenant identifiers from request params. Resolve tenant from trusted authenticated context."
          else
            "Review and enforce tenant isolation."
          end
        end

        def truncate(str, max)
          return str if str.length <= max

          "#{str[0...max]}..."
        end
      end
    end
  end
end
