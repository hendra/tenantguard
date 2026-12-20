# frozen_string_literal: true

require "spec_helper"
require "rack"
require "rack/test"
require "tenantguard/integrations/rack_middleware"

RSpec.describe TenantGuard::Integrations::RackMiddleware do
  include Rack::Test::Methods

  let(:inner) do
    lambda do |_env|
      TenantGuard::Context.set!({ id: 42, model: "Org" })
      [200, { "content-type" => "text/plain" }, ["ok"]]
    end
  end

  let(:app) { described_class.new(inner) }

  it "clears tenant context after request" do
    TenantGuard::Context.clear!
    get "/"
    expect(last_response.status).to eq(200)
    expect(TenantGuard::Context.current_tenant).to be_nil
  end

  it "clears tenant context on exception" do
    bad = described_class.new(lambda do |_env|
      TenantGuard::Context.set!({ id: 99, model: "Org" })
      raise "boom"
    end)

    expect { bad.call(Rack::MockRequest.env_for("/")) }.to raise_error("boom")
    expect(TenantGuard::Context.current_tenant).to be_nil
  end
end
