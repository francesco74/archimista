class AddPublishedToCustodians < ActiveRecord::Migration[4.2]
  def change
    add_column :custodians, :published, :boolean, default: true
  end
end
