require "date"
require "faraday"
require "json"
require "google/cloud/logging"
require "google/cloud/secret_manager"


PROJECT_ID  = '781899185754'

DATABASE_ID = '3f29885b390e40c4a3832557f09bfc10'

NOTION_TASK_PROPERTIES = {
  task: 'G Task Id',
  event: 'G Event Id',
}

class NotionService
  def initialize
    client    = Google::Cloud::SecretManager.secret_manager_service
    secret_id = "projects/#{PROJECT_ID}/secrets/NOTION_TOKEN/versions/latest"
    request   = Google::Cloud::SecretManager::V1::AccessSecretVersionRequest.new(name: secret_id)
    response  = client.access_secret_version(request)

    @notion_secret = response.payload.data
  end

  def fetch_task(name)
    post "databases/#{DATABASE_ID}/query", filter_by_name(name)
  end

  def fetch_scheduled_tasks(date: DateTime.now, show_completed: false)
    post "databases/#{DATABASE_ID}/query", filter_scheduled_tasks(date, show_completed)
  end

  def update_value(task, property, value='')
    patch "pages/#{task.id}", create_property_values(property, value)
  end

  def update_selection(task, property, value='')
    patch "pages/#{task.id}", update_select_value(property, value)
  end

  private

  def filter_by_name(name)
    completed_filter = {
      property: 'Name',
      title: { equals: name }
    }
    JSON.generate({
      filter: completed_filter
    })
  end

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

  def create_property_values(property, value)
    data = {}
    data[property] = {
      rich_text: [
        { type: 'text', text: { content: value } }
      ]
    }
    JSON.generate({ properties: data })
  end

  def update_select_value(property, value)
    data = {}
    data[property] = {
      select: {
        name: value
      }
    }
    JSON.generate({ properties: data })
  end

  def default_headers
    {
      'Authorization': "Bearer #{@notion_secret}",
      'Content-Type': 'application/json',
      'Notion-Version': '2021-08-16'
    }
  end

  def post(path, payload)
    response = Faraday.post(
      "https://api.notion.com/v1/#{path}",
      payload,
      default_headers
    )
    data = JSON.parse(response.body)
    data['results']
  end

  def patch(path, payload)
    response = Faraday.patch(
      "https://api.notion.com/v1/#{path}",
      payload,
      default_headers
    )
    data = JSON.parse(response.body)
    data['results']
  end
end
