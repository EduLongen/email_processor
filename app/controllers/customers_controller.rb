# frozen_string_literal: true

class CustomersController < ApplicationController
  require "csv"

  def index
    @customers = Customer.order(created_at: :desc).page(params[:page])

    respond_to do |format|
      format.html
      format.csv do
        send_data customers_csv(Customer.order(created_at: :desc)),
                  type: "text/csv; charset=utf-8",
                  filename: "customers-#{Time.current.strftime('%Y%m%d-%H%M%S')}.csv"
      end
    end
  end

  def show
    @customer = Customer.find(params[:id])
  end

  private

  def customers_csv(relation)
    CSV.generate(headers: true) do |csv|
      headers = %w[id name email phone product_code source_sender source_subject created_at]
      csv << headers
      relation.find_each do |c|
        csv << headers.map { |k| c.public_send(k) }
      end
    end
  end
end
