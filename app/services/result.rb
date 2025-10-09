# frozen_string_literal: true

Result = Struct.new(:success, :data, :errors, :parser, keyword_init: true) do
  def success?
    !!success
  end

  def failure?
    !success?
  end

  def self.ok(data: {}, parser: nil)
    new(success: true, data: symbolize_keys(data), errors: [], parser: parser)
  end

  def self.fail(errors:, data: {}, parser: nil)
    errs = Array(errors).compact
    new(success: false, data: symbolize_keys(data), errors: errs, parser: parser)
  end

  def self.symbolize_keys(hash)
    return {} unless hash
    hash.each_with_object({}) { |(k, v), h| h[k.to_sym] = v }
  end
end
