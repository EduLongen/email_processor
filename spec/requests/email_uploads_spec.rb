# frozen_string_literal: true

require "rails_helper"

RSpec.describe "EmailUploads", type: :request do
  describe "GET /email_uploads" do
    it "renders the index" do
      create_list(:email_upload, 2)
      get email_uploads_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Email Uploads")
    end
  end

  describe "POST /email_uploads" do
    let(:eml_path) { Rails.root.join("spec/fixtures/emails/fornecedor_a/sample.eml") }

    it "queues a job per uploaded .eml file" do
      file1 = fixture_file_upload(eml_path, "message/rfc822")
      file2 = fixture_file_upload(eml_path, "message/rfc822")

      expect {
        post email_uploads_path, params: { files: [ file1, file2 ] }
      }.to change(EmailUpload, :count).by(2)

      expect(enqueued_jobs.size).to eq(2)
      expect(response).to redirect_to(email_uploads_path)
      follow_redirect!
      expect(response.body).to include("Queued 2 email(s) for processing.")
    end

    it "rejects non .eml uploads" do
      bad_path = Rails.root.join("spec/fixtures/files/bad.txt")
      file = fixture_file_upload(bad_path, "text/plain")

      expect {
        post email_uploads_path, params: { files: [ file ] }
      }.not_to change(EmailUpload, :count)

      expect(response).to redirect_to(new_email_upload_path)
      follow_redirect!
      expect(response.body).to include("No valid .eml files uploaded.")
    end

    it "requires at least one file" do
      post email_uploads_path, params: { files: [] }
      expect(response).to redirect_to(new_email_upload_path)
      follow_redirect!
      expect(response.body).to match(/Please choose one or more|No valid \.eml files uploaded\./)
    end
  end
end
