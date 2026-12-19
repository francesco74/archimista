class AddFileTypeToUnits < ActiveRecord::Migration[4.2]
  def change
    add_column :units, :file_type, :string
  end
end
