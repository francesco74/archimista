source 'https://rubygems.org'

# 4.1: Ruby 3.4, Rails 6.1, Debian 12
ruby '~> 3.4.0'

# Solo i componenti di Rails usati (la gemma 'rails' installerebbe anche Active Storage,
# Action Cable, Action Mailbox, Action Text, non caricati: vedi config/application.rb)
gem 'railties',     '~> 8.1.4'
gem 'activerecord', '~> 8.1.4'
gem 'actionpack',   '~> 8.1.4'
gem 'actionview',   '~> 8.1.4'

gem 'mysql2', '~> 0.5.3'

# Asset pipeline (Sprockets 3): solo file .js e .css, serviti senza compressione
# (config.assets.debug). sass-rails, coffee-rails e uglifier servivano solo a due file vuoti
# generati da Rails: tolti insieme a execjs e nodejs; turbolinks e jbuilder non erano usati.
gem 'sprockets', '~> 3.7'
gem 'sprockets-rails'

gem 'jquery-rails'

group :development, :test do
  gem 'byebug'
end

gem 'tzinfo-data'
gem 'json', '~> 2.7'

# Librerie non più incluse di default in Ruby 3.4, usate da Rails 6.1 e dall'applicazione
gem 'base64'
gem 'benchmark'
gem 'bigdecimal'
gem 'csv'
gem 'drb'
gem 'mutex_m'
gem 'rexml'

# ----------------------------------------------
gem 'rubyzip', '~> 3.8'

gem 'devise',        '~> 5.0'
gem 'devise-encryptable', '0.2.0'
gem 'cancancan',     '~> 3.2'

gem 'acts_as_list'
gem 'ancestry',      '~> 3.2'
gem 'will_paginate', '~> 3.3'
gem 'RedCloth',      '~> 4.3'
# kt-paperclip: fork mantenuto di paperclip (abbandonato nel 2018), stessa API
gem 'kt-paperclip',  '~> 7.2'

# Report PDF: Chromium headless (pacchetto Debian) pilotato via DevTools, senza Node.js
gem 'ferrum', '~> 0.22'

gem 'thin'
