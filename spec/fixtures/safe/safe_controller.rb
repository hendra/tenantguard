# frozen_string_literal: true

# SAFE TEST FIXTURE - demonstrates tenant-scoped controller patterns.
class SafeProjectsController < ApplicationController
  def show
    @project = current_tenant.projects.find(params[:id])
  end

  def index
    @projects = Project.where(organization_id: current_tenant.id).order(:name)
  end

  def find_by_scoped
    @project = Project.find_by(id: params[:id], organization_id: current_tenant.id)
  end
end
