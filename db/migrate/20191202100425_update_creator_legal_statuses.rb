class UpdateCreatorLegalStatuses < ActiveRecord::Migration[4.2]
  def up
    change_column :creator_legal_statuses, :note, :text, :limit => 16777215
  end
  def down
    change_column :creator_legal_statuses, :note, :text, :limit => 16777215
  end
end
