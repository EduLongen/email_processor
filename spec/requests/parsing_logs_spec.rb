# frozen_string_literal: true

require "rails_helper"

RSpec.describe "ParsingLogs", type: :request do
  describe "GET /parsing_logs" do
    it "renders index with filters applied" do
      upload = create(:email_upload, status: :success)
      create(:parsing_log, email_upload: upload, status: :success, processed_by: "Parsers::FornecedorA")
      create(:parsing_log, email_upload: upload, status: :failure, processed_by: "Parsers::ParceiroB")

      get parsing_logs_path, params: { status: "success", parser: "Parsers::FornecedorA" }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Logs")
      expect(response.body).to include("FornecedorA")
    end

    it "filters by processed date range" do
      older_log = create(:parsing_log, processed_at: Time.zone.parse("2025-10-07 12:00:00"), filename: "older.eml")
      recent_log = create(:parsing_log, processed_at: Time.zone.parse("2025-10-09 12:00:00"), filename: "recent.eml")

      get parsing_logs_path, params: { from: "2025-10-08", to: "2025-10-10" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(recent_log.filename)
      expect(response.body).not_to include(older_log.filename)
    end

    it "ignores invalid filter values" do
      upload = create(:email_upload)
      log_one = create(:parsing_log, email_upload: upload, status: :success, filename: "one.eml")
      log_two = create(:parsing_log, email_upload: upload, status: :failure, filename: "two.eml")

      get parsing_logs_path, params: { status: "not-a-status", from: "2025-13-99" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(log_one.filename, log_two.filename)
    end
  end

  describe "POST /parsing_logs/:id/rerun" do
    it "enqueues reprocess for the associated email upload" do
      upload = create(:email_upload, status: :failed)
      log = create(:parsing_log, email_upload: upload, status: :failure)

      expect {
        post parsing_log_rerun_path(log)
      }.to change { enqueued_jobs.size }.by(1)

      expect(response).to redirect_to(parsing_log_path(log))
      follow_redirect!
      expect(response.body).to include("Re-enqueued associated email upload.")
    end
  end
end
