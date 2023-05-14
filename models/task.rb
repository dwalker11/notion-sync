require "date"
require "google/apis/tasks_v1"
require "google/apis/calendar_v3"
require "yaml"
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

    set_date extract_date(data, 'Due Date')
  end

  def has_event?
    !@event_id.empty?
  end

  def has_task?
    !@task_id.empty?
  end

  def has_start_time?
    @start.hour > 0
  end

  def same_day?
    @start.to_date === @end.to_date
  end

  def to_google_task
    Google::Apis::TasksV1::Task.new(
      due: @due.rfc3339,
      title: @name,
      notes: encode_notion_id
    )
  end

  def to_google_event
    Google::Apis::CalendarV3::Event.new(
      summary: @name,
      start: self.class.date_time(@start),
      end: self.class.date_time(@end),
      reminders: self.class.default_reminder,
      description: encode_notion_id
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

  def set_date(date)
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

    @due = @start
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

  def encode_notion_id
    YAML.dump({ "notion_id": @id })
  end
end
