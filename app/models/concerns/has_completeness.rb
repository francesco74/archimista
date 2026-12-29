# Stato di completezza di una scheda, per organizzare il lavoro: bozza, da rivedere, completa;
# vuoto = non indicato. Si vede solo in Archimista e non dipende dalla pubblicazione.
module HasCompleteness
  extend ActiveSupport::Concern

  STATES = %w[draft review complete].freeze
  NONE   = 'none'.freeze # nei filtri: schede senza stato

  included do
    normalizes :completeness, :with => ->(value) { value.presence }
    validates :completeness, :inclusion => { :in => STATES }, :allow_nil => true

    # filtro degli elenchi e della ricerca; un valore sconosciuto non filtra
    scope :with_completeness, ->(state) {
      if STATES.include?(state) then where(:completeness => state)
      elsif state == NONE then where(:completeness => nil)
      end
    }
  end

  # Non esce nei file di scambio (AEF): la 3.1.1 rifiuterebbe un campo che non conosce
  def serializable_hash(options = nil)
    super.except('completeness')
  end
end
