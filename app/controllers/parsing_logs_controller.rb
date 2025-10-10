# frozen_string_literal: true

class ParsingLogsController < ApplicationController
  def index
    filters = filter_params

    scope = ParsingLog.all
    scope = scope.where(status: filters[:status]) if filters[:status].present? && filters[:status].in?(ParsingLog.statuses.keys)
    scope = scope.where(processed_by: filters[:parser]) if filters[:parser].present?
    scope = scope.where("processed_at >= ?", filters[:from]) if filters[:from].present?
    scope = scope.where("processed_at <= ?", filters[:to]) if filters[:to].present?

    @parsing_logs = scope.order(processed_at: :desc).page(params[:page])
  end

  def show
    @parsing_log = ParsingLog.find(params[:id])

    respond_to do |format|
      format.html
      format.json # renders app/views/parsing_logs/show.json.erb
    end
  end

  def rerun
    log = ParsingLog.find(params[:id])
    upload = log.email_upload
    upload.update!(status: :queued, error_message: nil)
    EmailProcessJob.perform_later(upload.id)
    redirect_to parsing_log_path(log), notice: "Re-enqueued associated email upload."
  end

  private

  def filter_params
    params.permit(:status, :parser, :from, :to)
  end
end
