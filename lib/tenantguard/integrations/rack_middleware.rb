# frozen_string_literal: true

module TenantGuard
  module Integrations
    class RackMiddleware
      def initialize(app, config: TenantGuard.configuration)
        @app = app
        @config = config
      end

      def call(env)
        TenantGuard::Context.clear!
        @app.call(env)
      ensure
        TenantGuard::Context.clear!
      end
    end
  end
end
