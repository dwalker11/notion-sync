require "date"
require "google/apis/calendar_v3"
require_relative "./notion_helpers"


class Event
  include NotionHelpers

  attr_reader :id, :start, :end, :event_id, :task_id

  def initialize(data)
    @id       = extract_id(data)
    @name     = extract_title(data)
    @event_id = extract_g_event_id(data)
    @task_id  = extract_g_task_id(data)

    date   = extract_date(data, 'Due Date')
    @start = DateTime.parse(date['start'])
    @end   = date['end']

    if @end.nil?
      set_end_date
    else
      @end = DateTime.parse(@end)
    end
  end

  def has_event?
    !@event_id.empty?
  end

  def has_task?
    !@task_id.empty?
  end

  def to_google
    Google::Apis::CalendarV3::Event.new(
      summary: @name,
      start: self.date_time(@start),
      end: self.date_time(@end),
      reminders: self.default_reminder,
    )
  end

  def self.date_time(time)
    Google::Apis::CalendarV3::EventDateTime.new(
      date_time: time.iso8601,
      time_zone: 'America/New_York'
    )
  end
  
  def self.default_reminder
    Google::Apis::CalendarV3::Event::Reminders.new(
      use_default: false,
      overrides: [
        Google::Apis::CalendarV3::EventReminder.new(
          reminder_method: 'popup',
          minutes: 10
        )
      ]
    )
  end

  private

  def set_end_date(hour_interval=1)
    @end = DateTime.new(
      @start.year,
      @start.mon,
      @start.day,
      @start.hour + hour_interval,
      @start.min,
      @start.sec,
      @start.offset
    )
  end
end
