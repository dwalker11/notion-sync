require "./models/task"
require "./services/event_service"
require "./services/notion_service"
require "./services/task_service"
require "google/cloud/error_reporting"


def process_events(event_task)
  task = Task.new event_task

  logger.info "Processing task #{task.id}"

  notion          = NotionService.new
  google_calendar = EventService.new
  google_tasks    = TaskService.new

  task.set_end_date

  if task.has_task?
    logger.info "Removing Google tasks for task #{task.id}"
    google_tasks.delete task
    notion.update_value task, 'G Task Id'
  end

  event = google_calendar.fetch(task) if task.has_event?

  if event.nil?
    logger.info "Uploading event #{task.id} to Google Calendar"
    id = google_calendar.create task
    notion.update_value task, 'G Event Id', id
  else
    logger.info "Updating event #{task.id} on Google Calendar"
    event.start  = Task::date_time(task.start)
    event.end    = Task::date_time(task.end)
    event.status = "confirmed" # Deleted events are "soft deleted". This will undelete it.
    google_calendar.update task, event
  end
rescue StandardError => e
  logger.error e
  Google::Cloud::ErrorReporting.report e
end

def process_tasks(base_task)
  task = Task.new base_task

  logger.info "Processing task #{task.id}"

  notion          = NotionService.new
  google_calendar = EventService.new
  google_tasks    = TaskService.new

  if task.has_event?
    logger.info "Removing Google event for task #{task.id}"
    google_calendar.delete task
    notion.update_value task, 'G Event Id'
  end

  g_task = google_tasks.fetch(task) if task.has_task?

  if g_task.nil?
    logger.info "Uploading task #{task.id} to Google Tasks"
    id = google_tasks.create task
    notion.update_value task, 'G Task Id', id
  else
    logger.info "Updating task #{task.id} on Google Tasks"
    g_task.due     = task.due.rfc3339
    g_task.deleted = false # Deleted tasks are "soft deleted". This will undelete it.
    google_tasks.update task, g_task
  end
rescue StandardError => e
  logger.error e
  Google::Cloud::ErrorReporting.report e
end

def process_todays_tasks(base_task)
  task = Task.new base_task

  logger.info "Processing task #{task.id}"

  notion       = NotionService.new
  google_tasks = TaskService.new

  task_completed   = task.status.match?(/complete/i)
  g_task           = google_tasks.fetch task
  g_task_completed = g_task.status.match?(/complete/i)

  return unless task_completed || g_task_completed

  logger.info "Clearing tasks #{task.id}"

  if !task_completed
    notion.update_selection task, 'Status', 'Complete 🙌'
  end

  if !g_task_completed
    g_task.status = 'completed'
    google_tasks.update task, g_task
  end
rescue StandardError => e
  logger.error e
  Google::Cloud::ErrorReporting.report e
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
