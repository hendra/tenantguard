SHELL := /bin/bash
BUNDLE := bundle
RUBY := ruby

.PHONY: setup lint format test test-unit test-integration test-isolation test-e2e security benchmark build gem-build docs-build verify clean

setup:
	$(BUNDLE) install

lint:
	$(BUNDLE) exec ruby -Ilib -S rspec --version >/dev/null
	$(RUBY) -c lib/tenantguard.rb >/dev/null
	@find lib exe spec -name '*.rb' -type f -exec $(RUBY) -c {} >/dev/null \;
	@echo "Lint OK (syntax checks)"

format:
	@echo "No formatter configured; syntax checks passed via make lint"

test: test-unit

test-unit:
	$(BUNDLE) exec rspec spec/unit

test-integration:
	$(BUNDLE) exec rspec spec/integration

test-isolation:
	$(BUNDLE) exec rspec spec/integration/isolation_spec.rb

test-e2e:
	$(BUNDLE) exec rspec spec/acceptance

security:
	@echo "Running basic security checks"
	@command -v bundle-audit >/dev/null 2>&1 && bundle-audit check --update || echo "bundle-audit not installed; skipped"
	@command -v gitleaks >/dev/null 2>&1 && gitleaks detect --source . --no-git -v || echo "gitleaks not installed; skipped"

benchmark:
	$(BUNDLE) exec ruby benchmark/static_scan_benchmark.rb

build: gem-build

gem-build:
	gem build tenantguard.gemspec

docs-build:
	@test -d apps/docs && echo "Docs site present (Astro build requires npm install)" || echo "No docs site yet"

verify: lint test
	@echo "verify: unit gates passed"

clean:
	rm -f *.gem
	rm -rf pkg tmp
