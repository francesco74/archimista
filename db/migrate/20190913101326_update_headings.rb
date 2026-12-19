class UpdateHeadings < ActiveRecord::Migration[4.2]
  def up
    change_column :headings, :qualifier, :text, :limit => 16777215
  end
  def down
    change_column :headings, :qualifier, :text, :limit => 16777215
  end
end
