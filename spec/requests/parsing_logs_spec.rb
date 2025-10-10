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
