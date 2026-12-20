# frozen_string_literal: true
# INTENTIONALLY VULNERABLE TEST FIXTURE - DO NOT USE IN PRODUCTION
class VulnerableProjectsController < ApplicationController
  def show
    @project = Project.find(params[:id])
    render json: @project
  end

  def index
    @projects = Project.all
    render json: @projects
  end

  def create
    @project = Project.create!(name: params[:name], organization_id: params[:organization_id])
    render json: @project
  end
end
