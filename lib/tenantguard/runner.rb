# frozen_string_literal: true

require "json"

module TenantGuard
  class Runner
    def initialize(config: TenantGuard.configuration)
      @config = config
    end

    def scan(path:, exclude: [], baseline: nil)
      analyzer = Analyzers::StaticAnalyzer.new(@config)
      result = analyzer.scan_path(path, exclude: exclude)
      result = apply_baseline(result, baseline) if baseline
      result
    end

    def apply_baseline(result, baseline_path)
      return result unless baseline_path && File.exist?(baseline_path)

      data = JSON.parse(File.read(baseline_path))
      ignored = Array(data["fingerprints"]).to_set
      filtered = result.deduplicated_findings.reject { |f| ignored.include?(f.fingerprint) }
      Result.new(findings: filtered, scanned_files: result.scanned_files, errors: result.errors, metadata: result.metadata.merge("baseline" => baseline_path))
    end

    def write_baseline(result, path)
      payload = {
        "schema_version" => "1.0.0",
        "generated_at" => Time.now.utc.iso8601,
        "fingerprints" => result.deduplicated_findings.map(&:fingerprint).sort
      }
      File.write(path, JSON.pretty_generate(payload))
      path
    end
  end
end
