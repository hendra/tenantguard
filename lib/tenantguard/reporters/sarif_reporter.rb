# frozen_string_literal: true

require "json"
require "time"

module TenantGuard
  module Reporters
    class SarifReporter < Base
      def render
        JSON.pretty_generate(to_h)
      end

      def to_h
        {
          "version" => "2.1.0",
          "$schema" => "https://json.schemastore.org/sarif-2.1.0.json",
          "runs" => [
            {
              "tool" => {
                "driver" => {
                  "name" => "TenantGuard",
                  "version" => TenantGuard::VERSION,
                  "informationUri" => "https://github.com/hendra/tenantguard",
                  "rules" => rules
                }
              },
              "results" => findings.map { |f| result_for(f) },
              "invocations" => [
                {
                  "executionSuccessful" => true,
                  "endTimeUtc" => Time.now.utc.iso8601
                }
              ]
            }
          ]
        }
      end

      private

      def rules
        findings.map(&:rule_id).uniq.map do |id|
          f = findings.find { |x| x.rule_id == id }
          {
            "id" => id,
            "name" => id,
            "shortDescription" => { "text" => f.title },
            "defaultConfiguration" => { "level" => sarif_level(f.severity) }
          }
        end
      end

      def result_for(f)
        res = {
          "ruleId" => f.rule_id,
          "level" => sarif_level(f.severity),
          "message" => { "text" => redact(f.message || f.title) },
          "properties" => {
            "confidence" => f.confidence,
            "classification" => f.classification,
            "fingerprint" => f.fingerprint,
            "remediation" => redact(f.remediation)
          }
        }
        if f.path
          res["locations"] = [
            {
              "physicalLocation" => {
                "artifactLocation" => { "uri" => f.path },
                "region" => { "startLine" => (f.line || 1), "startColumn" => ((f.column || 0) + 1) }
              }
            }
          ]
        end
        res
      end

      def sarif_level(severity)
        case severity
        when "critical", "high" then "error"
        when "medium" then "warning"
        else "note"
        end
      end
    end
  end
end
