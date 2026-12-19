class AddPublishedToFonds < ActiveRecord::Migration[4.2]
  def change
    add_column :fonds, :published, :boolean, default: true
  end
end
