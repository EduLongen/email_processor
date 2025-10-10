# frozen_string_literal: true

class EmailUploadsController < ApplicationController
  before_action :validate_files, only: [ :create ]

  def index
    @email_uploads = EmailUpload.order(created_at: :desc).page(params[:page])
  end

  def new; end

  def create
    records = []

    @emails.each do |uploaded_io|
      record = EmailUpload.create!(
        status: :queued,
        original_filename: uploaded_io.original_filename,
        raw_file: uploaded_io
      )
      EmailProcessJob.perform_later(record.id)
      records << record
    end

    if records.any?
      redirect_to email_uploads_path, notice: "Queued #{records.size} email(s) for processing."
    else
      redirect_to new_email_upload_path, alert: "No valid .eml files uploaded."
    end
  end

  def show
    @email_upload = EmailUpload.find(params[:id])
  end

  private

  def validate_files
    files = Array(params[:files])
    return redirect_to(new_email_upload_path, alert: "Please choose one or more .eml files.") if files.blank?

    @emails = files.select do |file|
      file.respond_to?(:original_filename) && file.original_filename.to_s.downcase.end_with?(".eml")
    end
  end
end
