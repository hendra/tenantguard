# frozen_string_literal: true

require "spec_helper"

RSpec.describe TenantGuard::Configuration do
  it "validates runtime mode" do
    config = described_class.new
    config.runtime_mode = :bad
    expect { config.validate! }.to raise_error(TenantGuard::ConfigurationError)
  end

  it "infers tenant column from tenant model" do
    config = described_class.new
    config.tenant_model = "Organization"
    expect(config.normalized_tenant_column).to eq(:organization_id)
  end

  it "accepts explicit tenant column" do
    config = described_class.new
    config.tenant_model = "Account"
    config.tenant_column = :account_id
    expect(config.normalized_tenant_column).to eq(:account_id)
  end

  it "configures via TenantGuard.configure" do
    TenantGuard.configure do |c|
      c.tenant_model = "Organization"
      c.protected_models = ["Project"]
      c.fail_on = "high"
    end

    expect(TenantGuard.configuration.tenant_model).to eq("Organization")
    expect(TenantGuard.configuration.protected_model_names).to eq(["Project"])
  end
end
