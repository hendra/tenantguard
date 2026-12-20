# frozen_string_literal: true

module TenantGuard
  class TenantResolver
    def initialize(configuration)
      @configuration = configuration
    end

    def resolve(record: nil, request: nil, job: nil)
      if @configuration.tenant_resolver
        return normalize(@configuration.tenant_resolver.call({
          record: record,
          request: request,
          job: job,
          context: Context.current_tenant
        }))
      end

      return normalize(Context.current_tenant) if Context.present?

      nil
    end

    def resolve!(**kwargs)
      tenant = resolve(**kwargs)
      if tenant.nil?
        raise MissingTenantContextError, "No tenant context resolved. Configure a tenant resolver or set TenantGuard context explicitly."
      end

      tenant
    end

    private

    def normalize(tenant)
      return nil if tenant.nil?
      return tenant[:id] if tenant.is_a?(Hash) && tenant.key?(:id)
      return tenant.id if tenant.respond_to?(:id)

      tenant
    end
  end
end
