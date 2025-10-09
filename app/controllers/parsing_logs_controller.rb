# frozen_string_literal: true

class ParsingLogsController < ApplicationController
  def index
    @status = params[:status].presence
    @parser = params[:parser].presence
    @from   = params[:from].presence
    @to     = params[:to].presence

    scope = ParsingLog.all
    scope = scope.where(status: @status) if @status.in?(ParsingLog.statuses.keys)
    scope = scope.where(processed_by: @parser) if @parser

    if @from
      from_time = Time.zone.parse(@from)&.beginning_of_day rescue nil
      scope = scope.where("processed_at >= ?", from_time) if from_time
    end
    if @to
      to_time = Time.zone.parse(@to)&.end_of_day rescue nil
      scope = scope.where("processed_at <= ?", to_time) if to_time
    end

    @parsing_logs = scope.order(processed_at: :desc).page(params[:page])
  end

  def show
    @parsing_log = ParsingLog.find(params[:id])

    respond_to do |format|
      format.html
      format.json do
        render json: {
          id: @parsing_log.id,
          status: @parsing_log.status,
          processed_by: @parsing_log.processed_by,
          filename: @parsing_log.filename,
          processed_at: @parsing_log.processed_at,
          email_upload_id: @parsing_log.email_upload_id,
          extracted_data: @parsing_log.extracted_data,
          error_details: @parsing_log.error_details
        }
      end
    end
  end

  def rerun
    log = ParsingLog.find(params[:id])
    upload = log.email_upload
    upload.update!(status: :queued, error_message: nil)
    EmailProcessJob.perform_later(upload.id)
    redirect_to parsing_log_path(log), notice: "Re-enqueued associated email upload."
  end
end
