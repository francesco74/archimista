class AddPublishedToProjects < ActiveRecord::Migration[4.2]
  def change
    add_column :projects, :published, :boolean, default: true
  end
end
