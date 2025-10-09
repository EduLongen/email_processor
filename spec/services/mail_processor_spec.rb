# frozen_string_literal: true

require "rails_helper"

RSpec.describe MailProcessor do
  let(:known_path) { Rails.root.join("spec/fixtures/emails/fornecedor_a/sample.eml") }
  let(:unknown_path) { Rails.root.join("spec/fixtures/emails/unknown/sample.eml") }

  def build_upload_with_file(path)
    EmailUpload.create!(status: :queued, original_filename: File.basename(path)).tap do |u|
      File.open(path) do |f|
        u.raw_file.attach(io: f, filename: File.basename(path), content_type: "message/rfc822")
      end
    end
  end

  it "returns success result with parsed data for known sender" do
    upload = build_upload_with_file(known_path)

    result = described_class.call(upload)

    expect(result).to be_success
    expect(result.parser).to eq(Parsers::FornecedorA)
    expect(result.data[:email]).to eq("jane.doe@example.com")
    expect(result.data[:sender]).to match(/fornecedor-a/) # set by service
    expect(result.errors).to be_empty
  end

  it "returns failure when no parser is registered" do
    upload = build_upload_with_file(unknown_path)

    result = described_class.call(upload)

    expect(result).not_to be_success
    expect(result.errors.join).to include("No parser registered")
    expect(result.data[:subject]).to include("Lead from unknown")
  end
end
