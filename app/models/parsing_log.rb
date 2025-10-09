# frozen_string_literal: true

class ParsingLog < ApplicationRecord
  # enum mapping locked
  # status: { success: 0, failure: 1 }
  enum :status, { success: 0, failure: 1 }

  belongs_to :email_upload

  validates :status, presence: true
  validates :extracted_data, presence: true

  scope :recent, -> { order(processed_at: :desc) }
end
