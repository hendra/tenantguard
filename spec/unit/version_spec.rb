# frozen_string_literal: true

require "spec_helper"

RSpec.describe TenantGuard do
  it "has a version" do
    expect(TenantGuard::VERSION).to eq("0.1.0.rc1")
  end
end
