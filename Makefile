SHELL := /bin/bash
BUNDLE := bundle
export BUNDLE_PATH ?= vendor/bundle

.PHONY: setup lint test test-unit test-integration test-isolation test-e2e security benchmark build gem-build docs-build verify clean

setup:
	$(BUNDLE) install

lint:
	bash scripts/verify.sh lint

test: test-unit

test-unit:
	bash scripts/verify.sh unit

test-integration:
	bash scripts/verify.sh integration

test-isolation:
	bash scripts/verify.sh isolation

test-e2e:
	bash scripts/verify.sh e2e

security:
	bash scripts/verify.sh security

benchmark:
	bash scripts/verify.sh benchmarks

build: gem-build

gem-build:
	bash scripts/verify.sh gem-build

docs-build:
	bash scripts/verify.sh docs

verify:
	bash scripts/verify.sh all

clean:
	rm -f *.gem
	rm -rf pkg tmp
