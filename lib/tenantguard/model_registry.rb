# frozen_string_literal: true

module TenantGuard
  class ModelRegistry
    def initialize(configuration)
      @configuration = configuration
    end

    def protected_model_names
      names = @configuration.protected_model_names
      return names unless names.empty?

      discover_from_active_record
    end

    def global_model_names
      @configuration.global_model_names
    end

    def protected_model?(name)
      protected_model_names.include?(name.to_s)
    end

    def global_model?(name)
      global_model_names.include?(name.to_s)
    end

    def tenant_column_for(_model_name)
      @configuration.normalized_tenant_column
    end

    def discover_from_active_record
      return [] unless defined?(ActiveRecord::Base)

      column = @configuration.normalized_tenant_column.to_s
      ActiveRecord::Base.descendants.filter_map do |model|
        next if model.abstract_class?
        next unless model.table_exists?
        next unless model.column_names.include?(column)
        next if global_model?(model.name)

        model.name
      end
    rescue StandardError
      []
    end
  end
end
