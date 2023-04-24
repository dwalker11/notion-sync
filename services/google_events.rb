require "google/apis/calendar_v3"
require_relative "./google_service"


module Calendar
  PRIMARY = 'primary'
  HABITS  = 'aa3be69451a755aa9d2cdda77f1336d73f6692eb03a66dd08b639c024b807a7b@group.calendar.google.com'
end

class GoogleEvents
  def initialize
    g_service = GoogleService.instance
    @service = Google::Apis::CalendarV3::CalendarService.new
    @service.client_options.application_name = 'CALENDAR_APPLICATION'
    @service.authorization = g_service.authorize([Google::Apis::CalendarV3::AUTH_CALENDAR])
  end

  def fetch_all(calendar = Calendar::PRIMARY)
    @service.list_events calendar
  rescue StandardError => e
    # logger.error e
    nil
  end

  def fetch(task, calendar = Calendar::PRIMARY)
    @service.get_event calendar, task.event_id
  rescue StandardError => e
    # logger.error e
    nil
  end

  def create(task, calendar = Calendar::PRIMARY)
    response = @service.insert_event(calendar, task.to_google_event)
    response.id
  end

  def update(task, updated_event, calendar = Calendar::PRIMARY)
    @service.update_event calendar, task.event_id, updated_event
    :ok
  end

  def delete(task, calendar = Calendar::PRIMARY)
    response = @service.delete_event(calendar, task.event_id)
  rescue StandardError => e
    # logger.error e
  end
end
