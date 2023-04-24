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

    set_time_range extract_date(data, 'Start Time')
    set_recurrance_rule # extract_routine(data)
  end

  def active?
    @active
  end

  def has_event?
    !@event_id.empty?
  end

  def to_google_event
    Google::Apis::CalendarV3::Event.new(
      summary: @name,
      start: self.class.date_time(@start),
      end: self.class.date_time(@end),
      recurrence: @recurrence_rule,
      reminders: self.class.default_reminder,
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

  def set_time_range(date)
    if date.nil?
      @start = DateTime.now
      @start.new_offset '-04:00'
      set_end_date
    elsif date['end'].nil?
      @start = DateTime.parse(date['start'])
      set_end_date
    else
      @start = DateTime.parse(date['start'])
      @end   = DateTime.parse(date['end'])
    end
  end

  def set_end_date(interval=1)
    @end = DateTime.new(
      @start.year,
      @start.mon,
      @start.day,
      @start.hour + interval,
      @start.min,
      @start.sec,
      @start.offset
    )
  end

  def set_recurrance_rule
    @recurrence_rule = ['RRULE:FREQ=DAILY']
  end
end