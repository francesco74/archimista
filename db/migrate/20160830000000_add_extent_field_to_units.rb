class AddExtentFieldToUnits < ActiveRecord::Migration[4.2]
  def self.up
    add_column :units, :extent, :text
  end

  def self.down
    remove_column :units, :extent
  end
end
