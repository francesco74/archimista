class AddPublishedToUnits < ActiveRecord::Migration[4.2]
  def change
    add_column :units, :published, :boolean, default: true
  end
end
