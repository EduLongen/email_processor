# frozen_string_literal: true

class EmailUploadsController < ApplicationController
  def index
    @email_uploads = EmailUpload.order(created_at: :desc).page(params[:page])
  end

  def new
  end

  def create
    files = Array(params[:files])

    if files.blank?
      redirect_to new_email_upload_path, alert: "Please choose one or more .eml files." and return
    end

    created = []
    files.each do |uploaded_io|
      next unless uploaded_io.respond_to?(:original_filename)
      next unless File.extname(uploaded_io.original_filename).downcase == ".eml"

      record = EmailUpload.create!(status: :queued, original_filename: uploaded_io.original_filename)
      record.raw_file.attach(uploaded_io)
      EmailProcessJob.perform_later(record.id)
      created << record
    end

    if created.any?
      redirect_to email_uploads_path, notice: "Queued #{created.size} email(s) for processing."
    else
      redirect_to new_email_upload_path, alert: "No valid .eml files uploaded."
    end
  end

  def show
    @email_upload = EmailUpload.find(params[:id])
  end

  def reprocess
    email_upload = EmailUpload.find(params[:id])
    email_upload.update!(status: :queued, error_message: nil)
    EmailProcessJob.perform_later(email_upload.id)
    redirect_to email_upload_path(email_upload), notice: "Re-enqueued for processing."
  end
end
