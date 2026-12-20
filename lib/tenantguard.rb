# frozen_string_literal: true

require "json"
require "pathname"

require_relative "tenantguard/version"
require_relative "tenantguard/errors"
require_relative "tenantguard/configuration"
require_relative "tenantguard/finding"
require_relative "tenantguard/result"
require_relative "tenantguard/context"
require_relative "tenantguard/tenant_resolver"
require_relative "tenantguard/model_registry"
require_relative "tenantguard/analyzers/base"
require_relative "tenantguard/analyzers/static_analyzer"
require_relative "tenantguard/instrumentation/query_tracker"
require_relative "tenantguard/database/auditor"
require_relative "tenantguard/reporters/base"
require_relative "tenantguard/reporters/terminal_reporter"
require_relative "tenantguard/reporters/json_reporter"
require_relative "tenantguard/reporters/html_reporter"
require_relative "tenantguard/reporters/sarif_reporter"
require_relative "tenantguard/cli"
require_relative "tenantguard/runner"

begin
  require_relative "tenantguard/engine"
rescue LoadError, StandardError
  # Rails is optional.
end

module TenantGuard
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
      configuration.validate!
      @model_registry = nil
      configuration
    end

    def reset_configuration!
      unsubscribe_runtime!
      @configuration = Configuration.new
      @model_registry = nil
      Context.clear!
    end

    def model_registry
      @model_registry ||= ModelRegistry.new(configuration)
    end

    def with_tenant(tenant, &block)
      Context.with_tenant(tenant, &block)
    end

    def current_tenant
      Context.current_tenant
    end

    def current_tenant_id
      Context.current_tenant_id
    end

    def runtime_tracker
      @runtime_tracker ||= Instrumentation::QueryTracker.new(configuration)
    end

    def subscribe_runtime!
      @runtime_tracker = Instrumentation::QueryTracker.new(configuration)
      @runtime_tracker.subscribe!
      @runtime_tracker
    end

    def unsubscribe_runtime!
      @runtime_tracker&.unsubscribe!
      @runtime_tracker = nil
    end
  end
end
