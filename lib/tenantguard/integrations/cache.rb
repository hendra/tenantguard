# frozen_string_literal: true

module TenantGuard
  module Integrations
    module Cache
      # Returns a tenant-namespaced cache key to prevent cross-tenant cache leakage.
      def self.tenant_key(key, tenant: TenantGuard.current_tenant)
        tenant_id = if tenant.nil?
                      "no-tenant"
                    elsif tenant.is_a?(Hash)
                      tenant[:id]
                    elsif tenant.respond_to?(:id)
                      tenant.id
                    else
                      tenant
                    end
        "tenant:#{tenant_id}:#{key}"
      end
    end
  end
end
