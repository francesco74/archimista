class UpdateFondOwners < ActiveRecord::Migration[4.2]
  def up
    change_column :fond_owners, :owner, :text, :limit => 16777215
  end
  def down
    change_column :fond_owners, :owner, :text, :limit => 16777215
  end
end
