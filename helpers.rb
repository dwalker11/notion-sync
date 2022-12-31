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
      notion.update_value task, 'G Task Id'
    end

    if task.has_event?
      event        = google_calendar.fetch task
      event.start  = Task::date_time(task.start)
      event.end    = Task::date_time(task.end)
      event.status = "confirmed" # Deleted events are "soft deleted". This will undelete it.

      google_calendar.update task, event
    else
      id = google_calendar.create task
      notion.update_value task, 'G Event Id', id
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
      notion.update_value task, 'G Event Id'
    end

    if task.has_task?
      g_task         = google_tasks.fetch task
      g_task.due     = task.due.rfc3339
      g_task.deleted = false # Deleted tasks are "soft deleted". This will undelete it.

      google_tasks.update task, g_task
    else
      id = google_tasks.create task
      notion.update_value task, 'G Task Id', id
    end
  end
end

def process_todays_tasks(items)
  if items.nil?
    # logger.warn 'There Are No Tasks To Upload To Google Tasks'
    return
  end

  notion       = NotionService.new
  google_tasks = TaskService.new

  items.each do |item|
    task             = Task.new item
    task_completed   = task.status.match?(/complete/i)
    g_task           = google_tasks.fetch task
    g_task_completed = g_task.status.match?(/complete/i)

    return unless task_completed || g_task_completed

    if !task_completed
      notion.update_selection task, 'Status', 'Complete 🙌'
    end

    if !g_task_completed
      g_task.status = 'completed'
      google_tasks.update task, g_task
    end
  end
end

def has_start_time(task)
  t = task['properties']['Due Date']['date']['start']
  DateTime.parse(t).hour > 0
end

def has_task_id(task)
  t = task['properties']['G Task Id']['rich_text']
  return false if t.empty?
  t[0]['text']['content']
end
