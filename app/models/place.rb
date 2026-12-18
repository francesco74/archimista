class Place < ActiveRecord::Base
# Upgrade 2.0.0 inizio
=begin
  #named_scope :list, :select => "places.id, places.display_name", :limit => 10
  
  named_scope :list, lambda { |field| { :select => "id, #{field} AS value", :limit => 10 }}

  named_scope :by_qualifier, lambda { |qualifier| { :conditions => "qualifier = '#{qualifier}'" }}

  named_scope :search, lambda { |term, field| {:conditions => "lower(#{field}) LIKE '#{term}%'"}}
=end
  scope :list, ->(field) { select("id, #{field} AS value").limit(10) }

  scope :by_qualifier, ->(qualifier) { where(:qualifier => qualifier.to_s) }

  # field è sempre un nome di colonna fisso scelto nel controller; term viene dall'utente
  scope :search, ->(term, field) { where(["lower(#{connection.quote_column_name(field)}) LIKE ?", "#{term}%"]) }
# Upgrade 2.0.0 fine
  
end

