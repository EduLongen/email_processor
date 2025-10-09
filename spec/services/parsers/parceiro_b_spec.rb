# frozen_string_literal: true

require "rails_helper"
require "mail"

RSpec.describe Parsers::ParceiroB do
  let(:fixture_path) { Rails.root.join("spec/fixtures/emails/parceiro_b/sample.eml") }
  let(:mail) { Mail.read(fixture_path.to_s) }

  it "extracts fields successfully" do
    result = described_class.call(mail)
    expect(result).to be_success
    expect(result.data[:name]).to eq("John Smith")
    expect(result.data[:email]).to eq("john.smith@example.com")
    expect(result.data[:phone]).to include("44")
    expect(result.data[:product_code]).to eq("PROD-456")
    expect(result.data[:subject]).to include("New lead")
  end

  it "fails when essential contact fields are all missing" do
    bad_mail = Mail.new do
      from    "noreply@parceiro-b.com"
      to      "x@example.com"
      subject "No data"
      body    "Only product info here: PROD-999"
    end

    result = described_class.call(bad_mail)
    expect(result).not_to be_success
    expect(result.errors.join).to match(/Missing essential/)
  end
end
