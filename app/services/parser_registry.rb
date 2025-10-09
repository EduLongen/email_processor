# frozen_string_literal: true

class ParserRegistry
  # Map of sender domain or address patterns to parser classes
  MAPPINGS = {
    /fornecedor-a\.com\z/i => "Parsers::FornecedorA",
    /parceiro-b\.com\z/i => "Parsers::ParceiroB"
  }.freeze

  def self.fetch(sender)
    return nil if sender.nil?
    addr = sender.to_s.downcase
    domain = addr.split("@").last || addr

    mapping = MAPPINGS.find { |pattern, _klass| pattern === addr || pattern === domain }
    return nil unless mapping

    klass_name = mapping.last
    klass_name.constantize
  rescue NameError
    nil
  end
end
