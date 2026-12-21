# Archimista - immagine riproducibile (4.0)
#
# Debian 13 "trixie", Ruby 3.4, Bundler 2.6, Rails 8.1.
# Le versioni delle gemme sono bloccate dal Gemfile.lock.
#
# Build:  docker build -t <registry>/archimista-plu:<versione> .

# Debian 13 (aggiornamenti di sicurezza fino al 2028, LTS fino al 2030): la 12 ha solo il
# supporto LTS da giugno 2026, che non copre tutti i pacchetti (ad es. Chromium).
FROM ruby:3.4.13-trixie

# - shared-mime-info: richiesto dalla gemma mimemagic (paperclip)
# Gli asset (solo .js e .css, nessun preprocessore) sono serviti da Sprockets a runtime:
# non serve un runtime JavaScript (nodejs).
# - chromium: genera i report PDF (headless, pilotato dalla gemma ferrum; vedi
#   app/services/pdf_renderer.rb). Pacchetto Debian: riceve gli aggiornamenti di
#   sicurezza dal repository trixie-security, basta ricostruire l'immagine.
# - qpdf: unisce i PDF dei report molto grandi, stampati a pezzi (vedi pdf_renderer.rb)
# - fonts-freefont-ttf, fontconfig: caratteri dei report (gli stessi usati in precedenza)
# - tini: processo iniziale del container; raccoglie i processi di Chromium terminati
#   (altrimenti restano "zombie" sotto Rails) e inoltra i segnali all'applicazione
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      shared-mime-info \
      chromium \
      qpdf \
      fontconfig fonts-freefont-ttf \
      tini \
 && rm -rf /var/lib/apt/lists/*

# Utente senza privilegi che esegue l'applicazione (uid/gid 1000). Il codice resta di root
# e non è modificabile dall'applicazione; sono scrivibili solo le cartelle dei dati.
RUN groupadd --gid 1000 app \
 && useradd --uid 1000 --gid app --create-home --shell /usr/sbin/nologin app

WORKDIR /usr/src/app

# Prima solo Gemfile/Gemfile.lock: lo strato delle gemme resta in cache
# finché non cambiano le dipendenze. BUNDLE_FROZEN fa fallire la build se
# Gemfile e Gemfile.lock non sono allineati invece di risolvere versioni nuove.
ENV BUNDLE_FROZEN=true \
    BUNDLE_WITHOUT=development:test
COPY Gemfile Gemfile.lock ./
RUN gem install bundler -v "$(tail -1 Gemfile.lock | tr -d ' ')" -N \
 && bundle install --jobs 4 --retry 3 \
 && rm -rf /usr/local/bundle/cache/*.gem

COPY . .
COPY docker/database.yml config/database.yml
# ImageMagick (già nell'immagine base, usato da Paperclip per le miniature):
# niente formati che leggono file, eseguono comandi o scaricano URL
COPY docker/imagemagick-policy.xml /etc/ImageMagick-6/policy.xml
COPY docker/entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Cartelle scritte dall'applicazione. I volumi nuovi ereditano questi proprietari; i volumi
# creati dalle versioni precedenti (file di root) vanno sistemati una volta: vedi README-TECH.md
RUN mkdir -p public/digital_objects public/group_images public/downloads public/imports \
             public/exports tmp/pids tmp/cache tmp/imports tmp/exports log \
 && chown -R app:app public/digital_objects public/group_images public/downloads \
                     public/imports public/exports tmp log

USER 1000:1000

ENV RAILS_ENV=production

EXPOSE 3000
ENTRYPOINT ["/usr/bin/tini", "--", "docker-entrypoint.sh"]
CMD ["bundle", "exec", "rails", "server", "-p", "3000", "-b", "0.0.0.0"]
