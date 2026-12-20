# frozen_string_literal: true

require "spec_helper"
require "tenantguard/integrations/active_job"
require "tenantguard/integrations/sidekiq"
require "tenantguard/integrations/cache"
require "active_support/cache"
require "active_support/notifications"

RSpec.describe "Framework integrations" do
  before do
    TenantGuard.reset_configuration!
    TenantGuard.configure do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project"]
      c.runtime_mode = :disabled
    end
  end

  describe "ActiveJob integration module" do
    it "sets tenant context from job args and clears after perform" do
      job_class = Class.new do
        attr_reader :arguments
        def self.around_perform(&block)
          @around = block
        end
        def self.around
          @around
        end
        include TenantGuard::Integrations::ActiveJob

        def initialize(arguments)
          @arguments = arguments
        end
      end

      job = job_class.new([{ tenant_id: 77 }])
      seen = nil
      job_class.around.call(job, -> { seen = TenantGuard.current_tenant_id })
      expect(seen).to eq(77)
      expect(TenantGuard.current_tenant).to be_nil
    end

    it "injects tenant_id when enqueuing with perform_later_with_tenant" do
      job_class = Class.new do
        attr_reader :arguments
        def self.around_perform(&block)
          @around = block
        end
        def self.around
          @around
        end
        include TenantGuard::Integrations::ActiveJob

        def initialize(arguments)
          @arguments = arguments
        end

        def self.perform_later(*args)
          @last_args = args
          :enqueued
        end

        def self.last_args
          @last_args
        end
      end

      result = job_class.perform_later_with_tenant(42, { name: "x" })
      expect(result).to eq(:enqueued)
      expect(job_class.last_args.first[:tenant_id]).to eq(42)
      expect(job_class.last_args.first[:name]).to eq("x")
    end

    it "clears context when no tenant arg present" do
      job_class = Class.new do
        attr_reader :arguments
        def self.around_perform(&block)
          @around = block
        end
        def self.around
          @around
        end
        include TenantGuard::Integrations::ActiveJob
        def initialize(arguments)
          @arguments = arguments
        end
      end

      TenantGuard::Context.set!(999)
      job = job_class.new(["no-tenant"])
      seen = :unset
      job_class.around.call(job, -> { seen = TenantGuard.current_tenant_id })
      expect(seen).to be_nil
      expect(TenantGuard.current_tenant).to be_nil
    end
  end

  describe "Sidekiq middleware" do
    it "clears context around job execution when no tenant payload is present" do
      TenantGuard::Context.set!(55)
      mw = TenantGuard::Integrations::SidekiqMiddleware::Server.new
      seen = nil
      mw.call(double, {}, "default") { seen = TenantGuard.current_tenant }
      expect(seen).to be_nil
      expect(TenantGuard.current_tenant).to be_nil
    end

    it "restores tenant context from job payload and clears after" do
      TenantGuard::Context.set!(55)
      mw = TenantGuard::Integrations::SidekiqMiddleware::Server.new
      seen = nil
      mw.call(double, { "tenant_id" => 88 }, "default") { seen = TenantGuard.current_tenant_id }
      expect(seen).to eq(88)
      expect(TenantGuard.current_tenant).to be_nil
    end

    it "injects tenant_id into job payload on client side" do
      TenantGuard::Context.set!(88)
      mw = TenantGuard::Integrations::SidekiqMiddleware::Client.new
      job = { "class" => "SomeJob", "args" => [] }
      mw.call("SomeJob", job, "default", nil) { true }
      expect(job["tenant_id"]).to eq(88)
    end
  end

  describe "Cache key helper" do
    it "namespaces keys by tenant id" do
      TenantGuard::Context.set!(123)
      expect(TenantGuard::Integrations::Cache.tenant_key("projects")).to eq("tenant:123:projects")
    end

    it "supports explicit tenant" do
      expect(TenantGuard::Integrations::Cache.tenant_key("projects", tenant: 9)).to eq("tenant:9:projects")
    end

    it "does not collide across tenants" do
      a = TenantGuard::Integrations::Cache.tenant_key("projects", tenant: 1)
      b = TenantGuard::Integrations::Cache.tenant_key("projects", tenant: 2)
      expect(a).not_to eq(b)
    end

    it "works with real ActiveSupport::Cache store" do
      store = ActiveSupport::Cache::MemoryStore.new
      store.write(TenantGuard::Integrations::Cache.tenant_key("k", tenant: 1), "A")
      store.write(TenantGuard::Integrations::Cache.tenant_key("k", tenant: 2), "B")
      expect(store.read("tenant:1:k")).to eq("A")
      expect(store.read("tenant:2:k")).to eq("B")
    end
  end
end
