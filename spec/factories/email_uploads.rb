# frozen_string_literal: true

FactoryBot.define do
  factory :email_upload do
    sender { "noreply@fornecedor-a.com" }
    subject { "New lead" }
    status { :queued }
    error_message { nil }
    parsed_payload { {} }
  end
end
