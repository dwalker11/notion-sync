require "date"
require "google/apis/tasks_v1"
require_relative "./notion_helpers"


class Task
  include NotionHelpers

  attr_reader :id, :due, :event_id, :task_id

  def initialize(data)
    @id       = extract_id(data)
    @name     = extract_title(data)
    @event_id = extract_g_event_id(data)
    @task_id  = extract_g_task_id(data)

    date = extract_date(data, 'Due Date')
    @due = DateTime.parse(date['start'])
  end

  def has_event?
    !@event_id.empty?
  end

  def has_task?
    !@task_id.empty?
  end

  def to_google
    Google::Apis::TasksV1::Task.new(
      title: @name,
      due: @due.rfc3339
      # TODO: add timezone
    )
  end
end
