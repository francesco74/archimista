class Place < ActiveRecord::Base
  scope :list, ->(field) { select("id, #{field} AS value").limit(10) }

  scope :by_qualifier, ->(qualifier) { where(:qualifier => qualifier.to_s) }

  # field è sempre un nome di colonna fisso scelto nel controller; term viene dall'utente
  scope :search, ->(term, field) { where(["lower(#{connection.quote_column_name(field)}) LIKE ?", "#{term}%"]) }
  
end

