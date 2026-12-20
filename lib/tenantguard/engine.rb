# frozen_string_literal: true

begin
  require "rails/engine"
rescue LoadError, StandardError
  # Rails not available or incompatible.
end

module TenantGuard
  if defined?(Rails::Engine)
    class Engine < ::Rails::Engine
      isolate_namespace TenantGuard

      initializer "tenantguard.middleware" do |app|
        next unless TenantGuard.configuration.runtime_mode != :disabled

        require_relative "integrations/rack_middleware"
        app.middleware.use TenantGuard::Integrations::RackMiddleware
      end
    end
  end
end
