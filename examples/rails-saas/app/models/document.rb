# frozen_string_literal: true
class Document < ApplicationRecord
  belongs_to :organization
  belongs_to :project, optional: true
end
