# frozen_string_literal: true
# INTENTIONALLY VULNERABLE TEST FIXTURE - DO NOT USE IN PRODUCTION
class VulnerableNestedController < ApplicationController
  def index
    @projects = Project.joins(:tasks).where(tasks: { status: "open" })
  end

  def preload
    @projects = Project.includes(:owner).all
  end
end
