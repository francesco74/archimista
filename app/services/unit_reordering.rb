# Riordino delle unità di un complesso (finestra "Riordina unità"): anteprima e applicazione.
#
# L'anteprima esegue il riordino vero in una transazione che poi annulla: mostra quindi
# esattamente il risultato che si otterrà.
class UnitReordering
  Preview = Struct.new(:total, :moved_count, :rows, :shown_all)
  PREVIEW_ROWS = 300

  # fond: complesso da cui si è aperta la finestra; attributes: campi scelti, in ordine;
  # unit_ids: le unità di ogni complesso da riordinare ([[id, ...], ...])
  def initialize(fond, attributes, unit_ids)
    @fond = fond
    @attributes = attributes
    @groups = unit_ids.reject(&:empty?)
  end

  # :ok, :unchanged (le unità erano già in quest'ordine) o :failed
  def apply(user, description)
    outcome = :failed
    Unit.transaction do
      before = UnitReorder.snapshot_of(@groups.flatten)
      raise ActiveRecord::Rollback unless reorder
      outcome = before == UnitReorder.snapshot_of(@groups.flatten) ? :unchanged : :ok
      if outcome == :ok
        UnitReorder.record!(@fond, user, description, before)
        RecordChange.log(@fond, 'reorder', :note => description)
      end
    end
    outcome
  end

  # nil se il riordino non è possibile
  def preview
    result = nil
    Unit.transaction(:requires_new => true) do
      before = numbered_ids
      if reorder
        after = numbered_ids
        moved = self.class.moved_ids(before, after)
        result = Preview.new(after.size, moved.size, nil, after.size <= PREVIEW_ROWS)
        result.rows = rows(before, after, moved, result.shown_all)
      end
      raise ActiveRecord::Rollback
    end
    result
  end

  # Le unità spostate davvero: togliendole, le altre restano nello stesso ordine di prima. Portare
  # una sola unità in cima cambia il numero di tutte, ma ne sposta una.
  def self.moved_ids(before, after)
    place = before.each_with_index.to_h
    tails = []      # tails[n]: indice in after dell'ultimo elemento della sequenza crescente lunga n+1
    previous = {}
    after.each_with_index do |id, i|
      n = tails.bsearch_index { |j| place[after[j]] >= place[id] } || tails.size
      previous[i] = n.zero? ? nil : tails[n - 1]
      tails[n] = i
    end
    kept = Set.new
    i = tails.last
    while i
      kept << after[i]
      i = previous[i]
    end
    after.reject { |id| kept.include?(id) }.to_set
  end

  private

  def reorder
    root = @fond.root
    @groups.all? do |ids|
      options = Unit.build_order_options(@attributes, ids)
      options && options[:order].present? &&
        root.rebuild_external_sequence_by(options[:order], { :joins => options[:joins], :conditions => options[:conditions] }, ids.join(","))
    end
  end

  # le unità nel cestino non hanno numero e nell'elenco non si vedono
  def numbered_ids
    Unit.where(:id => @groups.flatten).where.not(:sequence_number => nil).order(:sequence_number, :id).pluck(:id)
  end

  def rows(before, after, moved, all)
    old_place = before.each_with_index.to_h
    shown = after.each_with_index.select { |id, _| all || moved.include?(id) }.first(PREVIEW_ROWS)
    units = Unit.where(:id => shown.map(&:first)).select(:id, :title, :reference_number, :ancestry_depth).index_by(&:id)
    shown.map { |id, i| { :unit => units[id], :place => i + 1, :old_place => old_place[id] + 1, :moved => moved.include?(id) } }
  end
end
