class UpdateFondEditors < ActiveRecord::Migration[4.2]
  def up
    change_column :fond_editors, :name, :text, :limit => 16777215
    change_column :fond_editors, :qualifier, :text, :limit => 16777215
  end
  def down
    change_column :fond_editors, :name, :text, :limit => 16777215
    change_column :fond_editors, :qualifier, :text, :limit => 16777215
  end
end
