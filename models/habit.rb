require "date"
require "google/apis/calendar_v3"
require_relative "./notion_helpers"


class Habit
  include NotionHelpers

  attr_reader :id, :name, :event_id

  def initialize(data)
    @id       = extract_id(data)
    @name     = extract_title(data)
    @active   = extract_active_status(data)
    @event_id = extract_g_event_id(data)

    # date = extract_date(data, 'Due Date')
    @start = DateTime.now

    set_end_date
    set_recurrance
  end

  def active?
    @active
  end

  def has_event_id?
    !@event_id.empty?
  end

  def to_google_event
    Google::Apis::CalendarV3::Event.new(
      summary: @name,
      start: self.class.date_time(@start),
      end: self.class.date_time(@end),
      recurrence: ['RRULE:FREQ=DAILY'],
      reminders: self.class.default_reminder,
    )
  end

  def self.date_time(time)
    time ||= DateTime.now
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

  def set_recurrance
  end
end