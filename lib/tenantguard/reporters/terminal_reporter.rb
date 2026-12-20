# frozen_string_literal: true

module TenantGuard
  module Reporters
    class TerminalReporter < Base
      COLORS = {
        "critical" => "\e[31m",
        "high" => "\e[31m",
        "medium" => "\e[33m",
        "low" => "\e[36m",
        "info" => "\e[37m",
        "reset" => "\e[0m"
      }.freeze

      def render(color: true)
        lines = []
        lines << "TenantGuard scan results"
        lines << "=" * 24
        summary = result.summary
        lines << "Scanned files: #{summary['scanned_files']}"
        lines << "Findings: #{summary['total']}"
        lines << ""

        if findings.empty?
          lines << "No findings detected."
        else
          findings.sort_by { |f| [f.severity_rank, f.path.to_s, f.line.to_i] }.each do |f|
            sev = f.severity.upcase
            sev = "#{COLORS[f.severity]}#{sev}#{COLORS['reset']}" if color
            lines << "[#{sev}] #{f.rule_id} #{f.title}"
            lines << "  Location: #{f.location}" if f.location
            lines << "  Model: #{f.model}" if f.model
            lines << "  Confidence: #{f.confidence} | Classification: #{f.classification}"
            lines << "  Evidence: #{redact(f.evidence)}" if f.evidence
            lines << "  Message: #{redact(f.message)}" if f.message
            lines << "  Remediation: #{redact(f.remediation)}" if f.remediation
            lines << ""
          end
        end

        if result.errors.any?
          lines << "Errors:"
          result.errors.each { |e| lines << "  - #{redact(e['path'])}: #{redact(e['error'])}" }
        end

        lines.join("\n")
      end
    end
  end
end
