# frozen_string_literal: true

module EmailUploads
  class ReprocessesController < ApplicationController
    def create
      upload = EmailUpload.find(params[:email_upload_id])
      upload.update!(status: :queued, error_message: nil)
      EmailProcessJob.perform_later(upload.id)
      redirect_to email_upload_path(upload), notice: "Re-enqueued for processing."
    end
  end
end
