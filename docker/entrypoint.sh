#!/bin/sh
set -e

# Un server.pid rimasto da un arresto non pulito impedisce l'avvio di Rails
rm -f /usr/src/app/tmp/pids/server.pid

# Le cartelle scrivibili possono essere volumi vuoti al primo avvio
mkdir -p public/digital_objects public/group_images public/downloads \
         public/imports public/exports tmp/pids log

exec "$@"
