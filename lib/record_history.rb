# Registra creazione, modifica ed eliminazione delle schede e delle loro parti (date, altre
# denominazioni, lingue, collegamenti, oggetti digitali...) nella cronologia (RecordChange).
#
# La riga si scrive nella stessa transazione della modifica: se la modifica non va a buon fine
# sparisce anche la riga. Le scritture che non passano dai modelli (update_all, SQL) si registrano
# dove avvengono, con RecordChange.log o RecordChange.log_many.
module RecordHistory
  extend ActiveSupport::Concern

  included do
    after_create  { RecordHistory.record(self, 'create') }
    after_update  { RecordHistory.record(self, 'update') }
    after_destroy { RecordHistory.record(self, 'destroy') }
  end

  ITEMS = %w[Fond Unit Creator Custodian Source Project Heading Anagraphic Editor Institution DocumentForm].freeze

  # Campi gestiti dal programma o che non dicono nulla a chi legge
  IGNORED = %w[id created_at updated_at created_by updated_by position sequence_number ancestry_depth units_count
               root_fond_id trashed_ancestor_id asset_updated_at access_token order_date sort_letter sort_number].freeze
  EVENT_DATES = /\A(start|end)_date_(spec|from|to|valid|format|display)\z/

  class << self
    # Per le importazioni: migliaia di schede in una volta, già descritte dall'importazione stessa
    def pause
      before = Current.history_paused
      Current.history_paused = true
      yield
    ensure
      Current.history_paused = before
    end

    def record(record, event)
      return if Current.history_paused
      items = items_of(record).select { |_, id| id }
      return if items.empty?

      details = details_of(record, event)
      return if event == 'update' && details.empty?

      if ITEMS.include?(record.class.name)
        RecordChange.log(record, event, :details => details)
      else
        items.each { |type, id, linked| RecordChange.log([type, id], event, :details => details, :part => record, :linked => linked) }
      end
    end

    # [[tipo, id], ...] delle schede a cui appartiene un record; vuoto se non riguarda le schede.
    # Un collegamento (RelUnitSource) appartiene a tutte e due: [[tipo, id, l'altra scheda], ...]
    def items_of(record)
      name = record.class.name
      return [[name, record.id]] if ITEMS.include?(name)
      return ITEMS.include?(record.attachable_type) ? [[record.attachable_type, record.attachable_id]] : [] if name == 'DigitalObject'
      return linked_items(record) if name.start_with?('Rel')

      type, key = parts[name]
      return [[type, record[key]]] if type
      parent, key = grandchildren[name]
      return [] unless parent
      [[parts[parent].first, parent.constantize.where(:id => record[key]).pick(parts[parent].last)]]
    end

    # Associazioni di una scheda che contengono le parti di quel tipo ('UnitEvent' => [:events]);
    # per le parti di una parte, quelle della parte che le contiene
    def associations_for(owner, type)
      type = grandchildren[type].first if grandchildren.key?(type)
      owner.reflect_on_all_associations.select { |association| !association.polymorphic? && association.klass.name == type }.map(&:name)
    end

    private

    def linked_items(record)
      ends = record.class.reflect_on_all_associations(:belongs_to).select { |association| ITEMS.include?(association.class_name) }
      return [] unless ends.size == 2
      items = ends.zip(ends.reverse).map do |one, other|
        [one.class_name, record[one.foreign_key], [other.class_name, record[other.foreign_key]]]
      end
      # tra due soggetti produttori il collegamento inverso è un altro record
      ends.map(&:class_name).uniq.size == 1 ? items.first(1) : items
    end

    # { 'UnitEvent' => ['Unit', 'unit_id'], ... } dalle associazioni delle schede
    def parts
      @parts ||= ITEMS.each_with_object({}) do |type, found|
        type.constantize.reflect_on_all_associations.each do |association|
          next unless own_records?(association) && association.options[:as].nil?
          name = association.klass.name
          next if ITEMS.include?(name) || name == 'UnitReorder' || name.start_with?('Rel') || association.foreign_key.to_s != "#{type.underscore}_id"
          found[name] ||= [type, association.foreign_key.to_s]
        end
      end
    end

    # { 'Sc2AttributionReason' => ['Sc2Author', 'sc2_author_id'], ... }
    def grandchildren
      @grandchildren ||= parts.keys.each_with_object({}) do |name, found|
        name.constantize.reflect_on_all_associations.each do |association|
          next unless own_records?(association) && association.options[:as].nil?
          child = association.klass.name
          found[child] ||= [name, association.foreign_key.to_s] unless parts.key?(child) || ITEMS.include?(child)
        end
      end
    end

    def own_records?(association)
      %i[has_many has_one].include?(association.macro) && !association.through_reflection?
    end

    # { campo => [prima, dopo] }
    def details_of(record, event)
      changes = case event
        when 'update'  then record.saved_changes
        when 'create'  then record.attributes.transform_values { |value| [nil, value] }
        when 'destroy' then record.attributes.transform_values { |value| [value, nil] }
      end
      _, key = parts[record.class.name]
      links = record.class.name.start_with?('Rel')
      changes = changes.reject do |name, (old, new)|
        IGNORED.include?(name) || name == key || (links && name.end_with?('_id')) || name.start_with?('legacy_', 'db_source', 'attachable_') || same?(old, new)
      end
      changes = with_readable_dates(record, event, changes) if record.respond_to?(:full_display_date)
      # di una scheda appena creata basta sapere che è stata creata: i valori sono nella scheda
      event == 'create' && ITEMS.include?(record.class.name) ? {} : changes
    end

    def same?(old, new)
      return true if old.blank? && new.blank?
      old.is_a?(String) && new.is_a?(String) && old.gsub("\r\n", "\n").strip == new.gsub("\r\n", "\n").strip
    end

    # "1930 - 1945" al posto dei dodici campi di una data
    def with_readable_dates(record, event, changes)
      dates, others = changes.partition { |name, _| name.match?(EVENT_DATES) }.map(&:to_h)
      return changes if dates.empty?
      new = event == 'destroy' ? nil : record.full_display_date
      old = event == 'create' ? nil : previous(record, event).full_display_date
      old == new ? others : { 'full_display_date' => [old, new] }.merge(others)
    end

    def previous(record, event)
      return record if event == 'destroy'
      record.dup.tap { |copy| copy.assign_attributes(record.saved_changes.except('id').transform_values(&:first)) }
    end
  end
end
