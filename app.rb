require "./services/notion_service"
require "./utils"
require "google/cloud/error_reporting"
require "google/cloud/logging"
require "sinatra"

use Google::Cloud::ErrorReporting::Middleware
use Google::Cloud::Logging::Middleware

get '/' do
  'Hello world!'
end

post '/tasks/sync' do
  notion = NotionService.new

  logger.info 'Fetching tasks from Notion'
  tasks = notion.fetch_tasks # TODO: pass in a date (optionally)

  unless tasks.empty?
    logger.info "Syncing #{tasks.size} Tasks."
  else
    logger.warn 'There Are No Tasks To Sync.'
    return
  end

  logger.info 'Categorizing fetched tasks'
  grouped_tasks = tasks.group_by { |t| has_start_time(t) ? 'events' : 'tasks' }

  events = grouped_tasks['events'] || []
  tasks  = grouped_tasks['tasks'] || []

  logger.info 'There Are No Tasks To Upload To Google Calendar' if events.empty?
  events.each { |t| process_events t }

  logger.info 'There Are No Tasks To Upload To Google Tasks' if tasks.empty?
  tasks .each { |t| process_tasks t }

  logger.info 'Done!'
  :ok
end

post '/tasks/clear' do
  notion = NotionService.new

  logger.info 'Fetching tasks from Notion'
  tasks = notion.fetch_tasks # TODO: pass in a date (optionally)

  if tasks.empty?
    logger.warn 'There Are No Tasks To Sync.'
    return
  end

  logger.info 'Filtering tasks'
  filtered_tasks = tasks.select { |t| has_task_id(t) }

  filtered_tasks ||= []

  logger.info 'There Are No Tasks To Clear' if filtered_tasks.empty?
  filtered_tasks.each { |t| process_todays_tasks t }

  logger.info 'Done!'
  :ok
end
