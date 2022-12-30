require "./models/task"
require "./services/event_service"
require "./services/notion_service"
require "./services/task_service"


def process_events(items)
  if items.nil?
    # logger.warn 'There Are No Tasks To Upload To Google Calendar'
    return
  end

  notion          = NotionService.new
  google_calendar = EventService.new
  google_tasks    = TaskService.new

  items.each do |item|
    task = Task.new(item)

    task.set_end_date

    if task.has_task?
      google_tasks.delete task
      notion.update_event task, :task
    end

    if task.has_event?
      google_calendar.update task
    else
      id = google_calendar.create task
      notion.update_event task, :event, id
    end
  end
end

def process_tasks(items)
  if items.nil?
    # logger.warn 'There Are No Tasks To Upload To Google Tasks'
    return
  end

  notion          = NotionService.new
  google_calendar = EventService.new
  google_tasks    = TaskService.new

  items.each do |item|
    task = Task.new(item)

    if task.has_event?
      google_calendar.delete task
      notion.update_task task, :event
    end

    if task.has_task?
      google_tasks.update task
    else
      id = google_tasks.create task
      notion.update_task task, :task, id
    end
  end
end

def has_start_time(task)
  t = task['properties']['Due Date']['date']['start']
  DateTime.parse(t).hour > 0
end
