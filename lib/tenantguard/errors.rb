# frozen_string_literal: true

module TenantGuard
  class Error < StandardError; end
  class ConfigurationError < Error; end
  class ContextError < Error; end
  class TenantMismatchError < Error; end
  class MissingTenantContextError < Error; end
  class DatabaseError < Error; end
end
