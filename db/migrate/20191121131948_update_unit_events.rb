class UpdateUnitEvents < ActiveRecord::Migration[4.2]
  def up
    change_column :unit_events, :note, :text, :limit => 16777215
  end
  def down
    change_column :unit_events, :note, :text, :limit => 16777215
  end
end
