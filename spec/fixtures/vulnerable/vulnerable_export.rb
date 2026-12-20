# frozen_string_literal: true
# INTENTIONALLY VULNERABLE TEST FIXTURE - DO NOT USE IN PRODUCTION
class VulnerableExport
  def run
    Project.find_each do |project|
      puts project.name
    end
  end
end
