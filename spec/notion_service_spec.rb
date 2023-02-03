require './services/notion_service'

describe NotionService do
  describe 'fetch_tasks' do
    it 'should fetch all tasks' do
      tasks = NotionService.new.fetch_tasks
      task = tasks[0]
      pp task
      expect(task).not_to be_nil
    end
  end
end

