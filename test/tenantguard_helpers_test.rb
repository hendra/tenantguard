# frozen_string_literal: true

require_relative "test_helper"
require "tenantguard/test/helpers"

class TenantGuardHelpersTest < Minitest::Test
  include TenantGuard::Test::Helpers

  def setup
    TenantGuard.reset_configuration!
    TenantGuard.configure do |c|
      c.tenant_model = "Organization"
      c.tenant_column = :organization_id
      c.protected_models = ["Project"]
    end
  end

  def test_assert_tenant_isolation_passes
    a = Struct.new(:id).new(1)
    b = Struct.new(:id).new(2)
    data = { 1 => [10], 2 => [20] }
    assert assert_tenant_isolation(a, b) { |t| data[t.id] }
  end

  def test_assert_tenant_isolation_fails_on_overlap
    a = Struct.new(:id).new(1)
    b = Struct.new(:id).new(2)
    data = { 1 => [10], 2 => [10] }
    err = assert_raises(TenantGuard::Error) do
      assert_tenant_isolation(a, b) { |t| data[t.id] }
    end
    assert_match(/Tenant isolation violated/, err.message)
  end

  def test_assert_cross_tenant_denied
    resp = Struct.new(:status).new(404)
    assert assert_cross_tenant_denied(resp)
  end
end
