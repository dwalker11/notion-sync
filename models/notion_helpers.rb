module NotionHelpers
  def extract_id(data)
    data['id']
  end

  def extract_title(data, prop='Name')
    d = data['properties'][prop]['title']
    return d[0]['plain_text'] unless d.empty?
    ''
  end

  def extract_text(data, prop)
    d = data['properties'][prop]['rich_text']
    return d[0]['text']['content'] unless d.empty?
    ''
  end

  def extract_status(data, prop='Status')
    d = data['properties'][prop]['status']
    return d['name'] unless d.empty?
    ''
  end

  def extract_selection(data, prop)
    d = data['properties'][prop]['select']
    return d['name'] unless d.empty?
    ''
  end

  def extract_date(data, prop)
    data['properties'][prop]['date']
  end

  def extract_active_status(data)
    data['properties']['active?']['formula']['boolean']
  end

  def extract_g_event_id(data)
    extract_text(data, 'G Event Id')
  end

  def extract_g_task_id(data)
   extract_text(data, 'G Task Id')
  end
end