# frozen_string_literal: true

require "rails_helper"

RSpec.describe "ParsingLogs JSON", type: :request do
  it "returns JSON details for a parsing log" do
    upload = create(:email_upload)
    log = create(:parsing_log, email_upload: upload, status: :success, processed_by: "Parsers::FornecedorA", filename: "sample.eml")

    get parsing_log_path(log, format: :json)

    expect(response).to have_http_status(:ok)
    json = JSON.parse(response.body)
    expect(json).to include(
      "id" => log.id,
      "status" => "success",
      "processed_by" => "Parsers::FornecedorA",
      "filename" => "sample.eml",
      "email_upload_id" => upload.id
    )
    expect(json["extracted_data"]).to be_a(Hash)
  end
end
