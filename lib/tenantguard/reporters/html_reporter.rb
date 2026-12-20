# frozen_string_literal: true

require "time"

module TenantGuard
  module Reporters
    class HtmlReporter < Base
      def render
        <<~HTML
          <!doctype html>
          <html lang="en">
          <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>TenantGuard Report</title>
            <style>
              body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; margin: 24px; color: #1f2937; background: #f8fafc; }
              .card { background: #fff; border: 1px solid #e5e7eb; border-radius: 10px; padding: 16px; margin-bottom: 16px; }
              .sev-critical, .sev-high { color: #b91c1c; font-weight: 700; }
              .sev-medium { color: #b45309; font-weight: 700; }
              .sev-low { color: #0369a1; font-weight: 700; }
              .sev-info { color: #374151; font-weight: 700; }
              table { width: 100%; border-collapse: collapse; }
              th, td { text-align: left; vertical-align: top; padding: 8px; border-bottom: 1px solid #e5e7eb; font-size: 14px; }
              code { background: #f3f4f6; padding: 2px 4px; border-radius: 4px; }
              .meta { color: #6b7280; font-size: 14px; }
            </style>
          </head>
          <body>
            <div class="card">
              <h1>TenantGuard Report</h1>
              <p class="meta">Generated: #{h(Time.now.utc.iso8601)} | Version: #{h(TenantGuard::VERSION)}</p>
              <p><strong>Scanned files:</strong> #{h(result.summary["scanned_files"])}<br>
              <strong>Findings:</strong> #{h(result.summary["total"])}</p>
            </div>
            <div class="card">
              <h2>Findings</h2>
              #{findings_table}
            </div>
          </body>
          </html>
        HTML
      end

      private

      def findings_table
        return "<p>No findings detected.</p>" if findings.empty?

        rows = findings.sort_by { |f| [f.severity_rank, f.path.to_s, f.line.to_i] }.map do |f|
          <<~ROW
            <tr>
              <td class="sev-#{h(f.severity)}">#{h(f.severity.upcase)}</td>
              <td><code>#{h(f.rule_id)}</code></td>
              <td>#{h(f.title)}</td>
              <td>#{h(f.location)}</td>
              <td>#{h(f.confidence)} / #{h(f.classification)}</td>
              <td>#{h(f.message)}<br><br><strong>Evidence:</strong> <code>#{h(f.evidence)}</code><br><strong>Remediation:</strong> #{h(f.remediation)}</td>
            </tr>
          ROW
        end.join

        <<~TABLE
          <table>
            <thead>
              <tr>
                <th>Severity</th><th>Rule</th><th>Title</th><th>Location</th><th>Confidence/Class</th><th>Details</th>
              </tr>
            </thead>
            <tbody>
              #{rows}
            </tbody>
          </table>
        TABLE
      end
    end
  end
end
