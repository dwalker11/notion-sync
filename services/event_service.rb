require "google/apis/calendar_v3"
require "google/cloud/logging"
require_relative "./google_service"


CALENDAR_ID = 'primary'

class EventService
  def initialize
    g_service = GoogleService.instance
    @service = Google::Apis::CalendarV3::CalendarService.new
    @service.client_options.application_name = 'CALENDAR_APPLICATION'
    @service.authorization = g_service.authorize([Google::Apis::CalendarV3::AUTH_CALENDAR])
  end

  def fetch(task)
    @service.get_event CALENDAR_ID, task.event_id
  rescue StandardError => e
    logger.error e
    nil
  end

  def create(task)
    response = @service.insert_event(CALENDAR_ID, task.to_google_event)
    response.id
  end

  def update(task, updated_event)
    @service.update_event CALENDAR_ID, task.event_id, updated_event
    :ok
  end

  def delete(task)
    response = @service.delete_event(CALENDAR_ID, task.event_id)
  rescue StandardError => e
    logger.error e
  end
end
