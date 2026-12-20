# frozen_string_literal: true

require "cgi"

module TenantGuard
  module Reporters
    class Base
      attr_reader :result, :config

      def initialize(result, config = TenantGuard.configuration)
        @result = result
        @config = config
      end

      def render
        raise NotImplementedError
      end

      private

      def findings
        result.deduplicated_findings
      end

      def redact(text)
        return text if text.nil?

        s = text.to_s
        # Redact obvious secrets/tokens/emails-like patterns conservatively.
        s = s.gsub(/(api[_-]?key|token|secret|password)\s*[:=]\s*["']?[^"'\s,]+/i, '\1=[REDACTED]')
        Array(config.redact_patterns).each do |pat|
          re = pat.is_a?(Regexp) ? pat : Regexp.new(pat.to_s)
          s = s.gsub(re, "[REDACTED]")
        end
        s
      end

      def h(text)
        CGI.escapeHTML(redact(text).to_s)
      end
    end
  end
end
