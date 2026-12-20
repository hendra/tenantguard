# frozen_string_literal: true

require "spec_helper"
require "tenantguard/test/helpers"

RSpec.describe TenantGuard::Test::Helpers do
  include described_class

  before do
    TenantGuard.configure do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project"]
    end
  end

  it "asserts tenant isolation when ids do not overlap" do
    tenant_a = double(id: 1)
    tenant_b = double(id: 2)
    data = { 1 => [10, 11], 2 => [20, 21] }
    expect(assert_tenant_isolation(tenant_a, tenant_b) { |t| data[t.id] }).to be(true)
  end

  it "raises when tenant isolation is violated" do
    tenant_a = double(id: 1)
    tenant_b = double(id: 2)
    data = { 1 => [10, 11], 2 => [11, 21] }
    expect {
      assert_tenant_isolation(tenant_a, tenant_b) { |t| data[t.id] }
    }.to raise_error(TenantGuard::Error, /Tenant isolation violated/)
  end

  it "asserts record belongs to tenant" do
    record = Struct.new(:organization_id).new(5)
    tenant = double(id: 5)
    expect(assert_belongs_to_tenant(record, tenant)).to be(true)
  end

  it "raises when record belongs to different tenant" do
    record = Struct.new(:organization_id).new(5)
    tenant = double(id: 6)
    expect {
      assert_belongs_to_tenant(record, tenant)
    }.to raise_error(TenantGuard::Error, /Expected record/)
  end

  it "asserts cross-tenant denied status" do
    resp = double(status: 404)
    expect(assert_cross_tenant_denied(resp)).to be(true)
    expect {
      assert_cross_tenant_denied(double(status: 200))
    }.to raise_error(TenantGuard::Error, /denied/)
  end
end
