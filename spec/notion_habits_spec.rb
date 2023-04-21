require "./services/notion_habits"


describe NotionHabits do
  notion_habits = NotionHabits.new

  describe '.fetch_habits' do
    it 'should fetch a list of habits' do
      habits = notion_habits.fetch_habits
      # pp habits
      expect(habits).not_to be_empty
    end
  end
end
