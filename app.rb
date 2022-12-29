require "./helpers"
require "./services/notion_service"
require 'sinatra'


get '/' do
  'Hello world!'
end

post '/' do
  notion = NotionService.new

  # logger.info 'Fetching tasks from Notion'
  tasks = notion.fetch_tasks # pass in a date (optionally)

  if tasks.empty?
    # logger.warn 'There Are No Tasks To Sync.'
    return
  end

  # logger.info 'Categorizing fetched tasks'
  groupedTasks = tasks.group_by { |t| has_start_time(t) ? 'events' : 'tasks' }

  # logger.info 'Uploading tasks to Google Calendar'
  process_events groupedTasks['events']

  # logger.info 'Uploading tasks to Google Tasks'
  process_tasks groupedTasks['tasks']

  # logger.info 'Done!'
  :ok
end

post '/two' do
  # a
end
