# frozen_string_literal: true

require "tenantguard"
require "tenantguard/test/helpers"

RSpec.configure do |config|
  config.include TenantGuard::Test::Helpers
end
