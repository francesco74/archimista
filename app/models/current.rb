# Dati della richiesta in corso; Rails li azzera alla fine di ogni richiesta.
class Current < ActiveSupport::CurrentAttributes
  attribute :user, :request_id, :history_paused, :history_owners
end
