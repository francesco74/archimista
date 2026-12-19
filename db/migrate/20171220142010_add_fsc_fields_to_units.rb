class AddFscFieldsToUnits < ActiveRecord::Migration[4.2]
  def change
    add_column :units, :fsc_name, :string
    add_column :units, :fsc_surname, :string
  end
end
