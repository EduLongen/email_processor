# frozen_string_literal: true

module Parsers
  class Base
    def self.call(mail)
      new(mail).call
    end

    def initialize(mail)
      @mail = mail
    end

    def call
      data = parse_body
      data[:subject] ||= extract_subject

      # Normalize keys and ensure contract
      data = Result.symbolize_keys(data)
      if blank?(data[:name]) && blank?(data[:email]) && blank?(data[:phone])
        return Result.fail(errors: "Missing essential contact fields (name/email/phone)")
      end

      Result.ok(data: data)
    rescue StandardError => e
      # Unexpected error: bubble up to job to handle/log
      raise e
    end

    protected

    attr_reader :mail

    def text_body
      raw = if mail.text_part
        mail.text_part.decoded.to_s
      elsif mail.html_part
        ActionView::Base.full_sanitizer.sanitize(mail.html_part.decoded.to_s)
      else
        body_text = (mail.body.respond_to?(:decoded) ? mail.body.decoded.to_s : mail.body.to_s)
        if mail.respond_to?(:content_type) && mail.content_type.to_s.include?("text/html")
          ActionView::Base.full_sanitizer.sanitize(body_text)
        else
          body_text
        end
      end
      ensure_utf8(raw)
    rescue
      ensure_utf8(mail.body.to_s)
    end

    def extract_name
      body = text_body
      [
        /name:\s*(.+)$/i,
        /nome:\s*(.+)$/i
      ].each do |rx|
        m = body.match(rx)
        return m[1].strip if m
      end
      nil
    end

    def extract_email
      body = text_body
      rx = /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i
      m = body.match(/email:\s*(#{rx})/i) || body.match(rx)
      val = m && m[1] ? m[1] : (m && m[0])
      val&.to_s&.encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
    end

    def extract_phone
      body = text_body
      # Prefer explicit label first, then fallback to any phone-like pattern
      labeled = body.match(/(?:phone|telefone)\s*:\s*([+\d][\d\s().-]{6,})/i)
      return labeled[1].strip if labeled

      m = body.match(/[+\d][\d\s().-]{6,}/)
      m && m[0]&.strip
    end

    def extract_product_code
      body = text_body
      # Match explicit label first (Product Code / Cod. Produto), then fallback to generic pattern like ABC-123
      labeled = body.match(/(?:product[_\s-]?code|cod[.\s-]*produto)\s*:\s*([A-Za-z0-9_-]+)/i)
      return labeled[1].strip if labeled

      m = body.match(/\b[A-Z]{2,}-\d{3,}\b/)
      m && m[0]
    end

    def extract_subject
      ensure_utf8(mail.subject.to_s)
    end

    def blank?(v)
      v.respond_to?(:empty?) ? v.empty? : !v
    end

    # Ensure strings are valid UTF-8 for DB/storage safety
    def ensure_utf8(str)
      s = str.to_s
      return s if s.encoding.name == "UTF-8" && s.valid_encoding?
      s.encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
    rescue Encoding::UndefinedConversionError, Encoding::InvalidByteSequenceError
      s.force_encoding("ISO-8859-1").encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
    rescue
      s.encode("UTF-8", invalid: :replace, undef: :replace, replace: "") rescue s
    end

    # Override in subclasses; must return a Hash with keys like :name, :email, etc.
    def parse_body
      raise NotImplementedError, "subclasses must implement #parse_body"
    end
  end
end
