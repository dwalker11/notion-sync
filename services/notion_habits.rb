require_relative "./notion_service"


DATABASE_ID = 'eedc487d71f145eeb4f2324c07fff0c7'

class NotionHabits < NotionService
  def fetch_all
    post "databases/#{DATABASE_ID}/query"
  end

  def update_value(habit, property, value='')
    patch "pages/#{habit.id}", create_property_values(property, value)
  end
end
