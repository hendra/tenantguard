# frozen_string_literal: true

require "spec_helper"
require "active_record"
require "active_support/notifications"

RSpec.describe "Runtime ActiveRecord notifications" do
  before(:all) do
    ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
    ActiveRecord::Schema.verbose = false
    ActiveRecord::Schema.define do
      create_table :organizations, force: true do |t|
        t.string :name
      end
      create_table :projects, force: true do |t|
        t.integer :organization_id
        t.string :name
      end
    end

    Object.const_set(:RuntimeOrg, Class.new(ActiveRecord::Base)) unless defined?(RuntimeOrg)
    RuntimeOrg.table_name = "organizations"
    Object.const_set(:RuntimeProject, Class.new(ActiveRecord::Base)) unless defined?(RuntimeProject)
    RuntimeProject.table_name = "projects"
  end

  after(:all) do
    ActiveRecord::Base.connection.disconnect!
  end

  before do
    RuntimeOrg.delete_all
    RuntimeProject.delete_all
    TenantGuard.reset_configuration!
    TenantGuard.configure do |c|
      c.tenant_model = "RuntimeOrg"
      c.tenant_column = :organization_id
      c.protected_models = ["RuntimeProject"]
      c.runtime_mode = :report
    end
  end

  it "subscribes to sql.active_record and records missing tenant context" do
    tracker = TenantGuard::Instrumentation::QueryTracker.new(TenantGuard.configuration)
    expect(tracker.subscribe!).to be(true)

    TenantGuard::Context.clear!
    RuntimeProject.where(name: "x").to_a

    expect(tracker.violations).not_to be_empty
    expect(tracker.violations.map { |v| v["type"] }).to include("missing_tenant_context")
  ensure
    tracker.unsubscribe!
  end

  it "does not record violation when tenant context is present and query is scoped" do
    org = RuntimeOrg.create!(name: "A")
    RuntimeProject.create!(name: "P", organization_id: org.id)

    tracker = TenantGuard::Instrumentation::QueryTracker.new(TenantGuard.configuration)
    tracker.subscribe!
    TenantGuard.with_tenant(org) do
      RuntimeProject.where(organization_id: org.id).to_a
    end

    missing = tracker.violations.select { |v| v["type"] == "missing_tenant_context" }
    mismatch = tracker.violations.select { |v| v["type"] == "cross_tenant_query" }
    expect(missing).to be_empty
    expect(mismatch).to be_empty
  ensure
    tracker.unsubscribe!
  end

  it "detects cross-tenant literal mismatch in strict/report mode" do
    org_a = RuntimeOrg.create!(name: "A")
    org_b = RuntimeOrg.create!(name: "B")
    RuntimeProject.create!(name: "A", organization_id: org_a.id)
    RuntimeProject.create!(name: "B", organization_id: org_b.id)

    tracker = TenantGuard::Instrumentation::QueryTracker.new(TenantGuard.configuration)
    tracker.subscribe!
    TenantGuard.with_tenant(org_a) do
      # Deliberately query org_b while context is org_a
      RuntimeProject.where(organization_id: org_b.id).to_a
    end

    expect(tracker.violations.map { |v| v["type"] }).to include("cross_tenant_query")
  ensure
    tracker.unsubscribe!
  end

  it "raises in strict mode on missing tenant context" do
    TenantGuard.configure do |c|
      c.tenant_model = "RuntimeOrg"
      c.tenant_column = :organization_id
      c.protected_models = ["RuntimeProject"]
      c.runtime_mode = :strict
    end
    tracker = TenantGuard::Instrumentation::QueryTracker.new(TenantGuard.configuration)
    tracker.subscribe!
    TenantGuard::Context.clear!
    expect {
      RuntimeProject.where(name: "x").to_a
    }.to raise_error(TenantGuard::MissingTenantContextError)
  ensure
    tracker.unsubscribe!
    TenantGuard.configure do |c|
      c.tenant_model = "RuntimeOrg"
      c.tenant_column = :organization_id
      c.protected_models = ["RuntimeProject"]
      c.runtime_mode = :report
    end
  end

  it "wires through TenantGuard.subscribe_runtime! and cleans up on reset" do
    TenantGuard.configure do |c|
      c.tenant_model = "RuntimeOrg"
      c.tenant_column = :organization_id
      c.protected_models = ["RuntimeProject"]
      c.runtime_mode = :report
    end
    tracker = TenantGuard.subscribe_runtime!
    expect(tracker).to be_a(TenantGuard::Instrumentation::QueryTracker)

    TenantGuard::Context.clear!
    RuntimeProject.where(name: "x").to_a
    expect(tracker.violations.map { |v| v["type"] }).to include("missing_tenant_context")

    TenantGuard.reset_configuration!
    # After reset, context is cleared and runtime unsubscribed.
    expect(TenantGuard::Context.current_tenant).to be_nil
    # Reconfigure for subsequent tests safety.
    TenantGuard.configure do |c|
      c.tenant_model = "RuntimeOrg"
      c.tenant_column = :organization_id
      c.protected_models = ["RuntimeProject"]
      c.runtime_mode = :report
    end
  end
end
