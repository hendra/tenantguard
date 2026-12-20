# frozen_string_literal: true

module TenantGuard
  module Analyzers
    class Base
      attr_reader :config

      def initialize(config = TenantGuard.configuration)
        @config = config
      end
    end
  end
end
