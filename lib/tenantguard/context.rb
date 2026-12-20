# frozen_string_literal: true

module TenantGuard
  module Context
    THREAD_KEY = :tenantguard_tenant_stacks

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
        s = stack
        value = s.pop
        cleanup_if_empty!
        value
      end

      def clear!
        fiber_stacks.delete(Fiber.current.object_id)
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
        fiber_stacks[Fiber.current.object_id] ||= []
      end

      private

      def fiber_stacks
        Thread.current[THREAD_KEY] ||= {}
      end

      def cleanup_if_empty!
        fid = Fiber.current.object_id
        s = fiber_stacks[fid]
        fiber_stacks.delete(fid) if s && s.empty?
      end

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
