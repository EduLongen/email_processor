# frozen_string_literal: true

class ParsingLogsController < ApplicationController
  def index
    @parsing_logs = ParsingLog
      .merge(filter_by_status)
      .merge(filter_by_parser)
      .merge(filter_by_date)
      .order(processed_at: :desc)
      .page(params[:page])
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

  def filters
    @filters ||= filter_params
  end

  def filter_by_status
    status = filters[:status]
    return ParsingLog.all unless status.present? && ParsingLog.statuses.key?(status)

    ParsingLog.where(status: status)
  end

  def filter_by_parser
    parser = filters[:parser]
    return ParsingLog.all if parser.blank?

    ParsingLog.where(processed_by: parser)
  end

  def filter_by_date
    from = parse_timestamp(filters[:from])
    to = parse_timestamp(filters[:to])

    return ParsingLog.all if from.nil? && to.nil?

    table = ParsingLog.arel_table

    scope = ParsingLog.all
    scope = scope.where(table[:processed_at].gteq(from)) if from
    scope = scope.where(table[:processed_at].lteq(to)) if to
    scope
  end

  def parse_timestamp(value)
    return if value.blank?

    Time.zone.parse(value)
  rescue ArgumentError
    nil
  end

  def filter_params
    params.permit(:status, :parser, :from, :to)
  end
end
