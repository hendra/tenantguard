# frozen_string_literal: true

begin
  require "rails/generators"
rescue LoadError
end

module Tenantguard
  module Generators
    class InstallGenerator < (defined?(Rails::Generators::Base) ? Rails::Generators::Base : Object)
      if defined?(Rails::Generators::Base)
        source_root File.expand_path("templates", __dir__)
        desc "Creates a TenantGuard initializer"

        def copy_initializer
          template "tenantguard_initializer.rb", "config/initializers/tenantguard.rb"
        end
      end
    end
  end
end
