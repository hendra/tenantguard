# frozen_string_literal: true
class Organization < ApplicationRecord
  has_many :users
  has_many :projects
  has_many :documents
end
