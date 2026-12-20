# Archimista - immagine riproducibile (4.1)
#
# Debian 12 "bookworm", Ruby 3.4, Bundler 2.6, Rails 6.1.
# Le versioni delle gemme sono bloccate dal Gemfile.lock.
#
# Build:  docker build -t <registry>/archimista-plu:<versione> .

# Debian 12 è supportata (aggiornamenti di sicurezza fino a giugno 2026, LTS fino a giugno 2028):
# si usano i repository standard dell'immagine.
FROM ruby:3.4.13-bookworm

# - shared-mime-info: richiesto dalla gemma mimemagic (paperclip)
# - font e librerie X: richiesti da wkhtmltopdf per i report PDF
# - nodejs: runtime JavaScript per execjs (coffee-script, uglifier);
#   gli asset vengono compilati a runtime (config.assets.compile non è disattivato)
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      nodejs \
      shared-mime-info \
      fontconfig libxrender1 libxext6 libjpeg62-turbo \
      xfonts-75dpi xfonts-base fonts-freefont-ttf \
 && rm -rf /var/lib/apt/lists/*

# wkhtmltopdf 0.12.6 (Qt patchato), pacchetto ufficiale per bookworm
ARG WKHTMLTOX_URL=https://github.com/wkhtmltopdf/packaging/releases/download/0.12.6.1-3/wkhtmltox_0.12.6.1-3.bookworm_amd64.deb
ARG WKHTMLTOX_SHA256=98ba0d157b50d36f23bd0dedf4c0aa28c7b0c50fcdcdc54aa5b6bbba81a3941d
RUN curl -fsSL -o /tmp/wkhtmltox.deb "$WKHTMLTOX_URL" \
 && echo "$WKHTMLTOX_SHA256  /tmp/wkhtmltox.deb" | sha256sum -c - \
 && apt-get update \
 && apt-get install -y --no-install-recommends /tmp/wkhtmltox.deb \
 && rm -rf /var/lib/apt/lists/* /tmp/wkhtmltox.deb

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
COPY docker/secrets.yml  config/secrets.yml
# ImageMagick (già nell'immagine base, usato da Paperclip per le miniature):
# niente formati che leggono file, eseguono comandi o scaricano URL
COPY docker/imagemagick-policy.xml /etc/ImageMagick-6/policy.xml
COPY docker/entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Cartelle scritte dall'applicazione. I volumi nuovi ereditano questi proprietari; i volumi
# creati dalle versioni precedenti (file di root) vanno sistemati una volta: vedi DOCKER.md
RUN mkdir -p public/digital_objects public/group_images public/downloads public/imports \
             public/exports tmp/pids tmp/cache tmp/imports tmp/exports log \
 && chown -R app:app public/digital_objects public/group_images public/downloads \
                     public/imports public/exports tmp log

USER 1000:1000

ENV RAILS_ENV=production

EXPOSE 3000
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["bundle", "exec", "rails", "server", "-p", "3000", "-b", "0.0.0.0"]
