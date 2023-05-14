require "sinatra"
require "stackdriver"
require "yaml"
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

  # TODO: Create a set to perform a check before sync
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
  google_service = GoogleTasks.new
  notion_service = NotionTasks.new

  logger.info "Fetching Tasks From Google"
  google_tasks = google_service.fetch_all
  google_tasks = google_tasks.to_h do |t|
    id = extract_notion_id(t.notes)
    id.nil? ? [nil, nil] : [id, t]
  end

  logger.info "Fetching Today's Tasks From Notion"
  notion_tasks = notion_service.fetch_scheduled_tasks
  notion_tasks = notion_tasks.to_h do |t|
    task = Task.new(t)
    [task.id, task]
  end

  google_tasks.each do |id, t|
    next if id.nil?

    task = notion_tasks.fetch(id, nil)
    task = notion_service.fetch_task(t.title).first if task.nil?

    if task.nil?
      logger.warn "Cannot find task in notion: #{t.title}"
      next
    end

    case
    when t.status.match?(/complete/i)
      logger.info "Syncing Google and Notion Tasks"
      sync_completed_task task, t
    when task.status.match?(/todo/i) && task.due.nil?
      logger.info "Deleting deprioritized task: #{t.title}"
      google_service.delete t
    when !task.status.match?(/todo/i) && !task.due.nil?
      logger.info "Changing task into an event"
      transform_google_task t
    end
  end

  notion_tasks.each do |id, t|
    next unless t.has_task? && t.status.match?(/complete/i)
    task = google_tasks.fetch(id, nil)

    if !task.nil?
      logger.info "Syncing Google and Notion Tasks"
      sync_completed_task(t, task)
    end
  end

  logger.info 'Done!'

  :ok
end
