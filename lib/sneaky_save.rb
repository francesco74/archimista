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

    new_id = self.class._insert_record(values)
    @new_record = false
    !!(self.id ||= new_id)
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
