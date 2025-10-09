# frozen_string_literal: true

require "rails_helper"
require "mail"

RSpec.describe Parsers::FornecedorA do
  let(:fixture_path) { Rails.root.join("spec/fixtures/emails/fornecedor_a/sample.eml") }
  let(:mail) { Mail.read(fixture_path.to_s) }

  it "extracts fields successfully" do
    result = described_class.call(mail)
    expect(result).to be_success
    expect(result.data[:name]).to eq("Jane Doe")
    expect(result.data[:email]).to eq("jane.doe@example.com")
    expect(result.data[:phone]).to include("555")
    expect(result.data[:product_code]).to eq("PROD-123")
    expect(result.data[:subject]).to include("New lead")
  end

  it "fails when essential contact fields are all missing" do
    bad_mail = Mail.new do
      from    "noreply@fornecedor-a.com"
      to      "x@example.com"
      subject "No data"
      body    "Only product info here: PROD-999"
    end

    result = described_class.call(bad_mail)
    expect(result).not_to be_success
    expect(result.errors.join).to match(/Missing essential/)
  end
end
