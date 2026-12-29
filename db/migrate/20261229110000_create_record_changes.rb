# Cronologia delle modifiche alle schede (vedi RecordChange e lib/record_history.rb).
class CreateRecordChanges < ActiveRecord::Migration[8.1]
  def change
    create_table :record_changes, id: :bigint do |t|
      t.string   :item_type, null: false, limit: 40
      t.integer  :item_id, null: false
      t.string   :item_label
      t.string   :part_type, limit: 40
      t.string   :part_label
      t.string   :event, null: false, limit: 20
      t.string   :note
      t.column   :details, "mediumtext"
      t.integer  :user_id
      t.string   :user_name
      t.integer  :group_id
      t.string   :request_id, limit: 40
      t.datetime :created_at, null: false
    end
    add_index :record_changes, [:item_type, :item_id, :id]
    add_index :record_changes, [:group_id, :id]
    add_index :record_changes, :created_at
  end
end
