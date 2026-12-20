# frozen_string_literal: true

require "spec_helper"

RSpec.describe TenantGuard::Runner do
  it "writes and applies a baseline" do
    Dir.mktmpdir do |dir|
      bad = File.join(dir, "bad.rb")
      File.write(bad, "class C; def x; Project.find(params[:id]); end; end\n")

      config = TenantGuard::Configuration.new
      config.tenant_model = "Organization"
      config.tenant_column = :organization_id
      config.protected_models = ["Project"]

      runner = described_class.new(config: config)
      result = runner.scan(path: bad)
      expect(result.findings).not_to be_empty

      baseline = File.join(dir, "baseline.json")
      runner.write_baseline(result, baseline)
      expect(JSON.parse(File.read(baseline))["fingerprints"]).not_to be_empty

      filtered = runner.scan(path: bad, baseline: baseline)
      expect(filtered.deduplicated_findings).to be_empty
    end
  end
end
