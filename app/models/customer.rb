# frozen_string_literal: true

class Customer < ApplicationRecord
  validates :email, uniqueness: true, allow_nil: true

  def self.upsert_from(data)
    email = data[:email]
    attrs = {
      name: data[:name],
      phone: data[:phone],
      product_code: data[:product_code],
      source_sender: data[:source_sender],
      source_subject: data[:source_subject]
    }

    if email.present?
      customer = find_or_initialize_by(email: email)
      customer.assign_attributes(attrs)
      customer.save!
      customer
    else
      create!(attrs)
    end
  end
end
