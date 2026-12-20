# frozen_string_literal: true

require_relative "../spec_helper"

RSpec.describe "Tenant isolation (secure demo)", type: :request do
  let!(:org_a) { Organization.create!(name: "Acme") }
  let!(:org_b) { Organization.create!(name: "Globex") }
  let!(:project_a) { Project.create!(name: "A1", organization: org_a) }
  let!(:project_b) { Project.create!(name: "B1", organization: org_b) }

  def tenant_headers(org)
    { "HTTP_X_DEMO_TENANT_ID" => org.id.to_s }
  end

  it "lists only current tenant projects" do
    get "/projects", {}, tenant_headers(org_a)
    expect(last_response.status).to eq(200)
    body = JSON.parse(last_response.body)
    ids = body.map { |p| p["id"] }
    expect(ids).to contain_exactly(project_a.id)
    expect(ids).not_to include(project_b.id)
  end

  it "denies cross-tenant show as not found" do
    get "/projects/#{project_b.id}", {}, tenant_headers(org_a)
    expect(last_response.status).to eq(404)
  end

  it "creates project in current tenant only" do
    post "/projects", { name: "New" }, tenant_headers(org_a)
    expect(last_response.status).to eq(201)
    body = JSON.parse(last_response.body)
    created = Project.find(body["id"])
    expect(created.organization_id).to eq(org_a.id)
  end

  it "rejects requests without tenant context" do
    get "/projects"
    expect(last_response.status).to eq(401)
  end
end
