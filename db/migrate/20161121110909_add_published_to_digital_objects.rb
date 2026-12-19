class AddPublishedToDigitalObjects < ActiveRecord::Migration[4.2]
  def change
    add_column :digital_objects, :published, :boolean, default: true
  end
end
