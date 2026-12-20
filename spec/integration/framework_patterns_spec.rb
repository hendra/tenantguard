# frozen_string_literal: true

require "spec_helper"
require "active_record"
require "tenantguard/integrations/active_job"
require "tenantguard/integrations/cache"
require "tenantguard/test/helpers"

RSpec.describe "Framework integration patterns" do
  before do
    TenantGuard.reset_configuration!
    TenantGuard.configure do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project", "Document"]
      c.runtime_mode = :report
    end
  end

  describe "ActsAsTenant-style pattern" do
    # Simulates acts_as_tenant behavior: app sets current tenant around request.
    it "scopes queries when tenant is set via around-action style" do
      TenantGuard::Context.clear!
      TenantGuard.with_tenant({ id: 7, model: "Organization" }) do
        expect(TenantGuard.current_tenant_id).to eq(7)
      end
      expect(TenantGuard.current_tenant).to be_nil
    end
  end

  describe "Pundit/CanCanCan policy pattern" do
    # Safe pattern: policy checks tenant ownership.
    class DemoPolicy
      def initialize(user_org_id, record)
        @user_org_id = user_org_id
        @record = record
      end

      def show?
        @record.organization_id == @user_org_id
      end
    end

    it "denies cross-tenant access in policy (safe pattern)" do
      record = Struct.new(:organization_id).new(2)
      expect(DemoPolicy.new(1, record).show?).to be(false)
      expect(DemoPolicy.new(2, record).show?).to be(true)
    end

    it "TenantGuard helper catches cross-tenant denial status" do
      extend TenantGuard::Test::Helpers
      expect(assert_cross_tenant_denied(double(status: 404))).to be(true)
    end
  end

  describe "ActiveStorage-style pattern" do
    # Pattern: tenant owns the attachment record; never fetch by unscoped blob id.
    it "detects unscoped lookup in active storage like controller fixture" do
      src = <<~RUBY
        class DocumentsController < ApplicationController
          def show
            @document = ActiveStorage::Attachment.find(params[:id])
          end
        end
      RUBY
      # Not a protected model in config by default, but shows the pattern is reviewable.
      # We verify analyzer handles constant lookup shape.
      config = TenantGuard::Configuration.new.tap do |c|
        c.tenant_model = "Organization"
        c.tenant_column = :organization_id
        c.protected_models = ["Document", "ActiveStorage::Attachment"]
      end
      Dir.mktmpdir do |dir|
        path = File.join(dir, "c.rb")
        File.write(path, src)
        result = TenantGuard::Analyzers::StaticAnalyzer.new(config).scan_file(path)
        expect(result.findings.map(&:rule_id)).to include("TG001")
      end
    end
  end

  describe "Cache isolation pattern" do
    it "prevents key collision between tenants" do
      store = ActiveSupport::Cache::MemoryStore.new
      TenantGuard.with_tenant(1) do
        store.write(TenantGuard::Integrations::Cache.tenant_key("dashboard"), "A")
      end
      TenantGuard.with_tenant(2) do
        store.write(TenantGuard::Integrations::Cache.tenant_key("dashboard"), "B")
      end
      expect(store.read("tenant:1:dashboard")).to eq("A")
      expect(store.read("tenant:2:dashboard")).to eq("B")
    end
  end
end
