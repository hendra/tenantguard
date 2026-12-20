# frozen_string_literal: true

require "spec_helper"
require "stringio"
require "tmpdir"
require "json"

RSpec.describe TenantGuard::CLI do
  def run_cli(*args)
    out = StringIO.new
    err = StringIO.new
    code = described_class.new(args, stdout: out, stderr: err).run
    [code, out.string, err.string]
  end

  def write_config(dir)
    File.write(File.join(dir, ".tenantguard.rb"), <<~RUBY)
      TenantGuard.configure do |c|
        c.tenant_model = "Organization"
        c.tenant_column = :organization_id
        c.protected_models = ["Project", "Invoice"]
        c.fail_on = "high"
      end
    RUBY
  end

  def write_unsafe(dir, name = "bad.rb")
    File.write(File.join(dir, name), <<~RUBY)
      class ProjectsController
        def show
          @project = Project.find(params[:id])
        end
      end
    RUBY
  end

  it "returns exit code 0 when no findings" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      File.write(File.join(dir, "ok.rb"), "class Ok; def x; 1; end; end\n")
      Dir.chdir(dir) do
        code, _out, _err = run_cli("audit", "--path", "ok.rb", "--no-color")
        expect(code).to eq(0)
      end
    end
  end

  it "returns exit code 1 when findings meet fail-on threshold" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", "bad.rb", "--no-color")
        expect(code).to eq(1)
        expect(out).to include("TG001")
      end
    end
  end

  it "returns exit code 2 for unknown command / bad path" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      Dir.chdir(dir) do
        code, _out, err = run_cli("nope")
        expect(code).to eq(2)
        expect(err).to include("Unknown command")
      end
    end
  end

  it "returns exit code 2 when path is missing" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      Dir.chdir(dir) do
        code, _out, err = run_cli("audit", "--path", "missing.rb")
        expect(code).to eq(2)
        expect(err).to include("path not found")
      end
    end
  end

  it "supports JSON format output" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", "bad.rb", "--format", "json")
        expect(code).to eq(1)
        data = JSON.parse(out)
        expect(data["schema_version"]).to eq("1.0.0")
        expect(data["findings"].first["rule_id"]).to eq("TG001")
      end
    end
  end

  it "supports SARIF format output" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", "bad.rb", "--format", "sarif")
        expect(code).to eq(1)
        data = JSON.parse(out)
        expect(data["version"]).to eq("2.1.0")
        expect(data["runs"][0]["results"][0]["ruleId"]).to eq("TG001")
      end
    end
  end

  it "supports HTML format output" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", "bad.rb", "--format", "html")
        expect(code).to eq(1)
        expect(out).to include("<!doctype html>")
        expect(out).to include("TG001")
      end
    end
  end

  it "writes output to file with --output" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      out_path = File.join(dir, "report.json")
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", "bad.rb", "--format", "json", "--output", out_path)
        expect(code).to eq(1)
        expect(out).to include("Report written to #{out_path}")
        data = JSON.parse(File.read(out_path))
        expect(data["findings"].first["rule_id"]).to eq("TG001")
      end
    end
  end

  it "respects --fail-on critical (does not fail on high-only)" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir) # TG001 is high
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", "bad.rb", "--fail-on", "critical", "--no-color")
        expect(code).to eq(0)
        expect(out).to include("TG001")
      end
    end
  end

  it "respects --exclude" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      FileUtils.mkdir_p(File.join(dir, "vendor"))
      File.write(File.join(dir, "vendor", "bad.rb"), "class C; def x; Project.find(params[:id]); end; end\n")
      File.write(File.join(dir, "ok.rb"), "class Ok; end\n")
      Dir.chdir(dir) do
        code, out, _err = run_cli("audit", "--path", ".", "--exclude", "vendor", "--no-color")
        expect(code).to eq(0)
        expect(out).not_to include("TG001")
      end
    end
  end

  it "supports baseline creation and filtering" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      baseline = File.join(dir, "baseline.json")
      Dir.chdir(dir) do
        code, out, _err = run_cli("baseline", "--path", "bad.rb", "--output", baseline)
        expect(code).to eq(0)
        expect(out).to include("Baseline written to")
        expect(File.exist?(baseline)).to be(true)

        code2, out2, _err2 = run_cli("audit", "--path", "bad.rb", "--baseline", baseline, "--no-color")
        expect(code2).to eq(0)
        expect(out2).to include("No findings detected")
      end
    end
  end

  it "report command renders from JSON input" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      json_path = File.join(dir, "in.json")
      Dir.chdir(dir) do
        run_cli("audit", "--path", "bad.rb", "--format", "json", "--output", json_path)
        code, out, _err = run_cli("report", json_path, "--format", "text", "--no-color")
        expect(code).to eq(1)
        expect(out).to include("TG001")
      end
    end
  end

  it "scan alias works like audit" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      Dir.chdir(dir) do
        code, out, _err = run_cli("scan", "--path", "bad.rb", "--no-color")
        expect(code).to eq(1)
        expect(out).to include("TG001")
      end
    end
  end

  it "returns exit code 2 for unknown fail-on value" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir)
      Dir.chdir(dir) do
        code, _out, err = run_cli("audit", "--path", "bad.rb", "--fail-on", "banana")
        expect(code).to eq(2)
        expect(err).to include("Error:")
      end
    end
  end

  it "baseline ignores known findings but new findings still fail" do
    Dir.mktmpdir do |dir|
      write_config(dir)
      write_unsafe(dir, "old.rb")
      baseline = File.join(dir, "baseline.json")
      Dir.chdir(dir) do
        code, _out, _err = run_cli("baseline", "--path", "old.rb", "--output", baseline)
        expect(code).to eq(0)

        # Add a new unsafe file not in baseline
        write_unsafe(dir, "new.rb")
        code2, out2, _err2 = run_cli("audit", "--path", ".", "--baseline", baseline, "--no-color")
        expect(code2).to eq(1)
        expect(out2).to include("new.rb")
      end
    end
  end
end
