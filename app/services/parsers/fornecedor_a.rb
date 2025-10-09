# frozen_string_literal: true

module Parsers
  class FornecedorA < Base
    protected

    def parse_body
      {
        name: extract_name,
        email: extract_email,
        phone: extract_phone,
        product_code: extract_product_code,
        subject: extract_subject,
        raw: { vendor: "FornecedorA" }
      }
    end
  end
end
