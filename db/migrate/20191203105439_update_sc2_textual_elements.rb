class UpdateSc2TextualElements < ActiveRecord::Migration[4.2]
def up
    change_column :sc2_textual_elements, :isri, :text, :limit => 16777215
  end
  def down
    change_column :sc2_textual_elements, :isri, :text, :limit => 16777215
  end
end
