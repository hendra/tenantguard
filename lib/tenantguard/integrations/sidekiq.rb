# frozen_string_literal: true

module TenantGuard
  module Integrations
    module SidekiqMiddleware
      # Sidekiq server middleware that clears tenant context before/after each job.
      # Apps should set tenant context explicitly inside the job using trusted args.
      class Server
        def call(_worker, _job, _queue)
          TenantGuard::Context.clear!
          yield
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
