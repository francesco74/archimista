class AddPublishedToCreators < ActiveRecord::Migration[4.2]
  def change
    add_column :creators, :published, :boolean, default: true
  end
end
