# frozen_string_literal: true

# SAFE TEST FIXTURE - bulk operations scoped to tenant.
class SafeMaintenance
  def run(tenant)
    Project.where(organization_id: tenant.id).update_all(status: "archived")
    Project.where(organization_id: tenant.id).delete_all
  end
end
