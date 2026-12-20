# frozen_string_literal: true

# SAFE TEST FIXTURE - tenant is passed explicitly and used to scope lookup.
class SafeSyncJob < ApplicationJob
  def perform(organization_id, project_id)
    project = Project.where(organization_id: organization_id).find_by(id: project_id)
    project&.touch
  end
end
