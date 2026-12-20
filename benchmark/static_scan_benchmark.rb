# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require "json"
require "objspace"

$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
require "tenantguard"

def rss_kb
  if RUBY_PLATFORM.include?("linux") && File.exist?("/proc/self/status")
    line = File.read("/proc/self/status").lines.find { |l| l.start_with?("VmRSS:") }
    return line[/\d+/].to_i if line
  end
  `ps -o rss= -p #{Process.pid}`.to_i
end

def make_files(dir, count)
  count.times do |i|
    File.write(File.join(dir, "controller_#{i}.rb"), <<~RUBY)
      class ProjectsController#{i}
        def show
          Project.find(params[:id])
        end

        def index
          @projects = Project.where(name: params[:name])
        end
      end
    RUBY
  end
end

def run_scan(path, config)
  TenantGuard::Analyzers::StaticAnalyzer.new(config).scan_path(path)
end

config = TenantGuard::Configuration.new.tap do |c|
  c.tenant_model = "Organization"
  c.tenant_column = :organization_id
  c.protected_models = ["Project"]
  c.excluded_paths = []
end

results = {}
sizes = { "small" => 20, "medium" => 100, "large" => 500 }

sizes.each do |label, count|
  Dir.mktmpdir("tenantguard-bench-#{label}-") do |dir|
    make_files(dir, count)
    GC.start
    before_rss = rss_kb
    scan_result = nil
    t0=Process.clock_gettime(Process::CLOCK_MONOTONIC); scan_result = run_scan(dir, config); elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC)-t0
    after_rss = rss_kb
    results[label] = {
      "files" => count,
      "findings" => scan_result.findings.size,
      "elapsed_seconds" => elapsed.round(4),
      "files_per_second" => (count / elapsed).round(2),
      "rss_before_kb" => before_rss,
      "rss_after_kb" => after_rss,
      "rss_delta_kb" => (after_rss - before_rss)
    }
  end
end

# report generation benchmark (medium)
Dir.mktmpdir("tenantguard-bench-report-") do |dir|
  make_files(dir, 100)
  scan_result = run_scan(dir, config)
  report_elapsed = {}
  %w[text json html sarif].each do |fmt|
    t0=Process.clock_gettime(Process::CLOCK_MONOTONIC)
    case fmt
    when "text" then TenantGuard::Reporters::TerminalReporter.new(scan_result, config).render(color: false)
    when "json" then TenantGuard::Reporters::JsonReporter.new(scan_result, config).render
    when "html" then TenantGuard::Reporters::HtmlReporter.new(scan_result, config).render
    when "sarif" then TenantGuard::Reporters::SarifReporter.new(scan_result, config).render
    end
    report_elapsed[fmt] = (Process.clock_gettime(Process::CLOCK_MONOTONIC)-t0).round(4)
  end
  results["report_generation_100_files"] = report_elapsed
end

# runtime instrumentation overhead (synthetic)
TenantGuard.reset_configuration!
TenantGuard.configure do |c|
  c.tenant_model = "Organization"
  c.tenant_column = :organization_id
  c.protected_models = ["RuntimeProject"]
  c.runtime_mode = :report
end
tracker = TenantGuard::Instrumentation::QueryTracker.new(TenantGuard.configuration)
sql = "SELECT \"runtime_projects\".* FROM \"runtime_projects\" WHERE \"runtime_projects\".\"organization_id\" = 1"
event = Struct.new(:payload)
payload = { name: "RuntimeProject Load", sql: sql, type_casted_binds: [1] }
iterations = 5000
TenantGuard.with_tenant({ id: 1, model: "Organization" }) do
  t0=Process.clock_gettime(Process::CLOCK_MONOTONIC)
  iterations.times { tracker.handle_event(event.new(payload)) }
  overhead = Process.clock_gettime(Process::CLOCK_MONOTONIC)-t0
  results["runtime_overhead"] = {
    "iterations" => iterations,
    "elapsed_seconds" => overhead.round(4),
    "checks_per_second" => (iterations / overhead).round(2)
  }
end

# concurrent analysis (threads)
Dir.mktmpdir("tenantguard-bench-concurrent-") do |dir|
  make_files(dir, 100)
  GC.start
  before = rss_kb
  t0=Process.clock_gettime(Process::CLOCK_MONOTONIC)
  threads = 4.times.map do
    Thread.new { run_scan(dir, config) }
  end
  threads.each(&:join)
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC)-t0
  after = rss_kb
  results["concurrent_scan"] = {
    "threads" => 4,
    "files_per_thread" => 100,
    "elapsed_seconds" => elapsed.round(4),
    "rss_before_kb" => before,
    "rss_after_kb" => after
  }
end

results["environment"] = {
  "ruby" => RUBY_DESCRIPTION,
  "platform" => RUBY_PLATFORM,
  "pid" => Process.pid
}

puts JSON.pretty_generate(results)
