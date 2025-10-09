# frozen_string_literal: true

FactoryBot.define do
  factory :customer do
    name { Faker::Name.name }
    email { Faker::Internet.unique.email }
    phone { "+55 11 9#{rand(1000..9999)}-#{rand(1000..9999)}" }
    product_code { "PRD-#{rand(100..999)}" }
    source_sender { "sender@example.com" }
    source_subject { "Test Subject" }
  end
end
