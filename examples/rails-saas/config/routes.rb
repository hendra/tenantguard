# frozen_string_literal: true
Rails.application.routes.draw do
  resources :projects, only: [:index, :show, :create]
  get "/health", to: "health#show"
end
