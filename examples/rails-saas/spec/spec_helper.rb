# frozen_string_literal: true
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rspec/rails"
require "rack/test"

ActiveRecord::Migration.verbose = false
ActiveRecord::MigrationContext.new(File.expand_path("../db/migrate", __dir__)).migrate

RSpec.configure do |config|
  config.include Rack::Test::Methods
  config.before(:each) do
    Document.delete_all
    Project.delete_all
    User.delete_all
    Organization.delete_all
    TenantGuard::Context.clear!
  end
end

def app
  Rails.application
end
