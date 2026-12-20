# frozen_string_literal: true

require "json"
require "time"

module TenantGuard
  module Reporters
    class JsonReporter < Base
      SCHEMA_VERSION = "1.0.0"

      def render
        JSON.pretty_generate(to_h)
      end

      def to_h
        {
          "schema_version" => SCHEMA_VERSION,
          "tool" => {
            "name" => "tenantguard",
            "version" => TenantGuard::VERSION
          },
          "generated_at" => Time.now.utc.iso8601,
          "summary" => result.summary,
          "metadata" => result.metadata,
          "findings" => findings.map { |f| redact_finding(f.to_h) },
          "errors" => result.errors.map { |e| e.transform_values { |v| redact(v) } }
        }
      end

      private

      def redact_finding(hash)
        hash.each_with_object({}) do |(k, v), out|
          out[k] = case v
                   when String then redact(v)
                   when Hash then v.transform_values { |vv| vv.is_a?(String) ? redact(vv) : vv }
                   else v
                   end
        end
      end
    end
  end
end
