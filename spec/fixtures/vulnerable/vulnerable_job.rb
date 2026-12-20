# frozen_string_literal: true
# INTENTIONALLY VULNERABLE TEST FIXTURE - DO NOT USE IN PRODUCTION
class VulnerableSyncJob < ApplicationJob
  def perform(project_id)
    project = Project.find(project_id)
    project.touch
  end
end
