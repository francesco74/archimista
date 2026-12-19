class UpdateUnitUrls < ActiveRecord::Migration[4.2]
def up
    change_column :unit_urls, :url, :text, :limit => 65535
    change_column :unit_urls, :note, :text, :limit => 16777215
  end
  def down
    change_column :unit_urls, :url, :text, :limit => 65535
    change_column :unit_urls, :note, :text, :limit => 16777215
  end
end
