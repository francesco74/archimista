class UpdateFscNationalities < ActiveRecord::Migration[4.2]
def up
    change_column :fsc_nationalities, :nationality, :text, :limit => 16777215
  end
  def down
    change_column :fsc_nationalities, :nationality, :text, :limit => 16777215
  end
end
