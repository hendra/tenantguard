# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require_relative "../lib/tenantguard"

N = Integer(ENV.fetch("TENANTGUARD_BENCH_FILES", "100"))

Dir.mktmpdir("tenantguard-bench") do |dir|
  controller_dir = File.join(dir, "app", "controllers")
  FileUtils.mkdir_p(controller_dir)

  N.times do |i|
    File.write(File.join(controller_dir, "projects_controller_#{i}.rb"), <<~RUBY)
      class ProjectsController#{i}
        def show
          @project = Project.find(params[:id])
        end

        def index
          @projects = Project.where(status: "active")
        end

        def safe
          @project = Project.where(organization_id: current_tenant.id).find_by(id: params[:id])
        end
      end
    RUBY
  end

  config = TenantGuard::Configuration.new
  config.tenant_model = "Organization"
  config.tenant_column = :organization_id
  config.protected_models = ["Project"]
  config.excluded_paths = []

  analyzer = TenantGuard::Analyzers::StaticAnalyzer.new(config)

  start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  result = analyzer.scan_path(dir)
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start

  puts "files=#{result.scanned_files.size} findings=#{result.deduplicated_findings.size}"
  puts "elapsed_seconds=#{elapsed.round(4)}"
  puts "files_per_second=#{(N / elapsed).round(2)}"
  raise "benchmark produced no findings" unless result.deduplicated_findings.size.positive?
end
