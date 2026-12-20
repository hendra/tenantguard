# frozen_string_literal: true

module TenantGuard
  module Integrations
    module SidekiqMiddleware
      # Sidekiq server middleware that clears tenant context before/after each job.
      # If the job payload contains tenant_id (set by the client middleware or app code),
      # it is used to establish tenant context for the duration of the job.
      class Server
        def call(_worker, job, _queue)
          TenantGuard::Context.clear!
          tenant_id = job["tenant_id"] || job[:tenant_id]
          if tenant_id.nil?
            yield
          else
            TenantGuard.with_tenant({ id: tenant_id, model: nil }) { yield }
          end
        ensure
          TenantGuard::Context.clear!
        end
      end

      # Sidekiq client middleware can inject tenant_id into job payload.
      class Client
        def call(_worker_class, job, _queue, _redis_pool = nil)
          if TenantGuard::Context.present? && !job.key?("tenant_id")
            job["tenant_id"] = TenantGuard.current_tenant_id
          end
          yield
        end
      end
    end
  end
end
