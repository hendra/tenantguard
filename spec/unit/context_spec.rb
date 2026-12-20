# frozen_string_literal: true

require "spec_helper"

RSpec.describe TenantGuard::Context do
  it "sets and restores tenant context" do
    expect(described_class.current_tenant).to be_nil

    described_class.with_tenant(123) do
      expect(described_class.current_tenant_id).to eq(123)
    end

    expect(described_class.current_tenant).to be_nil
  end

  it "restores context after exception" do
    expect do
      described_class.with_tenant(1) do
        raise "boom"
      end
    end.to raise_error("boom")

    expect(described_class.current_tenant).to be_nil
  end

  it "supports nested contexts" do
    described_class.with_tenant(1) do
      expect(described_class.current_tenant_id).to eq(1)
      described_class.with_tenant(2) do
        expect(described_class.current_tenant_id).to eq(2)
      end
      expect(described_class.current_tenant_id).to eq(1)
    end
  end
end
