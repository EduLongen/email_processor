# frozen_string_literal: true

class CleanupParsingLogsJob < ApplicationJob
  queue_as :default

  def perform
    retention_days = ENV.fetch("LOG_RETENTION_DAYS", "30").to_i
    retention_days = 1 if retention_days <= 0
    cutoff = Time.current - retention_days.days

    scope = ParsingLog.where("processed_at < ?", cutoff)
    deleted = 0
    scope.in_batches(of: 1000) do |batch|
      deleted += batch.delete_all
    end

    Rails.logger.info("CleanupParsingLogsJob: deleted=#{deleted} older_than=#{cutoff}")
  end
end
