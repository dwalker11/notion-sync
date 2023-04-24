require_relative "./notion_service"


class NotionHabits < NotionService
  def initialize
    super
    @database_id = 'eedc487d71f145eeb4f2324c07fff0c7'
  end

  def fetch_all
    post "databases/#{@database_id}/query"
  end
end
