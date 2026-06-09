class CodeReview < ApplicationRecord
  STATUSES = %w[pending processing completed failed].freeze

  validates :repo_full_name, presence: true
  validates :pr_number, presence: true
  validates :commit_sha, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
end
