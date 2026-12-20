# frozen_string_literal: true

require "digest"

module TenantGuard
  class Finding
    SEVERITIES = %w[critical high medium low info].freeze
    CONFIDENCES = %w[high medium low].freeze
    CLASSIFICATIONS = %w[potential verified].freeze

    attr_reader :rule_id, :title, :severity, :confidence, :classification,
                :path, :line, :column, :message, :evidence, :remediation,
                :model, :tenant_column, :metadata

    def initialize(rule_id:, title:, severity:, confidence:, classification:,
                   path: nil, line: nil, column: nil, message: nil,
                   evidence: nil, remediation: nil, model: nil,
                   tenant_column: nil, metadata: {})
      @rule_id = rule_id.to_s
      @title = title.to_s
      @severity = validate_enum!(severity.to_s, SEVERITIES, "severity")
      @confidence = validate_enum!(confidence.to_s, CONFIDENCES, "confidence")
      @classification = validate_enum!(classification.to_s, CLASSIFICATIONS, "classification")
      @path = path&.to_s
      @line = line
      @column = column
      @message = message
      @evidence = evidence
      @remediation = remediation
      @model = model
      @tenant_column = tenant_column
      @metadata = (metadata || {}).freeze
      freeze
    end

    def fingerprint
      Digest::SHA256.hexdigest([rule_id, path, line, model, evidence, message].map(&:to_s).join("|"))
    end

    def location
      return nil unless path

      line ? "#{path}:#{line}" : path
    end

    def to_h
      {
        "rule_id" => rule_id,
        "title" => title,
        "severity" => severity,
        "confidence" => confidence,
        "classification" => classification,
        "path" => path,
        "line" => line,
        "column" => column,
        "message" => message,
        "evidence" => evidence,
        "remediation" => remediation,
        "model" => model,
        "tenant_column" => tenant_column,
        "fingerprint" => fingerprint,
        "metadata" => metadata
      }
    end

    def severity_rank
      SEVERITIES.index(severity) || SEVERITIES.length
    end

    private

    def validate_enum!(value, allowed, name)
      return value if allowed.include?(value)

      raise ArgumentError, "Invalid #{name}: #{value.inspect}"
    end
  end
end
