require "google/apis/tasks_v1"
require_relative "./google_service"


TASKLIST_ID = 'MDM3NDgxNTAyNTY5NDA3MzY0MTc6MDow'

class TaskService < GoogleService
  def initialize
    @service = Google::Apis::TasksV1::TasksService.new
    @service.client_options.application_name = 'TASKS_APPLICATION'
    @service.authorization = authorize [Google::Apis::TasksV1::AUTH_TASKS]
  end

  def create(task)
    response = @service.insert_task(TASKLIST_ID, task.to_google_task)
    # logger.info "Task created: #{response.self_link}"
    response.id
  rescue StandardError => e
    # logger.fatal e
  end

  def update(task)
    current         = @service.get_task(TASKLIST_ID, task.task_id)
    current.due     = task.due.rfc3339
    current.deleted = false # Deleted tasks are "soft deleted". This will undelete it.

    @service.update_task(TASKLIST_ID, task.task_id, current)

    # logger.info "Task updated"
    :ok
  rescue StandardError => e
    # logger.fatal e
  end

  def delete(task)
    response = @service.delete_task(TASKLIST_ID, task.task_id)
    # logger.info "Task deleted"
  rescue StandardError => e
    # logger.fatal e
  end
end
