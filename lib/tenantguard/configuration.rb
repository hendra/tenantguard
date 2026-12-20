# frozen_string_literal: true

module TenantGuard
  class Configuration
    attr_accessor :tenant_model,
                  :tenant_column,
                  :tenant_models,
                  :protected_models,
                  :global_models,
                  :strict_mode,
                  :runtime_mode,
                  :tenant_resolver,
                  :excluded_paths,
                  :baseline_path,
                  :fail_on,
                  :logger,
                  :redact_patterns

    VALID_RUNTIME_MODES = %i[disabled report strict].freeze
    VALID_SEVERITIES = %w[critical high medium low info].freeze

    def initialize
      @tenant_model = nil
      @tenant_column = nil
      @tenant_models = []
      @protected_models = []
      @global_models = []
      @strict_mode = false
      @runtime_mode = :disabled
      @tenant_resolver = nil
      @excluded_paths = ["vendor/", "node_modules/", "tmp/", "spec/", "test/"]
      @baseline_path = nil
      @fail_on = "high"
      @logger = nil
      @redact_patterns = []
    end

    def validate!
      unless tenant_column.nil? || tenant_column.is_a?(Symbol) || tenant_column.is_a?(String)
        raise ConfigurationError, "tenant_column must be a Symbol or String"
      end

      unless VALID_RUNTIME_MODES.include?(runtime_mode)
        raise ConfigurationError, "runtime_mode must be one of #{VALID_RUNTIME_MODES.join(', ')}"
      end

      unless VALID_SEVERITIES.include?(fail_on.to_s)
        raise ConfigurationError, "fail_on must be one of #{VALID_SEVERITIES.join(', ')}"
      end

      if tenant_resolver && !tenant_resolver.respond_to?(:call)
        raise ConfigurationError, "tenant_resolver must respond to #call"
      end

      # Allow unconfigured tenant model/protected models for commands like rules/version.
      true
    end

    def normalized_tenant_column
      (tenant_column || infer_tenant_column).to_sym
    end

    def all_tenant_models
      models = []
      models << tenant_model if tenant_model
      models.concat(Array(tenant_models))
      models.compact.map(&:to_s).uniq
    end

    def protected_model_names
      Array(protected_models).map(&:to_s).uniq
    end

    def global_model_names
      Array(global_models).map(&:to_s).uniq
    end

    def configured?
      !all_tenant_models.empty? || !protected_model_names.empty?
    end

    def severity_threshold
      VALID_SEVERITIES.index(fail_on.to_s) || VALID_SEVERITIES.index("high")
    end

    def severity_at_or_above_threshold?(severity)
      idx = VALID_SEVERITIES.index(severity.to_s)
      return false if idx.nil?

      idx <= severity_threshold
    end

    private

    def infer_tenant_column
      return :tenant_id if all_tenant_models.empty?

      "#{underscore(all_tenant_models.first)}_id".to_sym
    end

    def underscore(name)
      name.to_s
            .gsub("::", "/")
            .gsub(/([A-Z]+)([A-Z][a-z])/, '\1_\2')
            .gsub(/([a-z\d])([A-Z])/, '\1_\2')
            .tr("-", "_")
            .downcase
            .split("/")
            .last
    end
  end
end
