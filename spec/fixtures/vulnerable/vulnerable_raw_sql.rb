# frozen_string_literal: true
# INTENTIONALLY VULNERABLE TEST FIXTURE - DO NOT USE IN PRODUCTION
class VulnerableReport
  def run
    Project.find_by_sql("SELECT * FROM projects WHERE status = 'active'")
  end

  def count
    ActiveRecord::Base.connection.execute("SELECT COUNT(*) FROM projects")
  end
end
