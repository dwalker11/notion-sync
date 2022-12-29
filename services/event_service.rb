require "google/apis/calendar_v3"
require_relative "./google_service"
require_relative "../models/event"


CALENDAR_ID = 'primary'

class EventService < GoogleService
  def initialize
    @service = Google::Apis::CalendarV3::CalendarService.new
    @service.client_options.application_name = 'CALENDAR_APPLICATION'
    @service.authorization = authorize [Google::Apis::CalendarV3::AUTH_CALENDAR]
  end

  def create(event)
    response = @service.insert_event(CALENDAR_ID, event.to_google)
    # logger.info "Event created: #{response.html_link}"
    response.id
  rescue StandardError => e
    # logger.fatal e
  end

  def update(event)
    current        = @service.get_event(CALENDAR_ID, event.event_id)
    current.start  = Event::date_time(event.start)
    current.end    = Event::date_time(event.end)
    current.status = "confirmed" # Deleted events are "soft deleted". This will undelete it.

    @service.update_event(CALENDAR_ID, event.event_id, current)
  
    # logger.info "Event updated"
    :ok
  rescue StandardError => e
    # logger.fatal e
  end

  def delete(id)
    response = @service.delete_event(CALENDAR_ID, id)
    # logger.info "Event deleted"
  rescue StandardError => e
    # logger.fatal e
  end
end
