require "date"
require "faraday"
require "json"
require "google/cloud/secret_manager"


PROJECT_ID  = '781899185754'

class NotionService
  def initialize
    client    = Google::Cloud::SecretManager.secret_manager_service
    secret_id = "projects/#{PROJECT_ID}/secrets/NOTION_TOKEN/versions/latest"
    request   = Google::Cloud::SecretManager::V1::AccessSecretVersionRequest.new(name: secret_id)
    response  = client.access_secret_version(request)

    @notion_secret = response.payload.data
  end

  private

  def filter_by_name(name)
    name_filter = {
      property: 'Name',
      title: { equals: name }
    }
    JSON.generate({
      filter: name_filter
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

  def post(path, payload="")
    response = Faraday.post(
      "https://api.notion.com/v1/#{path}",
      payload,
      default_headers
    )
    data = JSON.parse(response.body)
    data['results']
  end

  def patch(path, payload="")
    response = Faraday.patch(
      "https://api.notion.com/v1/#{path}",
      payload,
      default_headers
    )
    data = JSON.parse(response.body)
    data['results']
  end
end
