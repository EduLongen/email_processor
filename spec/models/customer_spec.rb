# frozen_string_literal: true

require "rails_helper"

RSpec.describe Customer, type: :model do
  describe ".upsert_from" do
    it "updates existing customer by email" do
      customer = create(:customer, email: "user@example.com", phone: "111")

      updated = described_class.upsert_from(
        name: "User",
        email: "user@example.com",
        phone: "222",
        product_code: "X-1",
        source_sender: "noreply@fornecedor-a.com",
        source_subject: "Lead"
      )

      expect(updated.id).to eq(customer.id)
      expect(updated.phone).to eq("222")
      expect(updated.source_sender).to include("fornecedor-a.com")
    end

    it "creates a new customer when email is missing" do
      expect {
        described_class.upsert_from(
          name: "No Email",
          email: nil,
          phone: "333",
          product_code: "Y-2",
          source_sender: "noreply@unknown.com",
          source_subject: "Lead"
        )
      }.to change(Customer, :count).by(1)
    end
  end
end
