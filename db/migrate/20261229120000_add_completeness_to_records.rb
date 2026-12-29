# Stato di completezza delle schede (vedi HasCompleteness): vuoto = non indicato.
class AddCompletenessToRecords < ActiveRecord::Migration[8.1]
  def change
    %i[fonds units creators custodians sources projects institutions document_forms].each do |table|
      add_column table, :completeness, :string, :limit => 20
    end
  end
end
