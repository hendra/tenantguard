# frozen_string_literal: true
class ProjectTouchJob < ApplicationJob
  def perform(organization_id, project_id)
    # Safe pattern: scope by tenant before lookup.
    project = Project.where(organization_id: organization_id).find_by(id: project_id)
    project&.touch
  end
end
