# frozen_string_literal: true

require "rails_helper"

RSpec.describe CleanupParsingLogsJob, type: :job do
  it "deletes parsing logs older than retention" do
    old_upload = create(:email_upload)
    recent_upload = create(:email_upload)

    old_log = create(:parsing_log, email_upload: old_upload, processed_at: 45.days.ago)
    recent_log = create(:parsing_log, email_upload: recent_upload, processed_at: 5.days.ago)

    allow(ENV).to receive(:fetch).with("LOG_RETENTION_DAYS", "30").and_return("30")

    expect {
      described_class.perform_now
    }.to change { ParsingLog.count }.by(-1)

    expect(ParsingLog.exists?(old_log.id)).to be(false)
    expect(ParsingLog.exists?(recent_log.id)).to be(true)
  end
end
