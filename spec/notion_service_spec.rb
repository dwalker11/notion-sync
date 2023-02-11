require './services/notion_service'


describe NotionService do
  notion_service = NotionService.new

  describe 'fetch_task' do
    it 'should not fetch task' do
      task = notion_service.fetch_task('Invalid Title').first
      pp task
      expect(task).to be_nil
    end

    it 'should fetch task' do
      task = notion_service.fetch_task('Do taxes').first
      pp task
      expect(task).not_to be_nil
    end
  end

  describe 'fetch_todays_tasks' do
    it 'should fetch todays tasks' do
      tasks = notion_service.fetch_scheduled_tasks
      pp tasks
      expect(tasks).not_to be_empty
    end
  end
end

