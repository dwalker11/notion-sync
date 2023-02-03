require './models/task'
require './services/task_service'

describe TaskService do
  describe 'fetch_all' do
    it 'should fetch all tasks from Google' do
      tasks = TaskService.new.fetch_all
      pp tasks.items
      expect(tasks.items).not_to be_empty
    end
  end

  describe 'fetch' do
    data = {
      "object"=>"page",
      "id"=>"d9f3e621-58ea-4631-8ab1-cfbe9444403d",
      "created_time"=>"2023-02-01T08:09:00.000Z",
      "last_edited_time"=>"2023-02-03T05:30:00.000Z",
      "created_by"=>{"object"=>"user", "id"=>"1b585083-279f-40f9-badc-9095f0cb3374"},
      "last_edited_by"=>{"object"=>"user", "id"=>"1b585083-279f-40f9-badc-9095f0cb3374"},
      "cover"=>nil,
      "icon"=>nil,
      "parent"=>{"type"=>"database_id", "database_id"=>"3f29885b-390e-40c4-a383-2557f09bfc10"},
      "archived"=>false,
      "properties"=>
      {"Date Created"=>{"id"=>"'Y6%3C", "type"=>"created_time", "created_time"=>"2023-02-01T08:09:00.000Z"},
       "Project"=>{"id"=>"%3FTUm", "type"=>"relation", "relation"=>[], "has_more"=>false},
       "Due Date"=>{"id"=>"COlk", "type"=>"date", "date"=>{"start"=>"2023-02-03", "end"=>nil, "time_zone"=>nil}},
       "Level"=>{"id"=>"Cg~m", "type"=>"select", "select"=>nil},
       "G Event Id"=>{"id"=>"EI%3EN", "type"=>"rich_text", "rich_text"=>[]},
       "Completed?"=>{"id"=>"GI%3E%3D", "type"=>"formula", "formula"=>{"type"=>"boolean", "boolean"=>false}},
       "G Task Id"=>
      {"id"=>"QJly",
       "type"=>"rich_text",
       "rich_text"=>
      [{"type"=>"text",
        "text"=>{"content"=>"Not_Valid", "link"=>nil},
        "annotations"=>{"bold"=>false, "italic"=>false, "strikethrough"=>false, "underline"=>false, "code"=>false, "color"=>"default"},
        "plain_text"=>"Not_Valid",
        "href"=>nil}]},
        "Sub Actions"=>{"id"=>"VeMC", "type"=>"relation", "relation"=>[], "has_more"=>false},
        "Status"=>{"id"=>"%5EOE%40", "type"=>"select", "select"=>{"id"=>"1", "name"=>"Todo", "color"=>"red"}},
        "Type"=>{"id"=>"_hUT", "type"=>"select", "select"=>nil},
        "Context"=>{"id"=>"iImP", "type"=>"multi_select", "multi_select"=>[]},
        "Overdue"=>{"id"=>"sivP", "type"=>"formula", "formula"=>{"type"=>"boolean", "boolean"=>false}},
        "Main Action"=>{"id"=>"tdEf", "type"=>"relation", "relation"=>[], "has_more"=>false},
        "Age"=>{"id"=>"vJFt", "type"=>"formula", "formula"=>{"type"=>"number", "number"=>1}},
        "Age Group"=>{"id"=>"xgIi", "type"=>"formula", "formula"=>{"type"=>"string", "string"=>"New"}},
        "Name"=>
      {"id"=>"title",
       "type"=>"title",
       "title"=>
      [{"type"=>"text",
        "text"=>{"content"=>"Remove motherboard from pc", "link"=>nil},
        "annotations"=>{"bold"=>false, "italic"=>false, "strikethrough"=>false, "underline"=>false, "code"=>false, "color"=>"default"},
        "plain_text"=>"Remove motherboard from pc",
        "href"=>nil}]}},
        "url"=>"https://www.notion.so/Remove-motherboard-from-pc-d9f3e62158ea46318ab1cfbe9444403d"
    }

    it 'should fail to fetch a task from Google' do
      task = Task.new data
      expect { TaskService.new.fetch task }.to raise_error
    end
  end
end

