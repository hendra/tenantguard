# frozen_string_literal: true

TenantGuard.configure do |config|
  config.tenant_model = "Organization"
  config.tenant_column = :organization_id
  config.protected_models = %w[Project Document]
  config.global_models = %w[Organization User]
  config.runtime_mode = :disabled
  config.fail_on = "high"
end
