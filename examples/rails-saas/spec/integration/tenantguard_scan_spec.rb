# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe "TenantGuard static scan on demo" do
  it "detects vulnerable fixture findings" do
    config = TenantGuard::Configuration.new.tap do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project", "Document"]
      c.excluded_paths = [] # scan fixture dir explicitly
    end

    result = TenantGuard::Analyzers::StaticAnalyzer.new(config).scan_path(
      File.expand_path("../../../../spec/fixtures/vulnerable", __dir__)
    )

    ids = result.findings.map(&:rule_id)
    expect(ids).to include("TG001")
    expect(ids).to include("TG007")
    expect(ids).to include("TG008")
    expect(ids).to include("TG009")
  end

  it "does not flag safe demo controllers for direct tenant assignment from params" do
    config = TenantGuard::Configuration.new.tap do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project", "Document"]
    end

    safe = File.expand_path("../../app/controllers/projects_controller.rb", __dir__)
    result = TenantGuard::Analyzers::StaticAnalyzer.new(config).scan_file(safe)
    ids = result.findings.map(&:rule_id)

    # Safe controller scopes through current_organization.projects and never accepts tenant id from params.
    expect(ids).not_to include("TG007")
    expect(ids).not_to include("TG003")
    expect(ids).not_to include("TG004")
  end
end
