# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Customers", type: :request do
  describe "GET /customers" do
    it "renders index" do
      create(:customer, name: "Alice", email: "alice@example.com")
      get customers_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Customers").or include("alice@example.com").or include("Alice")
    end
  end

  describe "GET /customers/:id" do
    it "renders show" do
      customer = create(:customer, name: "Bob", email: "bob@example.com")
      get customer_path(customer)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("bob@example.com").or include("Bob")
    end
  end
end
