# frozen_string_literal: true
class HealthController < ActionController::Base
  def show
    render json: { ok: true }
  end
end
