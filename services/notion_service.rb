require "date"
require "faraday"
require "json"


DATABASE_ID = '3f29885b390e40c4a3832557f09bfc10'

NOTION_TASK_PROPERTIES = {
  event: 'G Event Id',
  task: 'G Task Id'
}

DEFAULT_HEADERS = {
  Authorization: "Bearer #{ENV['NOTION_TOKEN']}",
  'Content-Type': 'application/json',
  'Notion-Version': '2021-08-16'
}.freeze

class NotionService
  def fetch_tasks(date=DateTime.now)
    post "databases/#{DATABASE_ID}/query", create_filter(date)
  end

  def update_value(task, property, value='')
    patch "pages/#{task.id}", create_property_values(property, value)
  end

  def update_selection(task, property, value='')
    patch "pages/#{task.id}", update_select_value(property, value)
  end

  private

  def create_filter(date)
    date_filter = {
      property: 'Due Date',
      date: { equals: date.strftime('%F') }
    }
    completed_filter = {
      property: 'Completed?',
      checkbox: { does_not_equal: true }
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

  def post(path, payload)
    response = Faraday.post(
      "https://api.notion.com/v1/#{path}",
      payload,
      DEFAULT_HEADERS
    )
    data = JSON.parse(response.body)
    data['results']
  end

  def patch(path, payload)
    response = Faraday.patch(
      "https://api.notion.com/v1/#{path}",
      payload,
      DEFAULT_HEADERS
    )
    data = JSON.parse(response.body)
    data['results']
  end
end
