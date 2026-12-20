# frozen_string_literal: true

require "bundler/setup"
require "tmpdir"
require "fileutils"
require "json"
require "tenantguard"

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.before do
    TenantGuard.reset_configuration!
  end
end
