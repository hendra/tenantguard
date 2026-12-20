# frozen_string_literal: true

require_relative "lib/tenantguard/version"

Gem::Specification.new do |spec|
  spec.name = "tenantguard"
  spec.version = TenantGuard::VERSION
  spec.authors = ["Hendra"]
  spec.email = ["hendra@users.noreply.github.com"]

  spec.summary = "Verify tenant isolation. Prevent cross-tenant data leaks."
  spec.description = "An open-source multitenancy isolation verification and security auditing toolkit for Ruby on Rails applications."
  spec.homepage = "https://github.com/hendra/tenantguard"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "#{spec.homepage}/tree/main"
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["documentation_uri"] = "#{spec.homepage}/tree/main/docs"
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  spec.metadata["rubygems_mfa_required"] = "true"

  excluded_path_patterns = %r{\A(?:examples/[^/]+/(?:vendor|log|tmp|storage|node_modules)/|apps/docs/node_modules/|apps/docs/dist/)}
  excluded_file_patterns = /\.(?:gem|sqlite3|sqlite3-journal|log)\z/

  spec.files = Dir.chdir(__dir__) do
    Dir[
      "lib/**/*",
      "exe/*",
      "README.md",
      "LICENSE",
      "CHANGELOG.md",
      "SECURITY.md",
      "CONTRIBUTING.md",
      "CODE_OF_CONDUCT.md",
      "docs/**/*",
      "examples/**/*"
    ].select do |f|
      File.file?(f) &&
        !f.match?(excluded_path_patterns) &&
        !f.match?(excluded_file_patterns)
    end
  end
  spec.bindir = "exe"
  spec.executables = ["tenantguard"]
  spec.require_paths = ["lib"]

  spec.add_runtime_dependency "prism", ">= 0.19.0"

  spec.add_development_dependency "rake", ">= 13.0"
  spec.add_development_dependency "rspec", ">= 3.12"
  spec.add_development_dependency "minitest", ">= 5.0"
  spec.add_development_dependency "activerecord", ">= 7.1"
  spec.add_development_dependency "activesupport", ">= 7.1"
  spec.add_development_dependency "sqlite3", ">= 2.1"
  spec.add_development_dependency "rack", ">= 3.0"
  spec.add_development_dependency "rack-test", ">= 2.1"
  spec.add_development_dependency "pg", ">= 1.5"
end
