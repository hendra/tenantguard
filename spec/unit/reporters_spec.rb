# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Reporters" do
  let(:finding) do
    TenantGuard::Finding.new(
      rule_id: "TG001",
      title: "Unscoped protected model lookup via find",
      severity: "high",
      confidence: "medium",
      classification: "potential",
      path: "app/controllers/projects_controller.rb",
      line: 10,
      message: "Unsafe lookup",
      evidence: "Project.find(params[:id])",
      remediation: "Scope by tenant"
    )
  end

  let(:result) { TenantGuard::Result.new(findings: [finding], scanned_files: ["app/controllers/projects_controller.rb"]) }

  it "renders JSON" do
    json = TenantGuard::Reporters::JsonReporter.new(result).render
    data = JSON.parse(json)
    expect(data["schema_version"]).to eq("1.0.0")
    expect(data["findings"].first["rule_id"]).to eq("TG001")
  end

  it "renders escaped HTML" do
    xss = TenantGuard::Finding.new(
      rule_id: "TG001", title: "t", severity: "high", confidence: "medium",
      classification: "potential", path: "x.rb", line: 1,
      message: "<script>alert(1)</script>", evidence: "<img onerror=x>", remediation: "r"
    )
    html = TenantGuard::Reporters::HtmlReporter.new(TenantGuard::Result.new(findings: [xss])).render
    expect(html).to include("&lt;script&gt;alert(1)&lt;/script&gt;")
    expect(html).not_to include("<script>alert(1)</script>")
  end

  it "renders SARIF" do
    sarif = JSON.parse(TenantGuard::Reporters::SarifReporter.new(result).render)
    expect(sarif["version"]).to eq("2.1.0")
    expect(sarif["runs"][0]["results"][0]["ruleId"]).to eq("TG001")
  end
end
