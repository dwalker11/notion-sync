require_relative "./notion_service"


class NotionTasks < NotionService
  def initialize
    super
    @database_id = '3f29885b390e40c4a3832557f09bfc10'
  end

  def fetch_scheduled_tasks(date: DateTime.now, show_completed: false)
    post "databases/#{@database_id}/query", filter_scheduled_tasks(date, show_completed)
  end

  def fetch_task(name)
    post "databases/#{@database_id}/query", filter_by_name(name)
  end

  def update_selection(task, property, value='')
    patch "pages/#{task.id}", update_select_value(property, value)
  end

  def update_value(task, property, value='')
    patch "pages/#{task.id}", create_property_values(property, value)
  end

  private

  def filter_scheduled_tasks(date, show_completed)
    date_filter = {
      property: 'Due Date',
      date: { equals: date.strftime('%F') }
    }
    completed_filter = {
      property: 'Completed?',
      checkbox: { equals: show_completed }
    }
    JSON.generate({
      filter: {
        'and': [ date_filter, completed_filter ]
      }
    })
  end
end
