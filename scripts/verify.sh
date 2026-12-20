#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

export BUNDLE_PATH="${BUNDLE_PATH:-vendor/bundle}"

log() { printf "\n==> %s\n" "$*"; }

cleanup_pg() {
  if [[ -n "${TG_PG_CONTAINER:-}" ]]; then
    docker rm -f "$TG_PG_CONTAINER" >/dev/null 2>&1 || true
  fi
}

start_pg() {
  log "Starting disposable PostgreSQL container"
  TG_PG_CONTAINER="tenantguard-verify-pg-$$"
  export TG_PG_CONTAINER
  docker rm -f "$TG_PG_CONTAINER" >/dev/null 2>&1 || true
  docker run -d --name "$TG_PG_CONTAINER" \
    -e POSTGRES_PASSWORD=postgres \
    -e POSTGRES_USER=postgres \
    -e POSTGRES_DB=tenantguard_test \
    -p 127.0.0.1::5432 \
    postgres:16-alpine >/dev/null

  local port
  port="$(docker port "$TG_PG_CONTAINER" 5432/tcp | awk -F: '{print $NF}' | tail -n1)"
  export TENANTGUARD_PGHOST=127.0.0.1
  export TENANTGUARD_PGPORT="$port"
  export TENANTGUARD_PGUSER=postgres
  export TENANTGUARD_PGPASSWORD=postgres
  export TENANTGUARD_PGDATABASE=tenantguard_test
  export TENANTGUARD_REQUIRE_PG=1

  log "Waiting for PostgreSQL on port $TENANTGUARD_PGPORT"
  for i in $(seq 1 60); do
    if docker exec "$TG_PG_CONTAINER" pg_isready -U postgres -d tenantguard_test >/dev/null 2>&1; then
      echo "PostgreSQL ready"
      return 0
    fi
    sleep 1
  done
  echo "PostgreSQL did not become ready" >&2
  docker logs "$TG_PG_CONTAINER" | tail -50 >&2 || true
  return 1
}

run_lint() {
  log "Lint (Ruby syntax)"
  bundle exec ruby -Ilib -S rspec --version >/dev/null
  ruby -c lib/tenantguard.rb >/dev/null
  find lib exe spec test examples/rails-saas/app examples/rails-saas/config examples/rails-saas/spec -name '*.rb' -type f -print0 | xargs -0 -n1 ruby -c >/dev/null
  echo "Lint OK"
}

run_unit() {
  log "Unit tests"
  bundle exec rspec spec/unit --format documentation
}

run_integration() {
  log "Integration tests (includes real PostgreSQL)"
  start_pg
  trap cleanup_pg EXIT
  bundle exec rspec spec/integration --format documentation
  cleanup_pg
  trap - EXIT
  unset TG_PG_CONTAINER
}

run_isolation() {
  log "Isolation tests (context/thread/fiber + runtime notification isolation)"
  bundle exec rspec spec/unit/context_spec.rb spec/unit/context_isolation_spec.rb spec/unit/middleware_spec.rb spec/integration/runtime_notifications_spec.rb --format documentation
}

run_demo_e2e() {
  log "Demo e2e (Rails SaaS example)"
  pushd examples/rails-saas >/dev/null
  BUNDLE_PATH="${BUNDLE_PATH:-vendor/bundle}" bundle install
  BUNDLE_PATH="${BUNDLE_PATH:-vendor/bundle}" bundle exec rspec --format documentation
  popd >/dev/null
}

run_security() {
  log "Security scans"
  local failed=0

  # bundler-audit
  if command -v bundle-audit >/dev/null 2>&1; then
    if [[ ! -f Gemfile.lock ]]; then
      echo "Gemfile.lock not found; generating temporary lockfile for audit"
      bundle lock --add-platform x86_64-linux >/dev/null 2>&1 || bundle lock >/dev/null 2>&1 || true
    fi
    if [[ -f Gemfile.lock ]]; then
      bundle-audit check --update
    else
      echo "ERROR: Gemfile.lock missing and could not be generated for bundle-audit" >&2
      failed=1
    fi
  else
    echo "ERROR: bundle-audit not installed. Install with: gem install bundler-audit" >&2
    failed=1
  fi

  # brakeman on demo Rails app
  if command -v brakeman >/dev/null 2>&1; then
    log "Brakeman (demo Rails app)"
    brakeman -q -p examples/rails-saas --no-pager --force || failed=1
  else
    echo "ERROR: brakeman not installed. Install with: gem install brakeman" >&2
    failed=1
  fi

  # gitleaks (git history + working tree secrets)
  log "Gitleaks (repository + git history)"
  if command -v gitleaks >/dev/null 2>&1; then
    gitleaks git "$ROOT" --redact --exit-code 1 || failed=1
  elif command -v docker >/dev/null 2>&1; then
    docker run --rm -v "$ROOT:/repo" ghcr.io/gitleaks/gitleaks:v8.24.2 git /repo --redact --exit-code 1 || failed=1
  else
    echo "ERROR: gitleaks not installed and docker unavailable" >&2
    failed=1
  fi

  # Trivy filesystem scans (vuln,secret,misconfig)
  log "Trivy filesystem scan (vuln,secret,misconfig)"
  if command -v trivy >/dev/null 2>&1; then
    trivy fs "$ROOT" --scanners vuln,secret,misconfig --skip-dirs vendor,node_modules,apps/docs/node_modules,examples/rails-saas/vendor,apps/docs/dist,.git --severity HIGH,CRITICAL --exit-code 1 --no-progress || failed=1
  elif command -v docker >/dev/null 2>&1; then
    docker run --rm -v "$ROOT:/repo" aquasec/trivy:0.61.1 fs /repo --scanners vuln,secret,misconfig --skip-dirs vendor,node_modules,apps/docs/node_modules,examples/rails-saas/vendor,apps/docs/dist,.git --severity HIGH,CRITICAL --exit-code 1 --no-progress || failed=1
  else
    echo "ERROR: trivy not installed and docker unavailable" >&2
    failed=1
  fi

  # Basic static secret pattern check (built-in, no external dependency)
  log "Built-in secret pattern check"
  if git ls-files -z | xargs -0 grep -nE '(AKIA[0-9A-Z]{16}|-----BEGIN (RSA|OPENSSH|EC) PRIVATE KEY-----|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|xox[baprs]-[A-Za-z0-9-]+)' -- 2>/dev/null; then
    echo "Potential secret pattern found" >&2
    failed=1
  fi
  echo "No obvious secret patterns found in tracked files."

  if [[ $failed -ne 0 ]]; then
    echo "Security scans failed" >&2
    return 1
  fi
}

