#!/bin/sh
set -e

# Un server.pid rimasto da un arresto non pulito impedisce l'avvio di Rails
rm -f /usr/src/app/tmp/pids/server.pid

# Le cartelle scrivibili possono essere volumi vuoti al primo avvio;
# tmp/imports e tmp/exports servono a import ed export (file temporanei)
mkdir -p public/digital_objects public/group_images public/downloads \
         public/imports public/exports tmp/pids tmp/imports tmp/exports log

# DB_MIGRATE=true: applica le migrazioni del database prima di avviare il server
# (usare con una sola replica). Nessun effetto se il database è già aggiornato.
if [ "$DB_MIGRATE" = "true" ]; then
  bundle exec rake db:migrate
fi

exec "$@"
