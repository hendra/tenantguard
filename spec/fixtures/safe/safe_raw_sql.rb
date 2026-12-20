# frozen_string_literal: true

# SAFE TEST FIXTURE - raw SQL includes tenant column predicate.
class SafeReport
  def run(tenant_id)
    Project.find_by_sql(["SELECT * FROM projects WHERE organization_id = ?", tenant_id])
  end
end
