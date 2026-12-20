# frozen_string_literal: true
# INTENTIONALLY VULNERABLE TEST FIXTURE - DO NOT USE IN PRODUCTION
class VulnerableBulkMaintenance
  def archive_all
    Project.update_all(status: "archived")
  end

  def cleanup
    Project.where(status: "old").delete_all
  end

  def destroy_everything
    Project.destroy_all
  end
end
