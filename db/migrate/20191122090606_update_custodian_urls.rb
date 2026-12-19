class UpdateCustodianUrls < ActiveRecord::Migration[4.2]
  def up
    change_column :custodian_urls, :note, :text, :limit => 16777215
  end
  def down
    change_column :custodian_urls, :note, :text, :limit => 16777215
  end
end
