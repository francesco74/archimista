# Sostituisce la gem sneaky-save 0.1.3 (non mantenuta, incompatibile con Rails >= 5):
# salva un record con INSERT/UPDATE diretti, senza callback né validazioni.
# Comportamento uguale alla gem: niente timestamp automatici, nessun reset dei "changes".
module SneakySave
  # @return [true, false]
  def sneaky_save
    sneaky_save!
  rescue ActiveRecord::StatementInvalid
    false
  end

  # @raise [ActiveRecord::StatementInvalid] se il salvataggio fallisce
  def sneaky_save!
    new_record? ? sneaky_create : sneaky_update
  end

  def sneaky_create
    values = attribute_names.each_with_object({}) do |name, h|
      h[name] = _read_attribute(name)
    end
    pk = self.class.primary_key
    values.delete(pk) if pk && values[pk].nil?

    # API pubblica (prima _insert_record, privato, con firma diversa a ogni versione di Rails).
    # insert! solleva un'eccezione sui duplicati come l'INSERT diretto; record_timestamps: false
    # lascia created_at/updated_at come sono nel record.
    self.class.insert!(values, returning: false, record_timestamps: false)
    @new_record = false
    if pk && self.id.nil?
      # MySQL non ha RETURNING: id generato dall'ultimo INSERT su questa connessione
      self.id = self.class.connection.select_value("SELECT LAST_INSERT_ID()")
    end
    true
  end

  def sneaky_update
    return true if changes.empty?

    pk = self.class.primary_key
    original_id = changed_attributes.key?(pk) ? changes[pk].first : send(pk)
    fields = changes.keys.each_with_object({}) do |field, h|
      h[field] = read_attribute(field)
    end
    !self.class.unscoped.where(pk => original_id).update_all(fields).zero?
  end
end

ActiveSupport.on_load(:active_record) { include SneakySave }
