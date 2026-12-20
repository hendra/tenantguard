# frozen_string_literal: true

require "spec_helper"

RSpec.describe TenantGuard::Context do
  it "isolates tenant context across threads" do
    described_class.clear!
    described_class.set!(100)

    other = Thread.new do
      # Should not see main thread's tenant
      seen = described_class.current_tenant_id
      described_class.with_tenant(200) do
        [seen, described_class.current_tenant_id]
      end
    end

    seen_in_other, inside_other = other.value
    expect(seen_in_other).to be_nil
    expect(inside_other).to eq(200)
    expect(described_class.current_tenant_id).to eq(100)
  ensure
    described_class.clear!
  end

  it "cleans up after exception in with_tenant" do
    described_class.clear!
    expect {
      described_class.with_tenant(1) do
        described_class.with_tenant(2) do
          raise "boom"
        end
      end
    }.to raise_error("boom")
    expect(described_class.current_tenant).to be_nil
  end

  it "does not leak context across fibers when fibers get independent context" do
    described_class.clear!

    fiber1 = Fiber.new do
      described_class.with_tenant(:tenant_a) do
        Fiber.yield :before
        described_class.current_tenant_id
      end
    end

    fiber2 = Fiber.new do
      described_class.with_tenant(:tenant_b) do
        Fiber.yield :before
        described_class.current_tenant_id
      end
    end

    expect(fiber1.resume).to eq(:before)
    expect(fiber2.resume).to eq(:before)
    # Each fiber resumes and should still see its own tenant
    expect(fiber1.resume).to eq(:tenant_a)
    expect(fiber2.resume).to eq(:tenant_b)
    expect(described_class.current_tenant).to be_nil
  ensure
    described_class.clear!
  end

  it "clear! only clears current fiber context" do
    described_class.clear!
    described_class.set!(999)
    described_class.clear!
    expect(described_class.current_tenant).to be_nil
  end
end
