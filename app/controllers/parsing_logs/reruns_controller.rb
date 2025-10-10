# frozen_string_literal: true

module ParsingLogs
  class RerunsController < ApplicationController
    def create
      log = ParsingLog.find(params[:parsing_log_id])
      upload = log.email_upload
      upload.update!(status: :queued, error_message: nil)
      EmailProcessJob.perform_later(upload.id)
      redirect_to parsing_log_path(log), notice: "Re-enqueued associated email upload."
    end
  end
end
