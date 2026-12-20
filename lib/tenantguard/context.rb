# frozen_string_literal: true

module TenantGuard
  module Context
    THREAD_KEY = :tenantguard_tenant_stack

    class << self
      def current_tenant
        stack.last
      end

      def current_tenant_id
        tenant = current_tenant
        return nil if tenant.nil?
        return tenant[:id] if tenant.is_a?(Hash) && tenant.key?(:id)

        tenant
      end

      def with_tenant(tenant)
        push(tenant)
        yield
      ensure
        pop
      end

      def push(tenant)
        normalized = normalize_tenant(tenant)
        stack << normalized
        normalized
      end

      def pop
        stack.pop
      end

      def clear!
        Thread.current[THREAD_KEY] = []
        nil
      end

      def set!(tenant)
        clear!
        push(tenant)
      end

      def present?
        !current_tenant.nil?
      end

      def stack
        Thread.current[THREAD_KEY] ||= []
      end

      private

      def normalize_tenant(tenant)
        return nil if tenant.nil?

        if tenant.is_a?(Hash)
          unless tenant.key?(:id)
            raise ContextError, "tenant hash must include :id"
          end
          return tenant.dup.freeze
        end

        if tenant.respond_to?(:id)
          { id: tenant.id, model: tenant.class.name }.freeze
        else
          { id: tenant, model: nil }.freeze
        end
      end
    end
  end
end
