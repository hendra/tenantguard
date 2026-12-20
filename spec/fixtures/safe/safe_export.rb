# frozen_string_literal: true

# SAFE TEST FIXTURE - export is scoped to the current tenant.
class SafeProjectsExport
  def initialize(tenant)
    @tenant = tenant
  end

  def run
    Project.where(organization_id: @tenant.id).find_each do |project|
      yield project
    end
  end
end
