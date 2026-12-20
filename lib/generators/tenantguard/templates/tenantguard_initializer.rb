# frozen_string_literal: true

TenantGuard.configure do |config|
  # Primary tenant model for this application.
  config.tenant_model = "Organization"

  # Foreign key used by tenant-owned records.
  config.tenant_column = :organization_id

  # Models that must always be tenant-scoped.
  config.protected_models = %w[
    # Project
    # Invoice
  ]

  # Models intentionally shared across tenants.
  config.global_models = %w[
    # Country
    # Currency
  ]

  # Runtime mode: :disabled (default), :report, :strict
  # Keep disabled in production unless explicitly enabled.
  config.runtime_mode = :disabled

  # CI failure threshold.
  config.fail_on = "high"
end
