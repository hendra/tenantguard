# frozen_string_literal: true

require "tenantguard"
require "tenantguard/test/helpers"

module Minitest
  class Test
    include TenantGuard::Test::Helpers
  end
end
