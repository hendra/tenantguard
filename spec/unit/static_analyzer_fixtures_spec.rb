# frozen_string_literal: true

require "spec_helper"

RSpec.describe TenantGuard::Analyzers::StaticAnalyzer do
  let(:config) do
    TenantGuard::Configuration.new.tap do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project", "Invoice", "Document"]
      c.global_models = ["Country"]
    end
  end

  def scan_source(source, path: "app/controllers/projects_controller.rb")
    Dir.mktmpdir do |dir|
      full = File.join(dir, File.basename(path))
      FileUtils.mkdir_p(File.dirname(full))
      File.write(full, source)
      described_class.new(config).scan_file(full)
    end
  end

  def rule_ids(source, path: "app/controllers/projects_controller.rb")
    scan_source(source, path: path).findings.map(&:rule_id)
  end

  describe "safe vs unsafe find/find_by/where fixtures" do
    it "flags unsafe find(params[:id])" do
      src = <<~RUBY
        class ProjectsController
          def show
            @project = Project.find(params[:id])
          end
        end
      RUBY
      expect(rule_ids(src)).to include("TG001")
    end

    it "flags unsafe find_by(id: ...)" do
      src = <<~RUBY
        class ProjectsController
          def show
            @project = Project.find_by(id: params[:id])
          end
        end
      RUBY
      expect(rule_ids(src)).to include("TG001")
    end

    it "flags unsafe where without tenant" do
      src = <<~RUBY
        class ProjectsController
          def index
            @projects = Project.where(status: "active")
          end
        end
      RUBY
      expect(rule_ids(src)).to include("TG002")
    end

    it "does not flag where scoped by tenant column" do
      src = <<~RUBY
        class ProjectsController
          def index
            @projects = Project.where(organization_id: current_tenant.id, status: "active")
          end
        end
      RUBY
      ids = rule_ids(src)
      expect(ids).not_to include("TG002")
      expect(ids).not_to include("TG001")
    end

    it "does not flag find_by scoped by tenant column" do
      src = <<~RUBY
        class ProjectsController
          def show
            @project = Project.find_by(id: params[:id], organization_id: current_tenant.id)
          end
        end
      RUBY
      expect(rule_ids(src)).not_to include("TG001")
    end

    it "does not flag scoped association lookup through current_tenant" do
      src = <<~RUBY
        class ProjectsController
          def show
            @project = current_tenant.projects.find(params[:id])
          end
        end
      RUBY
      expect(rule_ids(src)).not_to include("TG001")
    end

    it "flags chained unscoped where" do
      src = <<~RUBY
        class ProjectsController
          def index
            @projects = Project.joins(:tasks).where(status: "active")
          end
        end
      RUBY
      expect(rule_ids(src)).to include("TG002")
    end
  end

  describe "bulk writes" do
    it "flags update_all on protected model without tenant scope" do
      src = <<~RUBY
        class MaintenanceJob
          def perform
            Project.update_all(status: "archived")
          end
        end
      RUBY
      expect(rule_ids(src, path: "app/jobs/maintenance_job.rb")).to include("TG004")
    end

    it "flags delete_all on unscoped relation" do
      src = <<~RUBY
        class Cleanup
          def run
            Project.where(status: "old").delete_all
          end
        end
      RUBY
      expect(rule_ids(src)).to include("TG004")
    end

    it "flags destroy_all on protected model" do
      src = <<~RUBY
        Project.destroy_all
      RUBY
      expect(rule_ids(src)).to include("TG004")
    end

    it "does not flag update_all when tenant scoped" do
      src = <<~RUBY
        class MaintenanceJob
          def perform
            Project.where(organization_id: current_tenant.id).update_all(status: "archived")
          end
        end
      RUBY
      expect(rule_ids(src, path: "app/jobs/maintenance_job.rb")).not_to include("TG004")
    end
  end

  describe "raw SQL" do
    it "flags find_by_sql without tenant column" do
      src = <<~RUBY
        class Reports
          def run
            Project.find_by_sql("SELECT * FROM projects WHERE status = 'active'")
          end
        end
      RUBY
      expect(rule_ids(src)).to include("TG005")
    end

    it "flags execute without tenant column" do
      src = <<~RUBY
        class Reports
          def run
            ActiveRecord::Base.connection.execute("SELECT * FROM projects WHERE id = 1")
          end
        end
      RUBY
      expect(rule_ids(src)).to include("TG005")
    end

    it "does not flag raw SQL that includes tenant column" do
      src = <<~RUBY
        class Reports
          def run
            Project.find_by_sql(["SELECT * FROM projects WHERE organization_id = ?", current_tenant.id])
          end
        end
      RUBY
      expect(rule_ids(src)).not_to include("TG005")
    end
  end

  describe "nested associations / joins" do
    it "flags joins on protected model without tenant scope as review point" do
      src = <<~RUBY
        class ProjectsController
          def index
            @projects = Project.joins(:tasks).where(tasks: { status: "open" })
          end
        end
      RUBY
      ids = rule_ids(src)
      # joins is flagged as TG006 (and where chain may also be flagged as TG002)
      expect(ids).to include("TG006")
    end

    it "does not flag joins when tenant scoped" do
      src = <<~RUBY
        class ProjectsController
          def index
            @projects = Project.where(organization_id: current_tenant.id).joins(:tasks)
          end
        end
      RUBY
      expect(rule_ids(src)).not_to include("TG006")
    end
  end

  describe "exports" do
    it "flags unscoped all/export in export context" do
      src = <<~RUBY
        class ProjectsExport
          def to_csv
            Project.all.find_each do |p|
              yield p
            end
          end
        end
      RUBY
      ids = rule_ids(src, path: "app/exports/projects_export.rb")
      expect(ids).to include("TG009")
    end

    it "does not flag tenant-scoped export" do
      src = <<~RUBY
        class ProjectsExport
          def to_csv
            Project.where(organization_id: current_tenant.id).find_each do |p|
              yield p
            end
          end
        end
      RUBY
      expect(rule_ids(src, path: "app/exports/projects_export.rb")).not_to include("TG009")
    end
  end

  describe "jobs" do
    it "flags unsafe job lookup without tenant scope" do
      src = <<~RUBY
        class SyncProjectJob < ApplicationJob
          def perform(project_id)
            project = Project.find(project_id)
            project.sync!
          end
        end
      RUBY
      ids = rule_ids(src, path: "app/jobs/sync_project_job.rb")
      expect(ids).to include("TG008")
      expect(ids).to include("TG001")
    end

    it "does not flag job lookup when tenant is scoped" do
      src = <<~RUBY
        class SyncProjectJob < ApplicationJob
          def perform(organization_id, project_id)
            project = Project.where(organization_id: organization_id).find_by(id: project_id)
            project&.sync!
          end
        end
      RUBY
      expect(rule_ids(src, path: "app/jobs/sync_project_job.rb")).not_to include("TG008")
    end
  end

  describe "tenant assignment from params" do
    it "flags mass-assignment style organization_id from params" do
      src = <<~RUBY
        class ProjectsController
          def create
            Project.create!(params.permit(:name, :organization_id))
          end
        end
      RUBY
      # The create call itself may not be flagged as TG007 because TG007 looks for attr assignment;
      # but we should at least flag the unscoped nature via other rules. This is a known limitation.
      # We explicitly test the direct assignment case.
      src2 = <<~RUBY
        class ProjectsController
          def create
            Project.create!(name: params[:name], organization_id: params[:organization_id])
          end
        end
      RUBY
      expect(rule_ids(src2)).to include("TG007")
    end
  end
end
