require Rails.root.join('lib', 'record_history').to_s

ActiveSupport.on_load(:active_record) { include RecordHistory }
