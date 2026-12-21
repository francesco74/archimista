#!/bin/sh
# Test automatici di archimista, in Docker, con un MySQL usa e getta.
#
#   docker/run-tests.sh                  # costruisce l'immagine e lancia tutti i test
#   docker/run-tests.sh test/integration/authentication_test.rb   # solo alcuni file
#   IMAGE=archimista-plu:4.0.0 docker/run-tests.sh                # immagine già pronta
#   DB_IMAGE=mysql:8.4 è il default (come in produzione dopo la migrazione)
#
# Il database (archimista_test) vive in un container temporaneo su tmpfs: nessun dato
# reale viene toccato. La cartella test/ è montata, quindi i test si modificano senza rebuild.
set -eu
cd "$(dirname "$0")/.."

IMAGE=${IMAGE:-archimista-plu:test}
DB_IMAGE=${DB_IMAGE:-mysql:8.4}
RUN=archimista-test-$$
DB_PASSWORD=test-$$

if [ "$IMAGE" = "archimista-plu:test" ]; then
  docker build -q -t "$IMAGE" . >/dev/null
fi

cleanup() { docker rm -f "$RUN-db" >/dev/null 2>&1 || true; docker network rm "$RUN" >/dev/null 2>&1 || true; }
trap cleanup EXIT INT TERM

docker network create "$RUN" >/dev/null
# stessi parametri della produzione (misc/k8s/archimista-db-8.4.yaml)
docker run -d --name "$RUN-db" --network "$RUN" --network-alias db --tmpfs /var/lib/mysql \
  --ulimit nofile=262144:262144 \
  -e MYSQL_ROOT_PASSWORD="$DB_PASSWORD" -e MYSQL_INITDB_SKIP_TZINFO=1 "$DB_IMAGE" \
  --sql-mode STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION \
  --character-set-server utf8mb3 --collation-server utf8mb3_unicode_ci >/dev/null

printf 'Attesa del database'
# il primo avvio inizializza i dati con un server temporaneo e poi riavvia MySQL:
# si attende la fine dell'inizializzazione, poi che il server risponda
until docker logs "$RUN-db" 2>&1 | grep -q 'init process done' &&
      docker exec "$RUN-db" mysqladmin ping -h 127.0.0.1 -uroot -p"$DB_PASSWORD" --silent >/dev/null 2>&1; do
  if [ "$(docker inspect -f '{{.State.Running}}' "$RUN-db" 2>/dev/null)" != "true" ]; then
    echo; echo "ERRORE: il database di test si è fermato:" >&2
    docker logs --tail 20 "$RUN-db" >&2
    exit 1
  fi
  printf '.'; sleep 2
done
echo

docker run --rm --network "$RUN" \
  -e RAILS_ENV=test -e DB_HOST=db -e DB_PASSWORD="$DB_PASSWORD" \
  -v "$PWD/test:/usr/src/app/test:ro" \
  ${DOCKER_TEST_ARGS:-} \
  "$IMAGE" sh -c 'bundle exec rake db:create db:schema:load db:seed >/dev/null && bundle exec rails test "$@"' rails-test "$@"
