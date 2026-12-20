# Set up gems listed in the Gemfile.
ENV['BUNDLE_GEMFILE'] ||= File.expand_path('../../Gemfile', __FILE__)

require 'bundler/setup' if File.exist?(ENV['BUNDLE_GEMFILE'])

# Rails 6.1 usa Logger senza caricarlo; concurrent-ruby >= 1.3.5 non lo carica più per lui
require 'logger'
