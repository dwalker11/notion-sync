require "./helpers"
require "./services/notion_service"
require "sinatra"


get '/' do
  'Hello world!'
end

post '/tasks/sync' do
  notion = NotionService.new

  # logger.info 'Fetching tasks from Notion'
  tasks = notion.fetch_tasks # TODO: pass in a date (optionally)

  if tasks.empty?
    # logger.warn 'There Are No Tasks To Sync.'
    return
  end

  # logger.info 'Categorizing fetched tasks'
  grouped_tasks = tasks.group_by { |t| has_start_time(t) ? 'events' : 'tasks' }

  # logger.info 'Uploading tasks to Google Calendar'
  process_events grouped_tasks['events']

  # logger.info 'Uploading tasks to Google Tasks'
  process_tasks grouped_tasks['tasks']

  # logger.info 'Done!'
  :ok
end

post '/tasks/clear' do
  notion = NotionService.new

  # logger.info 'Fetching tasks from Notion'
  tasks = notion.fetch_tasks # TODO: pass in a date (optionally)

  if tasks.empty?
    # logger.warn 'There Are No Tasks To Sync.'
    return
  end

  # logger.info 'Filtering tasks'
  filtered_tasks = tasks.select { |t| has_task_id(t) }

  # logger.info 'Something'
  process_todays_tasks filtered_tasks

  # logger.info 'Done!'
  :ok
end
