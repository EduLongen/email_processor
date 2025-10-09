# frozen_string_literal: true

require "mail"

class MailProcessor
  # Process an EmailUpload (with attached .eml) and return a Result
  # Result fields: success?, data (hash), errors (array), parser (class)
  def self.call(email_upload)
    new(email_upload).call
  end

  def initialize(email_upload)
    @email_upload = email_upload
  end

  def call
    mail = load_mail
    sender = detect_sender(mail)
    parser_class = ParserRegistry.fetch(sender)

    unless parser_class
      return Result.fail(errors: "No parser registered for sender: #{sender || 'unknown'}", data: { subject: mail.subject, sender: sender })
    end

    result = parser_class.call(mail)
    data = result.data.merge(sender: sender, subject: result.data[:subject] || mail.subject)

    Result.new(success: result.success?, data: data, errors: result.errors, parser: parser_class)
  rescue Mail::Field::ParseError => e
    Result.fail(errors: "Malformed email headers: #{e.message}")
  rescue => e
    # Unexpected errors bubble to job, but we return failure here to avoid raising in controller context
    Result.fail(errors: e.message)
  end

  private

  attr_reader :email_upload

  def load_mail
    io = email_upload.raw_file&.download
    raise "Missing attached .eml file" unless io
    Mail.read_from_string(io)
  end

  def detect_sender(mail)
    # Prefer envelope return path
    return_path = mail.return_path || mail["Return-Path"]&.value
    from = Array(mail.from).first
    (return_path || from)&.to_s&.downcase
  end
end
