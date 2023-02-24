require "google/apis/tasks_v1"
require "google/cloud/logging"
require_relative "./google_service"


TASKLIST_ID = 'MDM3NDgxNTAyNTY5NDA3MzY0MTc6MDow'

class TaskService
  def initialize
    g_service = GoogleService.instance
    @service = Google::Apis::TasksV1::TasksService.new
    @service.client_options.application_name = 'TASKS_APPLICATION'
    @service.authorization = g_service.authorize([Google::Apis::TasksV1::AUTH_TASKS])
  end

  def fetch_all
    task_list = @service.list_tasks(TASKLIST_ID, show_completed: true)
    task_list.items
  rescue StandardError => e
    logger.error e
    []
  end

  def fetch(task)
    @service.get_task TASKLIST_ID, task.task_id
  rescue StandardError => e
    logger.error e
    nil
  end

  def create(task)
    response = @service.insert_task(TASKLIST_ID, task.to_google_task)
    response.id
  end

  def update(task, updated_task)
    @service.update_task TASKLIST_ID, task.task_id, updated_task
    :ok
  end

  def delete(task)
    @service.delete_task TASKLIST_ID, task.task_id
  rescue StandardError => e
    logger.error e
  end
end
