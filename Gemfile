source 'https://rubygems.org'

# 4.1: Ruby 3.4, Rails 6.1, Debian 12
ruby '~> 3.4.0'

gem 'rails', '~> 7.2.4'

gem 'mysql2', '~> 0.5.3'

# Asset pipeline (Sprockets 3). Il runtime JavaScript per execjs è nodejs, installato nell'immagine
# (therubyracer non compila più con Ruby recenti).
gem 'sass-rails', '~> 5.0'
gem 'uglifier', '>= 1.3.0'
gem 'coffee-rails', '~> 4.2'
gem 'sprockets', '~> 3.7'

gem 'jquery-rails'
gem 'turbolinks', '~> 5'
gem 'jbuilder', '~> 2.5'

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
gem 'rubyzip', '~> 1.3'

gem 'devise',        '~> 4.9'
gem 'devise-encryptable', '0.2.0'
gem 'cancancan',     '~> 3.2'

gem 'acts_as_list'
gem 'ancestry',      '~> 3.2'
gem 'will_paginate', '~> 3.3'
gem 'RedCloth',      '~> 4.3'
# kt-paperclip: fork mantenuto di paperclip (abbandonato nel 2018), stessa API
gem 'kt-paperclip',  '~> 7.2'

gem 'pdfkit'

gem 'thin'
