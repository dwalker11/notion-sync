require "./models/task"
require "./services/notion_service"
require "./services/task_service"
require "./utils"
require "google/cloud/error_reporting"
require "google/cloud/logging"
require "sinatra"


use Google::Cloud::ErrorReporting::Middleware
use Google::Cloud::Logging::Middleware

get '/' do
  erb :index
end

post '/tasks/sync' do
  request.body.rewind  # in case someone already read it

  data = JSON.parse request.body.read
  task_date = DateTime.parse(data['date']) unless data['date'].nil?

  logger.info 'Fetching tasks from Notion'

  notion = NotionService.new
  tasks  = notion.fetch_scheduled_tasks(date: task_date || DateTime.now)

  if tasks.empty?
    logger.warn 'There Are No Tasks To Sync.'
    return
  end

  grouped_tasks = tasks.group_by { |t| has_start_time(t) ? 'events' : 'tasks' }
  events        = grouped_tasks['events'] || []
  tasks         = grouped_tasks['tasks'] || []

  if events.empty?
    logger.info 'There Are No Tasks To Upload To Google Calendar'
  else
    logger.info "Uploding #{events.size} Events To Google Calendar"
    events.each { |t| sync_events Task.new(t) }
  end

  if tasks.empty?
    logger.info 'There Are No Tasks To Upload To Google Tasks'
  else
    logger.info "Uploading #{tasks.size} Tasks To Google Tasks'"
    tasks.each { |t| sync_tasks Task.new(t) }
  end

  logger.info 'Done!'

  :ok
end

post '/tasks/clear' do
  logger.info 'Fetching Tasks From Google Tasks'

  task_service = TaskService.new
  google_tasks = task_service.fetch_all.to_h { |t| [t.id, t] }

  logger.info "Fetching Scheduled Tasks From Notion"

  notion_service  = NotionService.new
  scheduled_tasks = notion_service.fetch_scheduled_tasks(show_completed: true)

  # Remove Notion tasks that don't have a task_id
  scheduled_tasks.select! { |t| has_task_id(t) }

  logger.info "Clearing #{scheduled_tasks.size} : #{google_tasks.size} Tasks." unless scheduled_tasks.empty?

  scheduled_tasks.each do |t| 
    task = Task.new(t)
    g_task = google_tasks.fetch(task.task_id, nil)

    next if g_task.nil?

    result = sync_completed_tasks(task, g_task)
    google_tasks.delete(task.task_id) if result == :ok
  end

  # Remove Google tasks that are already completed
  google_tasks.select! { |_, t| !t.status.match?(/complete/i) }

  logger.info "Removing The Remaining #{google_tasks.size} Task From Google" unless google_tasks.empty?

  google_tasks.each_value do |t|
    data = notion_service.fetch_task(t.title).first
    next if data.nil?
    task = Task.new(data)
    next if task.status.match?(/todo/i) && !task.due.nil?
    delete_google_task task
  end

  logger.info 'Done!'

  :ok
end
