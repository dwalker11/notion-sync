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

post '/habits/sync' do
  notion_habits = NotionHabits.new
  google_events = GoogleEvents.new

  logger.info 'Fetching habits from Notion'

  habits = notion_habits.fetch_all

  if habits.empty?
    logger.warn 'There Are No Habits To Sync.'
    return
  end

  # events = google_events.fetch_all(Calendar::HABITS)

  habits.each do |h|
    habit = Habit.new(h)

    should_create = habit.active? && !habit.has_event?
    should_delete = !habit.active? && habit.has_event?

    if should_create
      logger.info "Adding an Event to Google Calendar"
      id = google_events.create(habit, Calendar::HABITS)
      notion_habits.update_value habit, 'G Event Id', id
    elsif should_delete
      logger.info "Deleting an Event in Google Calendar"
      google_events.delete habit, Calendar::HABITS
      notion_habits.update_value habit, 'G Event Id'
    end
  end

  logger.info 'Done!'

  :ok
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

  tasks.each do |t|
    task = Task.new(t)

    if task.has_start_time? || !task.same_day?
      logger.info "Adding an Event To Google Calendar"
      sync_event task
    else
      logger.info "Adding a Task To Google Tasks'"
      sync_task task
    end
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

    result = sync_completed_task(task, g_task)
    google_tasks.delete(task.task_id) if result == :ok
  end

  # Google -> Notion
  completed_g_tasks = google_tasks.select { |_, t| t.status.match?(/complete/i) }

  logger.info "Syncing #{completed_g_tasks.size} Completed Google Task To Notion" unless completed_g_tasks.empty?

  completed_g_tasks.each_value do |g_task|
    data = notion_service.fetch_task(g_task.title).first
    next if data.nil?
    task = Task.new(data)

    result = sync_completed_task(task, g_task)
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

# Move this function notion_tasks file
def has_task_id(task)
  t = task['properties']['G Task Id']['rich_text']
  return false if t.empty?
  t[0]['text']['content'] 
end
