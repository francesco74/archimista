# Archimista - immagine riproducibile
#
# Stesso stack delle immagini in produzione (archimista-plu:3.1.1-1):
# Debian 9 "stretch", Ruby 2.3.8, Bundler 1.17.3, Rails 4.2.1.
# Le versioni delle gemme sono bloccate dal Gemfile.lock.
#
# Build:  docker build -t <registry>/archimista-plu:<versione> .

FROM ruby:2.3.8-stretch

# Debian stretch è fuori supporto: i repository sono stati spostati su archive.debian.org,
# che oggi è firmato con chiavi più recenti di quelle presenti in stretch.
# Le chiavi ufficiali (buster, bullseye, bookworm) vengono prese dall'immagine Debian bullseye.
COPY --from=debian:bullseye-slim /usr/share/keyrings/debian-archive-keyring.gpg \
     /etc/apt/trusted.gpg.d/debian-archive-keyring-bullseye.gpg
RUN printf '%s\n' \
      'deb http://archive.debian.org/debian stretch main' \
      'deb http://archive.debian.org/debian-security stretch/updates main' \
      > /etc/apt/sources.list \
 && printf 'Acquire::Check-Valid-Until "false";\n' > /etc/apt/apt.conf.d/99archive

# - shared-mime-info: richiesto dalla gemma mimemagic (paperclip)
# - font e librerie X: richiesti da wkhtmltopdf per i report PDF
# - nodejs: runtime JavaScript per execjs (execjs 2.8 non supporta più therubyracer);
#   gli asset vengono compilati a runtime (config.assets.compile non è disattivato)
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      nodejs \
      shared-mime-info \
      fontconfig libxrender1 libxext6 libjpeg62-turbo \
      xfonts-75dpi xfonts-base fonts-freefont-ttf \
 && rm -rf /var/lib/apt/lists/*

# wkhtmltopdf 0.12.6 (Qt patchato), stesso pacchetto usato nelle immagini originali
ARG WKHTMLTOX_URL=https://github.com/wkhtmltopdf/packaging/releases/download/0.12.6-1/wkhtmltox_0.12.6-1.stretch_amd64.deb
ARG WKHTMLTOX_SHA256=02f63766d6acddceaa8b1d911d8188b82d910326b1d9d8f783ae03aa5010b22d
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
# finché non cambiano le dipendenze. --frozen fa fallire la build se
# Gemfile e Gemfile.lock non sono allineati invece di risolvere versioni nuove.
COPY Gemfile Gemfile.lock ./
RUN bundle install --frozen --jobs 4 --retry 3 --without development:test \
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
