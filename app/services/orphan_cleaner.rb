# Righe rimaste nel database dopo la cancellazione delle loro unità (schede speciali, lingue,
# compilatori, collegamenti alle voci d'indice...). Usato da rake repair:orphans.
class OrphanCleaner
  BATCH = 1000

  # { modello => numero di righe }, solo i modelli che ne hanno
  def counts
    scopes.map { |model, scope| [model, scope.count] }.reject { |_, n| n.zero? }.to_h
  end

  def digital_objects
    DigitalObject.where(attachable_type: 'Unit').where.not(attachable_id: nil).
      where("NOT EXISTS (SELECT 1 FROM units WHERE units.id = digital_objects.attachable_id)")
  end

  # Cancella tutto o niente. Gli oggetti digitali hanno un file: solo su richiesta.
  def clean(include_digital_objects: false)
    deleted = Hash.new(0)
    ActiveRecord::Base.transaction do
      scopes.each do |model, scope|
        scope.pluck(:id).each_slice(BATCH) { |ids| deleted[model] += model.where(id: ids).delete_all }
      end
      deleted[DigitalObject] = digital_objects.destroy_all.size if include_digital_objects
    end
    deleted.reject { |_, n| n.zero? }
  end

  private

  # Prima le righe di secondo livello: si riconoscono dal genitore, che va cancellato dopo.
  def scopes
    parents = Unit.dependent_models
    second_level = parents.flat_map do |parent|
      Unit.grandchild_models(parent).map do |child, key|
        [child, child.where.not(key => nil).where(
          "NOT EXISTS (SELECT 1 FROM #{parent.quoted_table_name} p JOIN units ON units.id = p.unit_id " \
          "WHERE p.id = #{child.quoted_table_name}.#{key})"
        )]
      end
    end
    second_level + parents.map do |model|
      [model, model.where.not(unit_id: nil).
        where("NOT EXISTS (SELECT 1 FROM units WHERE units.id = #{model.quoted_table_name}.unit_id)")]
    end
  end
end
