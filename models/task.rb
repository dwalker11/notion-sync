require "date"
require "google/apis/tasks_v1"
require "google/apis/calendar_v3"
require_relative "./notion_helpers"


class Task
  include NotionHelpers

  attr_reader :id, :name, :due, :start, :end, :status, :event_id, :task_id

  def initialize(data)
    @id       = extract_id(data)
    @name     = extract_title(data)
    @status   = extract_status(data)
    @event_id = extract_g_event_id(data)
    @task_id  = extract_g_task_id(data)

    date = extract_date(data, 'Due Date')

    if !date.nil?
      @start = DateTime.parse(date['start'])
      @end   = date['end']
      @due   = @start

      @start.new_offset '-04:00'
    end
  end

  def set_end_date(hour_interval=1)
    unless @end.nil?
      @end = DateTime.parse(@end)
    else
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

    @end.new_offset '-04:00'
  end

  def has_event?
    !@event_id.empty?
  end

  def has_task?
    !@task_id.empty?
  end

  def to_google_task
    Google::Apis::TasksV1::Task.new(
      title: @name,
      due: @due.rfc3339
    )
  end

  def to_google_event
    Google::Apis::CalendarV3::Event.new(
      summary: @name,
      start: self.class.date_time(@start),
      end: self.class.date_time(@end),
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
end
