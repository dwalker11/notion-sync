require "sinatra"
require "stackdriver"
require "./models/habit"
require "./models/task"
require "./services/google_events"
require "./services/google_tasks"
require "./services/notion_habits"
require "./services/notion_tasks"
require "./utils"


Google::Cloud.configure do |config|
  gcp = GoogleService.instance
  config.project_id = gcp.project_id
  config.use_error_reporting = true
end

use Google::Cloud::Logging::Middleware
use Google::Cloud::ErrorReporting::Middleware

get '/' do
  erb :index
end

post '/tasks/sync' do
  request.body.rewind # in case someone already read it

  payload = request.body.read

  if payload.empty? || payload == "{}"
    task_date = DateTime.now
  else
    data = JSON.parse(payload)
    date = data['date']
    task_date = DateTime.parse(date) unless date.nil?
  end

  logger.info 'Fetching tasks from Notion'

  notion = NotionTasks.new
  tasks  = notion.fetch_scheduled_tasks(date: task_date)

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
  task_service = GoogleTasks.new
  google_tasks = task_service.fetch_all.to_h { |t| [t.id, t] }

  logger.info "Fetching Tasks From Google Tasks: #{google_tasks.size}"

  notion_service  = NotionTasks.new
  completed_tasks = notion_service.fetch_scheduled_tasks(show_completed: true)

  logger.info "Fetching Today's Completed Tasks From Notion: #{completed_tasks.size}"

  # Notion -> Google
  completed_tasks.select! { |t| has_task_id(t) } # Remove Notion tasks that don't have a task_id

  logger.info "Clearing #{completed_tasks.size} Completed Notion Tasks From Google." unless completed_tasks.empty?

  completed_tasks.each do |t| 
    task = Task.new(t)
    g_task = google_tasks.fetch(task.task_id, nil)

    next if g_task.nil?

    result = sync_completed_tasks(task, g_task)
    google_tasks.delete(task.task_id) if result == :ok
  end

  # Google -> Notion
  completed_g_tasks = google_tasks.select { |_, t| t.status.match?(/complete/i) }

  logger.info "Syncing #{completed_g_tasks.size} Completed Google Task To Notion" unless completed_g_tasks.empty?

  completed_g_tasks.each_value do |g_task|
    data = notion_service.fetch_task(g_task.title).first
    next if data.nil?
    task = Task.new(data)

    result = sync_completed_tasks(task, g_task)
    google_tasks.delete(task.task_id) if result == :ok
  end

  # Remaining
  logger.info "Processing The Remaining #{google_tasks.size} Google Task" unless google_tasks.empty?

  google_tasks.each_value do |g_task|
    data = notion_service.fetch_task(g_task.title).first
    next if data.nil?
    task = Task.new(data)

    if task.status.match?(/todo/i) && task.due.nil? # Delete deprioritized tasks
      task_service.delete task
    elsif !task.status.match?(/todo/i) && !task.due.nil? # Change task into an event
      transform_google_task task
    end
  end

  logger.info 'Done!'

  :ok
end

post '/habits/sync' do
  notion_habits = NotionHabits.new
  google_events = GoogleEvents.new

  # events = google_events.fetch_all(Calendar::HABITS)

  notion_habits.fetch_all.each do |h|
    habit = Habit.new(h)

    should_create = habit.active? && !habit.has_event_id?
    should_delete = !habit.active? && habit.has_event_id?

    if should_create
      id = google_events.create(habit, Calendar::HABITS)
      notion_habits.update_value habit, 'G Event Id', id
    elsif should_delete
      google_events.delete habit, Calendar::HABITS
      notion_habits.update_value habit, 'G Event Id'
    end
  end

  logger.info 'Done!'

  :ok
end
