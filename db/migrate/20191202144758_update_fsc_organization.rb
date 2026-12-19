class UpdateFscOrganization < ActiveRecord::Migration[4.2]
def up
    change_column :fsc_organizations, :organization, :text, :limit => 16777215
  end
  def down
    change_column :fsc_organizations, :organization, :text, :limit => 16777215
  end
end