run_benchmarks() {
  log "Benchmarks"
  bundle exec ruby benchmark/static_scan_benchmark.rb
}

run_gem_build() {
  log "Gem build"
  rm -f tenantguard-*.gem
  gem build tenantguard.gemspec
  ls -la tenantguard-*.gem
}

run_isolated_install() {
  log "Isolated gem install smoke test in clean Rails app"
  local gemfile
  gemfile="$(ls -1 tenantguard-*.gem | tail -n1)"
  local tmpdir
  tmpdir="$(mktemp -d /tmp/tenantguard-install.XXXXXX)"
  cp "$gemfile" "$tmpdir/"
  pushd "$tmpdir" >/dev/null
  # Install from local gem artifact while allowing runtime deps (e.g. prism on Ruby 3.2) to resolve.
  gem install "./$gemfile" --install-dir ./gems --bindir ./bin
  GEM_PATH="./gems:${GEM_PATH:-}" ./bin/tenantguard version
  GEM_PATH="./gems:${GEM_PATH:-}" ./bin/tenantguard rules | grep -q TG001

  # clean Rails app smoke
  mkdir -p app/controllers
  cat > app/controllers/projects_controller.rb <<'RUBY'
class ProjectsController
  def show
    @project = Project.find(params[:id])
  end
end
RUBY
  cat > .tenantguard.rb <<'RUBY'
TenantGuard.configure do |c|
  c.tenant_model = "Organization"
  c.tenant_column = :organization_id
  c.protected_models = ["Project"]
end
RUBY
  set +e
  GEM_PATH="./gems:${GEM_PATH:-}" ./bin/tenantguard audit --path app/controllers --format json --output report.json --no-color
  local rc=$?
  set -e
  if [[ $rc -ne 1 ]]; then
    echo "Expected tenantguard audit to exit 1 on findings, got $rc" >&2
    exit 1
  fi
  grep -q '"TG001"' report.json
  echo "Isolated gem smoke OK"
  popd >/dev/null
  rm -rf "$tmpdir"

  # Clean Rails app smoke (real)
  if command -v rails >/dev/null 2>&1; then
    log "Clean Rails app smoke (rails new + tenantguard)"
    local rails_dir
    rails_dir="$(mktemp -d /tmp/tenantguard-rails.XXXXXX)"
    pushd "$rails_dir" >/dev/null
    env -u BUNDLE_GEMFILE -u BUNDLE_BIN_PATH -u RUBYOPT BUNDLE_PATH=vendor/bundle rails new smoke --minimal --skip-git --skip-bundle --skip-test --skip-system-test --skip-docker --skip-keeps --api --force >/tmp/tenantguard-rails-new.log 2>&1
    cd smoke
    printf '\ngem "tenantguard", path: "%s"\n' "$ROOT" >> Gemfile
    env -u BUNDLE_GEMFILE -u BUNDLE_BIN_PATH -u RUBYOPT BUNDLE_PATH=vendor/bundle bundle install >/tmp/tenantguard-rails-bundle.log 2>&1
    env -u BUNDLE_GEMFILE -u BUNDLE_BIN_PATH -u RUBYOPT BUNDLE_PATH=vendor/bundle bundle exec tenantguard version
    env -u BUNDLE_GEMFILE -u BUNDLE_BIN_PATH -u RUBYOPT BUNDLE_PATH=vendor/bundle bundle exec tenantguard rules | grep -q TG001
    popd >/dev/null
    rm -rf "$rails_dir"
    echo "Clean Rails app smoke OK"
  else
    echo "ERROR: rails command not available; cannot run clean Rails app smoke" >&2
    exit 1
  fi
}

run_docs_build() {
  log "Docs build (Astro Starlight)"
  pushd apps/docs >/dev/null
  if [[ ! -d node_modules ]]; then
    npm install --no-audit --no-fund
  fi
  npm run build
  popd >/dev/null
}

cmd="${1:-all}"
case "$cmd" in
  lint) run_lint ;;
  unit) run_unit ;;
  integration) run_integration ;;
  isolation) run_isolation ;;
  e2e) run_demo_e2e ;;
  security) run_security ;;
  benchmarks) run_benchmarks ;;
  gem-build) run_gem_build ;;
  install-smoke) run_isolated_install ;;
  docs) run_docs_build ;;
  all)
    run_lint
    run_unit
    run_integration
    run_isolation
    run_demo_e2e
    run_security
    run_benchmarks
    run_gem_build
    run_isolated_install
    run_docs_build
    log "VERIFY PASSED"
    ;;
  *)
    echo "Unknown verify command: $cmd" >&2
    exit 2
    ;;
esac
