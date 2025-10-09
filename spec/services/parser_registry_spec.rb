# frozen_string_literal: true

require "rails_helper"

RSpec.describe ParserRegistry do
  describe ".fetch" do
    it "returns class for matching domain" do
      expect(described_class.fetch("noreply@fornecedor-a.com")).to eq(Parsers::FornecedorA)
    end

    it "returns class for matching domain only" do
      expect(described_class.fetch("parceiro-b.com")).to eq(Parsers::ParceiroB)
    end

    it "returns nil if no mapping" do
      expect(described_class.fetch("unknown@example.org")).to be_nil
    end
  end
end
