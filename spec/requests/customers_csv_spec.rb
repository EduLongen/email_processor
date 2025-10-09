# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Customers CSV", type: :request do
  it "returns CSV with headers and rows" do
    create(:customer, id: 123, name: "Alice", email: "alice@example.com", phone: "123", product_code: "P-1", source_sender: "sender@a.com", source_subject: "Subj")

    get customers_path(format: :csv)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/csv")
    body = response.body
    expect(body).to include("id,name,email,phone,product_code,source_sender,source_subject,created_at")
    expect(body).to include("alice@example.com")
  end
end
