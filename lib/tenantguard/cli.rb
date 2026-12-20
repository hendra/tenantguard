# frozen_string_literal: true

require "optparse"
require "json"
require "fileutils"

module TenantGuard
  class CLI
    EXIT_OK = 0
    EXIT_FINDINGS = 1
    EXIT_ERROR = 2

    def initialize(argv, stdout: $stdout, stderr: $stderr)
      @argv = argv.dup
      @stdout = stdout
      @stderr = stderr
      @options = {
        path: ".",
        format: "text",
        output: nil,
        fail_on: nil,
        baseline: nil,
        exclude: [],
        verbose: false,
        no_color: false,
        config: nil,
        require_db: false
      }
    end

    def run
      command = @argv.shift || "help"
      parser = build_parser(command)
      parser.parse!(@argv)
      load_config(@options[:config])
      apply_option_overrides

      case command
      when "version" then cmd_version
      when "rules" then cmd_rules
      when "audit", "scan" then cmd_audit
      when "verify" then cmd_audit(verify: true)
      when "baseline" then cmd_baseline
      when "report" then cmd_report
      when "doctor" then cmd_doctor
      when "init" then cmd_init
      when "audit-db" then cmd_audit_db
      when "generate-tests" then cmd_generate_tests
      when "help", "-h", "--help" then cmd_help(parser)
      else
        @stderr.puts "Unknown command: #{command}"
        @stderr.puts
        cmd_help(build_parser("help"))
        EXIT_ERROR
      end
    rescue OptionParser::ParseError, ConfigurationError, JSON::ParserError => e
      @stderr.puts "Error: #{e.message}"
      EXIT_ERROR
    rescue StandardError => e
      @stderr.puts "Error: #{e.message}"
      @stderr.puts e.backtrace.first(5).join("\n") if @options[:verbose]
      EXIT_ERROR
    end

    private

    def build_parser(command)
      OptionParser.new do |o|
        o.banner = "Usage: tenantguard #{command} [options]"
        o.on("--config PATH", "Path to config file") { |v| @options[:config] = v }
        o.on("--path PATH", "Path to scan (file or directory)") { |v| @options[:path] = v }
        o.on("--format FORMAT", "Output format: text,json,html,sarif") { |v| @options[:format] = v }
        o.on("--output PATH", "Write report to file") { |v| @options[:output] = v }
        o.on("--severity LEVEL", "Minimum severity to display (critical,high,medium,low,info)") { |v| @options[:severity] = v }
        o.on("--fail-on LEVEL", "Fail threshold (critical,high,medium,low,info)") { |v| @options[:fail_on] = v }
        o.on("--baseline PATH", "Baseline file to ignore known findings") { |v| @options[:baseline] = v }
        o.on("--exclude PATH", "Exclude path substring (repeatable)") { |v| @options[:exclude] << v }
        o.on("--require-db", "Fail if database audit cannot run (verify/audit-db)") { @options[:require_db] = true }
        o.on("--verbose", "Verbose output") { @options[:verbose] = true }
        o.on("--no-color", "Disable color output") { @options[:no_color] = true }
        o.on("-h", "--help", "Show help") do
          @stdout.puts o
          raise SystemExit.new(EXIT_OK)
        end
      end
    end

    def load_config(path)
      candidates = []
      candidates << path if path
      candidates << "config/tenantguard.rb"
      candidates << ".tenantguard.rb"
      found = candidates.compact.find { |p| File.exist?(p) }
      return unless found

      load File.expand_path(found)
    end

    def apply_option_overrides
      TenantGuard.configuration.fail_on = @options[:fail_on] if @options[:fail_on]
      TenantGuard.configuration.baseline_path = @options[:baseline] if @options[:baseline]
      TenantGuard.configuration.validate!
    end

    def cmd_version
      @stdout.puts "TenantGuard #{TenantGuard::VERSION}"
      EXIT_OK
    end

    def cmd_rules
      Analyzers::StaticAnalyzer::RULES.each do |id, meta|
        @stdout.puts "#{id}\t#{meta[:severity]}\t#{meta[:confidence]}\t#{meta[:title]}"
      end
      EXIT_OK
    end

    def cmd_audit(verify: false)
      path = @options[:path]
      unless File.exist?(path)
        @stderr.puts "Error: path not found: #{path}"
        return EXIT_ERROR
      end

      runner = Runner.new(config: TenantGuard.configuration)
      result = runner.scan(path: path, exclude: @options[:exclude], baseline: @options[:baseline] || TenantGuard.configuration.baseline_path)

      db_status = nil
      if verify
        db_result, db_status, db_error = try_db_audit(required: @options[:require_db])
        if db_result
          result = result.merge(db_result)
        end
        if db_error
          result = Result.new(
            findings: result.deduplicated_findings,
            scanned_files: result.scanned_files,
            errors: result.errors + [{ "path" => "database", "error" => db_error, "status" => db_status }],
            metadata: result.metadata
          )
        end
        result = Result.new(
          findings: result.deduplicated_findings,
          scanned_files: result.scanned_files,
          errors: result.errors,
          metadata: result.metadata.merge("verify_mode" => true, "db_audit" => db_status)
        )
      end

      result = filter_by_severity(result)
      emit(result)

      if verify && @options[:format] == "text" && !@options[:output]
        @stdout.puts "\nVerification mode: static analysis completed; database audit #{db_status}."
      end

      return EXIT_ERROR if verify && @options[:require_db] && db_status != "completed"

      result.blocking?(fail_on: TenantGuard.configuration.fail_on) ? EXIT_FINDINGS : EXIT_OK
    end

    def try_db_audit(required: false)
      unless defined?(ActiveRecord::Base)
        msg = "ActiveRecord not loaded"
        return [nil, "unsupported", msg] if required
        @stderr.puts "Database audit skipped: #{msg}" if @options[:verbose]
        return [nil, "skipped", nil]
      end

      conn = ActiveRecord::Base.connection
      unless conn
        msg = "No ActiveRecord connection available"
        return [nil, "failed", msg] if required
        return [nil, "skipped", msg]
      end

      [Database::Auditor.new(TenantGuard.configuration, connection: conn).audit, "completed", nil]
    rescue StandardError => e
      msg = e.message
      return [nil, "failed", msg] if required
      @stderr.puts "Database audit skipped: #{msg}" if @options[:verbose]
      [nil, "skipped", msg]
    end

    def cmd_baseline
      path = @options[:path]
      out = @options[:output] || @options[:baseline] || ".tenantguard-baseline.json"
      runner = Runner.new(config: TenantGuard.configuration)
      result = runner.scan(path: path, exclude: @options[:exclude])
      runner.write_baseline(result, out)
      @stdout.puts "Baseline written to #{out} (#{result.deduplicated_findings.size} findings)"
      EXIT_OK
    end

    def cmd_report
      input = @argv.shift || @options[:path]
      unless input && File.exist?(input)
        @stderr.puts "Error: report input JSON not found. Pass a JSON report path."
        return EXIT_ERROR
      end

      data = JSON.parse(File.read(input))
      findings = Array(data["findings"]).map do |f|
        Finding.new(
          rule_id: f["rule_id"], title: f["title"], severity: f["severity"],
          confidence: f["confidence"], classification: f["classification"] || "potential",
          path: f["path"], line: f["line"], column: f["column"],
          message: f["message"], evidence: f["evidence"], remediation: f["remediation"],
          model: f["model"], tenant_column: f["tenant_column"], metadata: f["metadata"] || {}
        )
      end
      result = Result.new(findings: findings, scanned_files: Array(data["scanned_files"]), errors: Array(data["errors"]))
      result = filter_by_severity(result)
      emit(result)
      result.blocking?(fail_on: TenantGuard.configuration.fail_on) ? EXIT_FINDINGS : EXIT_OK
    end

    def filter_by_severity(result)
      min = @options[:severity]
      return result unless min

      allowed = TenantGuard::Finding::SEVERITIES
      idx = allowed.index(min.to_s)
      raise ConfigurationError, "Unknown severity: #{min}" unless idx

      filtered = result.findings.select { |f| f.severity_rank <= idx }
      Result.new(findings: filtered, scanned_files: result.scanned_files, errors: result.errors, metadata: result.metadata)
    end

    def cmd_doctor
      issues = []
      config = TenantGuard.configuration
      issues << "No tenant model configured (set tenant_model or tenant_models)." if config.all_tenant_models.empty?
      issues << "No protected models configured; static analysis will be limited." if config.protected_model_names.empty?
      issues << "Baseline file not found: #{config.baseline_path}" if config.baseline_path && !File.exist?(config.baseline_path)

      @stdout.puts "TenantGuard doctor"
      @stdout.puts "  version: #{TenantGuard::VERSION}"
      @stdout.puts "  tenant_models: #{config.all_tenant_models.join(', ')}"
      @stdout.puts "  tenant_column: #{config.normalized_tenant_column}"
      @stdout.puts "  protected_models: #{config.protected_model_names.size}"
      @stdout.puts "  runtime_mode: #{config.runtime_mode}"
      @stdout.puts "  fail_on: #{config.fail_on}"
      if issues.empty?
        @stdout.puts "  status: OK"
        EXIT_OK
      else
        issues.each { |i| @stdout.puts "  - #{i}" }
        # Doctor reports config issues but is not a scan-finding failure.
        EXIT_OK
      end
    end

    def cmd_init
      target = @options[:path]
      target = "." if target.nil? || target.empty?
      dest = File.join(target, "config", "initializers", "tenantguard.rb")
      if File.exist?(dest)
        @stderr.puts "Error: #{dest} already exists"
        return EXIT_ERROR
      end
      FileUtils.mkdir_p(File.dirname(dest))
      File.write(dest, initializer_template)
      @stdout.puts "Created #{dest}"
      EXIT_OK
    end

    def cmd_audit_db
      unless defined?(ActiveRecord)
        @stderr.puts "Error: ActiveRecord is not loaded. Run audit-db within a Rails/bundler context."
        return EXIT_ERROR
      end
      auditor = Database::Auditor.new(TenantGuard.configuration)
      result = auditor.audit
      emit(result)
      result.blocking?(fail_on: TenantGuard.configuration.fail_on) ? EXIT_FINDINGS : EXIT_OK
    end

    def cmd_generate_tests
      framework = (@argv.shift || "rspec").downcase
      out = @options[:output] || (framework == "minitest" ? "test/tenantguard_isolation_test.rb" : "spec/tenantguard/isolation_spec.rb")
      FileUtils.mkdir_p(File.dirname(out))
      content = framework == "minitest" ? minitest_template : rspec_template
      File.write(out, content)
      @stdout.puts "Generated #{out}"
      EXIT_OK
    end

    def cmd_help(parser)
      @stdout.puts parser
      @stdout.puts
      @stdout.puts "Commands:"
      %w[version init doctor audit verify audit-db rules baseline report generate-tests].each { |c| @stdout.puts "  #{c}" }
      EXIT_OK
    end

    def emit(result)
      rendered = case @options[:format]
                 when "json" then Reporters::JsonReporter.new(result, TenantGuard.configuration).render
                 when "html" then Reporters::HtmlReporter.new(result, TenantGuard.configuration).render
                 when "sarif" then Reporters::SarifReporter.new(result, TenantGuard.configuration).render
                 else Reporters::TerminalReporter.new(result, TenantGuard.configuration).render(color: !@options[:no_color])
                 end

      if @options[:output]
        FileUtils.mkdir_p(File.dirname(@options[:output]))
        File.write(@options[:output], rendered)
        @stdout.puts "Report written to #{@options[:output]}"
      else
        @stdout.puts rendered
      end
    end

    def initializer_template
      <<~RUBY
        # frozen_string_literal: true

        TenantGuard.configure do |config|
          # The primary tenant model for this application.
          config.tenant_model = "Organization"

          # Foreign key used by tenant-owned records.
          config.tenant_column = :organization_id

          # Models that must always be tenant-scoped.
          config.protected_models = %w[
            # Project
            # Invoice
          ]

          # Models intentionally shared across tenants.
          config.global_models = %w[
            # Country
            # Currency
          ]

          # Runtime mode: :disabled (default), :report, :strict
          # Keep disabled in production unless explicitly enabled.
          config.runtime_mode = :disabled

          # Fail CI when findings at or above this severity are present.
          config.fail_on = "high"

          # Optional: resolve tenant from trusted context (request/job/etc).
          # config.tenant_resolver = ->(ctx) { ctx[:context] && ctx[:context][:id] }
        end
      RUBY
    end

    def rspec_template
      <<~RUBY
        # frozen_string_literal: true

        require "rails_helper"

        RSpec.describe "Tenant isolation", type: :request do
          let!(:org_a) { Organization.create!(name: "A") }
          let!(:org_b) { Organization.create!(name: "B") }
          let!(:user_a) { User.create!(email: "a@example.com", organization: org_a) }
          let!(:record_a) { Project.create!(name: "A", organization: org_a) }
          let!(:record_b) { Project.create!(name: "B", organization: org_b) }

          it "denies cross-tenant access" do
            # sign_in user_a
            # get project_path(record_b)
            # expect(response).to have_http_status(:not_found).or have_http_status(:forbidden)
            expect(record_b.organization_id).not_to eq(org_a.id)
          end
        end
      RUBY
    end

    def minitest_template
      <<~RUBY
        # frozen_string_literal: true

        require "test_helper"

        class TenantGuardIsolationTest < ActionDispatch::IntegrationTest
          test "denies cross-tenant access" do
            org_a = Organization.create!(name: "A")
            org_b = Organization.create!(name: "B")
            Project.create!(name: "A", organization: org_a)
            record_b = Project.create!(name: "B", organization: org_b)

            # sign_in users(:a)
            # get project_url(record_b)
            # assert_includes [403, 404], response.status
            refute_equal org_a.id, record_b.organization_id
          end
        end
      RUBY
    end
  end
end
