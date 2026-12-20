# frozen_string_literal: true

require "spec_helper"

RSpec.describe TenantGuard::Analyzers::StaticAnalyzer do
  let(:config) do
    TenantGuard::Configuration.new.tap do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project", "Invoice"]
      c.global_models = ["Country"]
    end
  end

  it "detects unscoped find on protected model" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "controller.rb")
      File.write(path, <<~RUBY)
        class ProjectsController
          def show
            @project = Project.find(params[:id])
          end
        end
      RUBY

      result = described_class.new(config).scan_file(path)
      expect(result.findings.map(&:rule_id)).to include("TG001")
    end
  end

  it "detects unscoped bypass" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "model.rb")
      File.write(path, "Project.unscoped.all\n")
      result = described_class.new(config).scan_file(path)
      expect(result.findings.map(&:rule_id)).to include("TG003")
    end
  end

  it "detects tenant assignment from params" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "controller.rb")
      File.write(path, <<~RUBY)
        class ProjectsController
          def create
            Project.create!(name: params[:name], organization_id: params[:organization_id])
          end
        end
      RUBY
      result = described_class.new(config).scan_file(path)
      expect(result.findings.map(&:rule_id)).to include("TG007")
    end
  end

  it "does not flag safe tenant-scoped where" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "safe.rb")
      File.write(path, <<~RUBY)
        class ProjectsController
          def index
            @projects = Project.where(organization_id: current_tenant.id)
          end
        end
      RUBY
      result = described_class.new(config).scan_file(path)
      expect(result.findings.map(&:rule_id)).not_to include("TG002")
    end
  end
end
