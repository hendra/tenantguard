# frozen_string_literal: true
class ApplicationController < ActionController::Base
  skip_forgery_protection

  before_action :require_tenant_context
  around_action :set_tenant_context

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "not_found" }, status: :not_found
  end

  private

  def current_organization
    return @current_organization if defined?(@current_organization)

    # Trusted context: in real app this comes from authenticated session/token.
    # For demo tests we allow a trusted header set by test harness.
    org_id = request.headers["X-Demo-Tenant-Id"]
    @current_organization = org_id.present? ? Organization.find_by(id: org_id) : nil
  end

  def require_tenant_context
    return if current_organization

    render json: { error: "unauthorized" }, status: :unauthorized
  end

  def set_tenant_context(&block)
    TenantGuard.with_tenant(current_organization, &block)
  end
end
