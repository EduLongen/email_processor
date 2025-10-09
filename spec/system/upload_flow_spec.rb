# frozen_string_literal: true

require "rails_helper"

RSpec.describe "UploadFlow", type: :system do
  let(:eml_path) { Rails.root.join("spec/fixtures/emails/fornecedor_a/sample.eml") }

  it "uploads an .eml, enqueues processing, and shows success after job runs" do
    visit new_email_upload_path

    attach_file "files", eml_path
    click_button "Upload & Queue"

    expect(page).to have_current_path(email_uploads_path)
    expect(page).to have_content("Queued 1 email(s) for processing.")

    upload = EmailUpload.order(created_at: :desc).first
    EmailProcessJob.perform_now(upload.id)

    visit email_uploads_path
    expect(page).to have_content("success")
    expect(page).to have_content("New lead")
  end
end
