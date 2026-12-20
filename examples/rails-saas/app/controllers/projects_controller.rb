# frozen_string_literal: true
class ProjectsController < ApplicationController
  def index
    projects = current_organization.projects.order(:id)
    render json: projects.select(:id, :organization_id, :name)
  end

  def show
    project = current_organization.projects.find(params[:id])
    render json: project.slice(:id, :organization_id, :name)
  end

  def create
    project = current_organization.projects.create!(name: params.require(:name))
    render json: project.slice(:id, :organization_id, :name), status: :created
  end
end
