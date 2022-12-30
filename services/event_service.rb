require "google/apis/calendar_v3"
require_relative "./google_service"
require_relative "../models/task"


CALENDAR_ID = 'primary'

class EventService < GoogleService
  def initialize
    @service = Google::Apis::CalendarV3::CalendarService.new
    @service.client_options.application_name = 'CALENDAR_APPLICATION'
    @service.authorization = authorize [Google::Apis::CalendarV3::AUTH_CALENDAR]
  end

  def create(task)
    response = @service.insert_event(CALENDAR_ID, task.to_google_event)
    # logger.info "Event created: #{response.html_link}"
    response.id
  rescue StandardError => e
    # logger.fatal e
  end

  def update(task)
    current        = @service.get_event(CALENDAR_ID, task.event_id)
    current.start  = Task::date_time(task.start)
    current.end    = Task::date_time(task.end)
    current.status = "confirmed" # Deleted events are "soft deleted". This will undelete it.

    @service.update_event(CALENDAR_ID, task.event_id, current)
  
    # logger.info "Event updated"
    :ok
  rescue StandardError => e
    # logger.fatal e
  end

  def delete(task)
    response = @service.delete_event(CALENDAR_ID, task.event_id)
    # logger.info "Event deleted"
  rescue StandardError => e
    # logger.fatal e
  end
end
