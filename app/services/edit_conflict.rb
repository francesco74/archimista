# Due persone aprono la stessa scheda, la prima salva, la seconda salva dopo: senza controllo le
# modifiche della prima sparivano, perché ogni form invia tutti i campi, anche quelli non toccati.
#
# Il form porta con sé l'ultima voce della cronologia (RecordChange) al momento dell'apertura; al
# salvataggio si guarda che cosa hanno modificato gli altri da allora:
# - campi che chi salva non ha toccato: restano quelli degli altri, senza chiedere nulla (kept);
# - campi modificati da tutti e due con valori diversi: decide chi salva (fields, parts).
class EditConflict
  Field = Struct.new(:name, :key, :mine, :theirs)
  Part  = Struct.new(:type, :key)

  # Eventi che cambiano i dati della scheda (non riordini, pubblicazioni...: hanno voci proprie sui campi)
  EVENTS = %w[create update destroy].freeze

  attr_reader :record, :changes, :fields, :parts, :kept

  def self.version_of(record)
    RecordChange.where(:item_type => record.class.name, :item_id => record.id).maximum(:id) || 0
  end

  # attributes: i parametri della scheda (params[:unit]); si modificano con merge!
  def initialize(record, attributes, version, user)
    @record, @attributes = record, attributes
    @changes = RecordChange.where(:item_type => record.class.name, :item_id => record.id, :event => EVENTS).
      where("record_changes.id > ?", version).where("user_id IS NULL OR user_id <> ?", user.id).order(:id).to_a
    compare_fields
    compare_parts
  end

  def any?
    fields.any? || parts.any?
  end

  # "Rossi", "Rossi e Bianchi"
  def authors
    names = User.where(:id => changes.map(&:user_id).uniq).to_h { |user| [user.id, user.full_name.presence || user.username] }
    changes.map { |change| names[change.user_id] || change.user_name || "una procedura automatica" }.uniq.to_sentence(:locale => :it)
  end

  def last_change_at
    changes.last&.created_at
  end

  # Lascia com'è adesso il campo o il gruppo di righe indicato, qualunque cosa dicano i parametri
  def self.keep_current(record, attributes, key)
    return unless attributes.key?(key)
    if key.end_with?('_attributes')
      attributes.delete(key)
    elsif key == 'parent_id'
      attributes[key] = record.parent_id
    elsif record.has_attribute?(key)
      attributes[key] = record[key]
    end
  end

  # Prepara i parametri al salvataggio: i campi non toccati restano com'erano e le righe che nel
  # frattempo sono state tolte da altri non si inviano (il salvataggio darebbe errore)
  def merge!
    kept.each { |field| self.class.keep_current(record, @attributes, field.key) }
    drop_missing(record, @attributes)
  end

  private

  def compare_fields
    @fields, @kept = [], []
    before_values.each do |name, before|
      key = name == 'ancestry' ? 'parent_id' : name
      next unless @attributes.key?(key) && record.has_attribute?(name)
      mine, original, theirs = [@attributes[key], before, record[name]].map.with_index do |value, i|
        value = value.to_s.split('/').last if name == 'ancestry' && i.positive?
        comparable(name, value)
      end
      next if theirs == original
      # anche se il valore è lo stesso il campo si toglie dai parametri: è già a posto
      (mine == theirs || mine == original ? @kept : @fields) << Field.new(name, key, @attributes[key], record[name])
    end
  end

  # { campo => valore prima della prima modifica degli altri }
  def before_values
    changes.select { |change| change.part_type.nil? }.each_with_object({}) do |change, found|
      (change.details || {}).each { |name, (before, _)| found[name] = before unless found.key?(name) }
    end
  end

  def comparable(name, value)
    return value.to_s if name == 'ancestry'
    value = record.class.type_for_attribute(name).cast(value)
    value.is_a?(String) ? value.gsub("\r\n", "\n").strip.presence : value
  end

  # Date, nomi, lingue, collegamenti...: ogni gruppo di righe si sceglie intero. Le righe aggiunte
  # dagli altri restano comunque, perché il form non le conosce.
  def compare_parts
    @parts = changes.filter_map(&:part_type).uniq.flat_map do |type|
      RecordHistory.associations_for(record.class, type).filter_map do |name|
        rows = @attributes["#{name}_attributes"]
        Part.new(type, "#{name}_attributes") if rows.present? && edits_existing_rows?(name, rows)
      end
    end.uniq(&:key)
  end

  def edits_existing_rows?(name, rows)
    current = Array(record.public_send(name)).index_by { |row| row.id.to_s }
    rows_of(rows).any? do |row|
      existing = current[row['id'].to_s]
      existing && (row['_destroy'].to_s.match?(/\A(1|true)\z/) || changes?(existing, row))
    end
  end

  def changes?(existing, row)
    copy = existing.class.find(existing.id)
    copy.assign_attributes(row.to_unsafe_h.except('id', '_destroy').reject { |key, _| key.end_with?('_attributes') })
    copy.changes.any? { |_, (before, after)| !(before.blank? && after.blank?) } || row.keys.any? { |key| key.to_s.end_with?('_attributes') }
  rescue StandardError
    true # nel dubbio si chiede
  end

  # { "0" => {...}, "1" => {...} }, [{...}] oppure un solo {...} (has_one)
  def rows_of(rows)
    return rows.to_a.grep(ActionController::Parameters) if rows.is_a?(Array)
    values = rows.values
    values.any? && values.all?(ActionController::Parameters) ? values : [rows]
  end

  # Una riga tolta da un altro: il form la invia ancora con il suo id e il salvataggio darebbe errore
  def drop_missing(owner, attributes)
    attributes.keys.grep(/_attributes\z/).each do |key|
      reflection = owner.class.reflect_on_association(key.delete_suffix('_attributes'))
      rows = attributes[key]
      next unless reflection && rows.respond_to?(:keys)
      if rows_of(rows) == [rows]
        attributes.delete(key) if missing?(owner, reflection, rows)
      else
        rows.keys.each do |index|
          if missing?(owner, reflection, rows[index])
            rows.delete(index)
          elsif rows[index]['id'].present? && (child = reflection.klass.find_by(:id => rows[index]['id']))
            drop_missing(child, rows[index])
          end
        end
      end
    end
  end

  def missing?(owner, reflection, row)
    return false if row['id'].blank?
    Array(owner.public_send(reflection.name)).none? { |existing| existing.id.to_s == row['id'].to_s }
  end
end
