source 'https://rubygems.org'

# 4.1: Ruby 2.7, Rails 5.2 (tappa intermedia verso Rails 6.1/7 e Ruby 3)
ruby '~> 2.7.0'

gem 'rails', '~> 5.2.8'

gem 'mysql2', '~> 0.5.3'

# Asset pipeline (Sprockets 3). Il runtime JavaScript per execjs è nodejs, installato nell'immagine
# (therubyracer non compila più con Ruby 2.7).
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
# json 3 rifiuta l'opzione quirks_mode che ActiveSupport 5.2 usa ancora
gem 'json', '~> 2.7'

# ----------------------------------------------
gem 'rubyzip', '~> 1.3'

gem 'devise',        '~> 4.9'
gem 'devise-encryptable', '0.2.0'
gem 'cancancan',     '~> 3.2'

gem 'acts_as_list'
gem 'ancestry',      '~> 3.2'
gem 'will_paginate', '~> 3.3'
gem 'RedCloth',      '~> 4.3'
gem 'paperclip',     '~> 6.1'

gem 'pdfkit'

# usata dall'import (salvataggi senza callback)

gem 'thin'
