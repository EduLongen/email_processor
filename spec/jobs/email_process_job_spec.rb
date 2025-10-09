# frozen_string_literal: true

require "rails_helper"

RSpec.describe EmailProcessJob, type: :job do
  let(:known_path) { Rails.root.join("spec/fixtures/emails/fornecedor_a/sample.eml") }
  let(:unknown_path) { Rails.root.join("spec/fixtures/emails/unknown/sample.eml") }

  def build_upload_with_file(path)
    EmailUpload.create!(status: :queued, original_filename: File.basename(path)).tap do |u|
      File.open(path) do |f|
        u.raw_file.attach(io: f, filename: File.basename(path), content_type: "message/rfc822")
      end
    end
  end

  it "processes a known sender successfully and writes records" do
    upload = build_upload_with_file(known_path)

    expect {
      described_class.perform_now(upload.id)
    }.to change { ParsingLog.count }.by(1)

    upload.reload
    expect(upload.status).to eq("success")
    expect(upload.sender).to include("fornecedor-a.com")
    expect(upload.subject).to include("New lead")
    expect(upload.parsed_payload).to include("email" => "jane.doe@example.com")

    customer = Customer.find_by(email: "jane.doe@example.com")
    expect(customer).to be_present
    expect(customer.name).to eq("Jane Doe")
    expect(customer.source_sender).to include("fornecedor-a.com")
  end

  it "marks as failed and logs error for unknown sender" do
    upload = build_upload_with_file(unknown_path)

    expect {
      described_class.perform_now(upload.id)
    }.to change { ParsingLog.count }.by(1)

    upload.reload
    expect(upload.status).to eq("failed")
    expect(upload.error_message).to be_present

    log = ParsingLog.order(created_at: :desc).first
    expect(log).to be_failure
    expect(log.error_details).to include("No parser registered")
  end
end
