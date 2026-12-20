# frozen_string_literal: true

module TenantGuard
  module Integrations
    module ActiveJob
      # Include in an ActiveJob to propagate tenant context.
      # Usage:
      #   class MyJob < ApplicationJob
      #     include TenantGuard::Integrations::ActiveJob
      #   end
      def self.included(base)
        base.extend(ClassMethods)
        base.around_perform do |job, block|
          tenant = TenantGuard::Integrations::ActiveJob.tenant_from_job(job)
          if tenant
            TenantGuard.with_tenant(tenant, &block)
          else
            TenantGuard::Context.clear!
            block.call
          end
        ensure
          TenantGuard::Context.clear!
        end
      end

      module ClassMethods
        def perform_later_with_tenant(tenant, *args, **kwargs)
          tenant_id = tenant.is_a?(Hash) ? (tenant[:id] || tenant["id"]) : (tenant.respond_to?(:id) ? tenant.id : tenant)
          args = args.dup
          if args.first.is_a?(Hash) && !args.first.key?(:tenant_id) && !args.first.key?("tenant_id")
            args[0] = args.first.merge(tenant_id: tenant_id)
          elsif !args.first.is_a?(Hash)
            args.unshift({ tenant_id: tenant_id })
          end

          if kwargs.empty?
            perform_later(*args)
          else
            perform_later(*args, **kwargs)
          end
        end
      end

      def self.tenant_from_job(job)
        # Convention: first arg is a Hash containing :tenant_id or "tenant_id"
        args = job.arguments
        first = args.first
        if first.is_a?(Hash)
          id = first[:tenant_id] || first["tenant_id"]
          return { id: id, model: nil } unless id.nil?
        end
        nil
      end
    end
  end
end
