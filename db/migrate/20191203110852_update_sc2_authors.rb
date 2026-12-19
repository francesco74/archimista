class UpdateSc2Authors < ActiveRecord::Migration[4.2]
def up
    change_column :sc2_authors, :autn, :text, :limit => 16777215
  end
  def down
    change_column :sc2_authors, :autn, :text, :limit => 16777215
  end
end
