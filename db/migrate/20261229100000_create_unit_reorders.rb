# Ordine delle unità prima di ogni riordino, per poterlo annullare (vedi UnitReorder).
class CreateUnitReorders < ActiveRecord::Migration[8.1]
  def change
    create_table :unit_reorders, id: :integer do |t|
      t.integer  :root_fond_id, null: false
      t.integer  :fond_id, null: false
      t.integer  :user_id
      t.string   :description
      t.integer  :units_count, null: false, default: 0
      t.column   :snapshot, "mediumtext"
      t.datetime :undone_at
      t.datetime :created_at, null: false
    end
    add_index :unit_reorders, [:root_fond_id, :id]
  end
end
