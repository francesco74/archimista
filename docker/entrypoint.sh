#!/bin/sh
set -e

# Un server.pid rimasto da un arresto non pulito impedisce l'avvio di Rails
rm -f /usr/src/app/tmp/pids/server.pid

# Le cartelle scrivibili possono essere volumi vuoti al primo avvio;
# tmp/imports e tmp/exports servono a import ed export (file temporanei)
mkdir -p public/digital_objects public/group_images public/downloads \
         public/imports public/exports tmp/pids tmp/imports tmp/exports log

# L'applicazione gira come utente senza privilegi: un volume con file di root (creati dalle
# versioni precedenti) va sistemato prima, altrimenti upload, report ed export fallirebbero.
for d in public/digital_objects public/group_images public/downloads public/imports public/exports tmp log; do
  if [ ! -w "$d" ]; then
    echo "ERRORE: $(pwd)/$d non è scrivibile dall'utente $(id -u). Assegnare la cartella" \
         "(e il volume montato) a uid/gid 1000: vedi README-TECH.md, 'Container senza root'." >&2
    exit 1
  fi
done

# La 4.0 richiede MySQL 8.4 o successivo: con un database più vecchio il container non parte
bundle exec ruby docker/check-db-version.rb

# DB_MIGRATE=true: applica le migrazioni del database prima di avviare il server
# (usare con una sola replica). Nessun effetto se il database è già aggiornato.
if [ "$DB_MIGRATE" = "true" ]; then
  bundle exec rake db:migrate
fi

exec "$@"
