# frozen_string_literal: true

# SAFE TEST FIXTURE - nested association/join with explicit tenant scope.
class SafeNestedController < ApplicationController
  def index
    @projects = Project.where(organization_id: current_tenant.id).joins(:tasks)
  end

  def preload
    @projects = Project.where(organization_id: current_tenant.id).includes(:owner)
  end
end
