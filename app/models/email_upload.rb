# frozen_string_literal: true

class EmailUpload < ApplicationRecord
  # enum mapping locked
  # status: { queued: 0, processing: 1, success: 2, failed: 3 }
  enum :status, { queued: 0, processing: 1, success: 2, failed: 3 }

  has_one_attached :raw_file
  has_many :parsing_logs, dependent: :destroy

  validates :status, presence: true

  def filename
    original_filename.presence || raw_file&.filename&.to_s
  end
end
