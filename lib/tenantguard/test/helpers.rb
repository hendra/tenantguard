# frozen_string_literal: true

module TenantGuard
  module Test
    module Helpers
      # Runs a block as the given tenant, ensuring context cleanup.
      def with_tenant(tenant, &block)
        TenantGuard.with_tenant(tenant, &block)
      end

      # Asserts that two tenant contexts cannot see each other's records via a query block.
      # Usage:
      #   assert_tenant_isolation(tenant_a, tenant_b) { |t| Project.where(organization_id: t.id).pluck(:id) }
      def assert_tenant_isolation(tenant_a, tenant_b)
        raise ArgumentError, "block required" unless block_given?

        ids_a = Array(yield(tenant_a)).map(&:to_s)
        ids_b = Array(yield(tenant_b)).map(&:to_s)
        overlap = ids_a & ids_b
        return true if overlap.empty?

        raise TenantGuard::Error, "Tenant isolation violated: overlapping ids #{overlap.inspect}"
      end

      # Asserts that a record belongs to the expected tenant.
      def assert_belongs_to_tenant(record, tenant, column: TenantGuard.configuration.normalized_tenant_column)
        actual = record.public_send(column)
        expected = tenant.respond_to?(:id) ? tenant.id : tenant
        return true if actual.to_s == expected.to_s

        raise TenantGuard::Error, "Expected record #{record.class}##{record.respond_to?(:id) ? record.id : "?"} to belong to tenant #{expected}, got #{actual.inspect}"
      end

      # Asserts cross-tenant access is denied by controller behavior (status code).
      def assert_cross_tenant_denied(response_or_status, allowed: [403, 404])
        status = if response_or_status.respond_to?(:status)
                   response_or_status.status
                 else
                   Integer(response_or_status)
                 end
        return true if allowed.include?(status)

        raise TenantGuard::Error, "Expected cross-tenant access to be denied with one of #{allowed.inspect}, got #{status.inspect}"
      end

      # Captures runtime tracker violations during a block.
      def capture_tenantguard_violations
        tracker = TenantGuard.subscribe_runtime!
        yield tracker
        tracker.violations.dup
      ensure
        TenantGuard.unsubscribe_runtime!
      end
    end
  end
end
