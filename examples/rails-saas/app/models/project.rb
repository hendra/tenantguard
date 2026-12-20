# frozen_string_literal: true
class Project < ApplicationRecord
  belongs_to :organization
  has_many :documents

  scope :for_tenant, ->(tenant_id) { where(organization_id: tenant_id) }
end
