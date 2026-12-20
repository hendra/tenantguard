# frozen_string_literal: true

module TenantGuard
  class Result
    attr_reader :findings, :scanned_files, :errors, :metadata

    def initialize(findings: [], scanned_files: [], errors: [], metadata: {})
      @findings = findings
      @scanned_files = scanned_files
      @errors = errors
      @metadata = metadata
    end

    def add_finding(finding)
      @findings << finding
      finding
    end

    def merge(other)
      self.class.new(
        findings: findings + other.findings,
        scanned_files: (scanned_files + other.scanned_files).uniq,
        errors: errors + other.errors,
        metadata: metadata.merge(other.metadata)
      )
    end

    def deduplicated_findings
      seen = {}
      findings.select do |f|
        fp = f.fingerprint
        next false if seen[fp]

        seen[fp] = true
      end
    end

    def findings_at_or_above(severity)
      threshold = Finding::SEVERITIES.index(severity.to_s) || Finding::SEVERITIES.index("high")
      deduplicated_findings.select { |f| f.severity_rank <= threshold }
    end

    def blocking?(fail_on: "high")
      findings_at_or_above(fail_on).any?
    end

    def summary
      counts = Hash.new(0)
      deduplicated_findings.each { |f| counts[f.severity] += 1 }
      {
        "total" => deduplicated_findings.size,
        "by_severity" => counts,
        "scanned_files" => scanned_files.uniq.size,
        "errors" => errors.size
      }
    end

    def to_h
      {
        "summary" => summary,
        "findings" => deduplicated_findings.map(&:to_h),
        "scanned_files" => scanned_files.uniq,
        "errors" => errors
      }
    end
  end
end
