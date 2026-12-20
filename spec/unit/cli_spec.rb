# frozen_string_literal: true

require "spec_helper"
require "stringio"

RSpec.describe TenantGuard::CLI do
  def run_cli(*args)
    out = StringIO.new
    err = StringIO.new
    code = described_class.new(args, stdout: out, stderr: err).run
    [code, out.string, err.string]
  end

  it "prints version" do
    code, out, _err = run_cli("version")
    expect(code).to eq(0)
    expect(out).to include(TenantGuard::VERSION)
  end

  it "lists rules" do
    code, out, _err = run_cli("rules")
    expect(code).to eq(0)
    expect(out).to include("TG001")
  end

  it "audits a file and returns findings exit code" do
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "bad.rb"), "class C; def x; Project.find(params[:id]); end; end\n")
      File.write(File.join(dir, ".tenantguard.rb"), <<~RUBY)
        TenantGuard.configure do |c|
          c.tenant_model = "Organization"
          c.tenant_column = :organization_id
          c.protected_models = ["Project"]
          c.fail_on = "high"
        end
      RUBY
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", "bad.rb", "--no-color")
        expect(code).to eq(1)
        expect(out).to include("TG001")
      end
    end
  end
end
