# frozen_string_literal: true

class EmailProcessJob < ApplicationJob
  queue_as :default

  def perform(email_upload_id)
    email_upload = EmailUpload.find_by(id: email_upload_id)
    return unless email_upload

    email_upload.update!(status: :processing)

    result = MailProcessor.call(email_upload)

    ActiveRecord::Base.transaction do
      if result.success?
        # Upsert customer and store parsed payload
        Customer.upsert_from(
          result.data.slice(:name, :email, :phone, :product_code).merge(
            source_sender: result.data[:sender],
            source_subject: result.data[:subject]
          )
        )

        email_upload.update!(
          status: :success,
          parsed_payload: result.data,
          sender: result.data[:sender],
          subject: result.data[:subject]
        )

        ParsingLog.create!(
          email_upload: email_upload,
          status: :success,
          extracted_data: result.data,
          processed_by: result.parser&.name,
          filename: email_upload.filename,
          processed_at: Time.current
        )
      else
        email_upload.update!(
          status: :failed,
          error_message: Array(result.errors).join("; "),
          sender: result.data[:sender],
          subject: result.data[:subject]
        )

        ParsingLog.create!(
          email_upload: email_upload,
          status: :failure,
          extracted_data: result.data || {},
          error_details: Array(result.errors).join("\n"),
          processed_by: result.parser&.name,
          filename: email_upload.filename,
          processed_at: Time.current
        )
      end
    end
  rescue => e
    # Ensure we record a failure log entry
    email_upload&.update!(status: :failed, error_message: e.message)
    ParsingLog.create!(
      email_upload: email_upload,
      status: :failure,
      extracted_data: {},
      error_details: [ e.message, *Array(e.backtrace).first(10) ].join("\n"),
      processed_by: nil,
      filename: email_upload&.filename,
      processed_at: Time.current
    ) if email_upload
    # Do not re-raise to avoid retries unless desired; uncomment to retry
    # raise e
  end
end
