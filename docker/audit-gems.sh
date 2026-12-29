#!/bin/sh
# Confronta Gemfile.lock con l'elenco pubblico delle vulnerabilità (ruby-advisory-db).
# Esce con errore se una libreria va aggiornata.
set -eu
cd "$(dirname "$0")/.."
docker run --rm -v "$PWD/Gemfile.lock:/audit/Gemfile.lock:ro" -v "$PWD/Gemfile:/audit/Gemfile:ro" -w /audit ruby:3.4-slim-trixie sh -c '
  apt-get update -qq && apt-get install -y -qq --no-install-recommends git ca-certificates >/dev/null 2>&1
  gem install -N --silent bundler-audit && bundle-audit check --update'
