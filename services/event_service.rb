require "google/apis/calendar_v3"
require_relative "./google_service"


CALENDAR_ID = 'primary'

class EventService < GoogleService
  def initialize
    super

    @service = Google::Apis::CalendarV3::CalendarService.new
    @service.client_options.application_name = 'CALENDAR_APPLICATION'
    @service.authorization = authorize [Google::Apis::CalendarV3::AUTH_CALENDAR]
  end

  def fetch(task)
    @service.get_event(CALENDAR_ID, task.event_id)
  rescue StandardError => e
    # logger.fatal e
  end

  def create(task)
    response = @service.insert_event(CALENDAR_ID, task.to_google_event)
    # logger.info "Event created: #{response.html_link}"
    response.id
  rescue StandardError => e
    # logger.fatal e
  end

  def update(task, updated_event)
    @service.update_event(CALENDAR_ID, task.event_id, updated_event)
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
