require "date"
require "./services/notion_service"


describe NotionService do
  notion_service = NotionService.new

  describe '.fetch_task' do
    it 'should be nil' do
      task = notion_service.fetch_task('Invalid Title').first
      # pp task
      expect(task).to be_nil
    end

    it 'should fetch a task' do
      task = notion_service.fetch_task('Do taxes').first
      # pp task
      expect(task).not_to be_nil
    end
  end

  describe '.fetch_scheduled_tasks' do
    it "should fetch today's scheduled tasks" do
      tasks = notion_service.fetch_scheduled_tasks
      # pp tasks
      expect(tasks).not_to be_empty
    end

    it "should fetch scheduled tasks for a specific date" do
      date  = DateTime.parse("2023-02-27")
      tasks = notion_service.fetch_scheduled_tasks(date: date)
      # pp tasks
      expect(tasks).not_to be_empty
    end
  end
end

