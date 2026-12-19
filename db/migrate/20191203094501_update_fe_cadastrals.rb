class UpdateFeCadastrals < ActiveRecord::Migration[4.2]
def up
    change_column :fe_cadastrals, :cadastral_municipality, :text, :limit => 16777215
  end
  def down
    change_column :fe_cadastrals, :cadastral_municipality, :text, :limit => 16777215
  end
end
