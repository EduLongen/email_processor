# frozen_string_literal: true

FactoryBot.define do
  factory :parsing_log do
    association :email_upload
    status { :success }
    extracted_data { { name: Faker::Name.name, email: Faker::Internet.email } }
    error_details { nil }
    processed_by { "Parsers::FornecedorA" }
    filename { "sample.eml" }
    processed_at { Time.current }
  end
end
