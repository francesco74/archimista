# Un riordino di unità che si può annullare: conserva posizione e numero di ogni unità prima
# del riordino. Si annulla dall'ultimo all'indietro, come "Annulla" in un editor di testi;
# per ogni complesso di primo livello restano gli ultimi KEEP.
class UnitReorder < ActiveRecord::Base
  KEEP = 10
  COLUMNS = %i[id fond_id ancestry position sequence_number].freeze

  belongs_to :fond
  belongs_to :user

  serialize :snapshot, :coder => JSON

  # L'ultimo riordino ancora annullabile del complesso di primo livello
  def self.last_undoable(root_fond_id)
    where(:root_fond_id => root_fond_id, :undone_at => nil).select(column_names - ["snapshot"]).order(:id => :desc).first
  end

  def self.snapshot_of(unit_ids)
    Unit.where(:id => unit_ids).order(:id).pluck(*COLUMNS)
  end

  def self.record!(fond, user, description, snapshot)
    root_id = fond.root_id
    create!(:root_fond_id => root_id, :fond_id => fond.id, :user_id => user&.id, :snapshot => snapshot,
            :description => description.to_s[0, 255], :units_count => snapshot.size)
    old = where(:root_fond_id => root_id).order(:id => :desc).offset(KEEP).limit(1000).pluck(:id)
    where(:id => old).delete_all if old.any?
  end

  # Rimette le unità nell'ordine precedente. Se nel frattempo nulla è cambiato (unità aggiunte,
  # tolte o spostate) tornano esattamente le stesse posizioni e gli stessi numeri; altrimenti si
  # ricostruisce l'ordine di prima e le unità nuove vanno in fondo al loro livello.
  def undo!
    transaction do
      unchanged? ? restore_exactly : restore_order
      update_columns(:undone_at => Time.current)
      RecordChange.log(fond, 'reorder', :note => "Annullato: #{description}") if fond
    end
    true
  end

  private

  def unchanged?
    current = self.class.snapshot_of(snapshot.map(&:first))
    current.map { |row| row.first(3) } == snapshot.map { |row| row.first(3) } &&
      current.map(&:last).sort_by(&:to_i) == snapshot.map(&:last).sort_by(&:to_i) &&
      Unit.where(:fond_id => snapshot.map(&:second).uniq).count == snapshot.size
  end

  def restore_exactly
    rows = snapshot.map { |id, _, _, position, number| [id, position, number] }
    self.class.connection.execute(<<~SQL.squish)
      UPDATE units INNER JOIN (VALUES #{sql_rows(rows)}) AS old (unit_id, position, sequence_number) ON units.id = old.unit_id
      SET units.position = old.position, units.sequence_number = old.sequence_number
    SQL
  end

  def restore_order
    joins = "LEFT OUTER JOIN (VALUES #{sql_rows(snapshot.map { |row| [row[0], row[3]] })}) AS old (unit_id, place) ON units.id = old.unit_id"
    Fond.where(:id => snapshot.map(&:second).uniq).order(:id).each do |fond|
      ids = Unit.where(:fond_id => fond.id).order(:id).pluck(:id)
      next if ids.empty?
      fond.root.rebuild_external_sequence_by("CASE WHEN old.place IS NULL THEN 1 ELSE 0 END, old.place, units.position",
                                        { :joins => joins }, ids.join(","))
    end
  end

  def sql_rows(rows)
    rows.map { |row| "ROW(#{row.map { |value| value.nil? ? 'NULL' : value.to_i }.join(',')})" }.join(",")
  end
end
