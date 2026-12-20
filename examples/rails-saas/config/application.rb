# frozen_string_literal: true
require_relative "boot"
require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module RailsSaasDemo
  class Application < Rails::Application
    config.load_defaults 8.0
    config.eager_load = false
    config.root = File.expand_path("..", __dir__)
    config.consider_all_requests_local = true
    config.secret_key_base = "tenantguard-demo-secret-key-base-for-local-test-only"
    config.hosts.clear
    config.generators.system_tests = nil
  end
end
