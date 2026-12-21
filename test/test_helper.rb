ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../../config/environment', __FILE__)

# I test svuotano e ricaricano il database: mai su quello di produzione
db_name = ActiveRecord::Base.connection_db_config.database.to_s
abort "I test girano solo su un database il cui nome finisce con _test (ora: #{db_name})" unless db_name.end_with?('_test')

require 'rails/test_help'

# Rails 8 carica le route (e con esse la configurazione di Devise) alla prima richiesta:
# senza questo il primo login di ogni esecuzione fallirebbe. In produzione sono già caricate.
Rails.application.reload_routes_unless_loaded

# Dati di prova creati in ogni test (e annullati alla fine: test transazionali).
# Il database di test contiene solo lo schema e i vocabolari di db/seeds (rake db:seed).
module TestData
  PASSWORD = 'Prova-Test-2026'.freeze

  def create_group(name)
    Group.create!(name: name, short_name: name.gsub(/[^A-Za-z0-9_-]/, '_')[0, 30])
  end

  # roles: { group => 'author' | 'supervisor' | 'admin' | 'superadmin' }
  def create_user(username, roles = {})
    user = User.new(username: username, email: "#{username}@example.invalid",
                    first_name: username, last_name: 'Test',
                    password: PASSWORD, password_confirmation: PASSWORD, active: true)
    user.save!
    roles.each { |group, role| RelUserGroup.create!(user_id: user.id, group_id: group.id, role: role) }
    user.reload
  end

  def create_fond(group, name = 'Fondo di prova', parent: nil)
    attrs = { name: name, group_id: group.id }
    attrs[:parent] = parent if parent
    Fond.create!(attrs)
  end

  def create_unit(fond, title = 'Unità di prova', parent: nil, **attrs)
    unit = Unit.new({ fond_id: fond.id, title: title }.merge(attrs))
    unit.parent = parent if parent
    unit.save!
    unit
  end
end

class ActiveSupport::TestCase
  include TestData
end

class ActionDispatch::IntegrationTest
  include TestData

  def login(user, password = TestData::PASSWORD)
    post '/users/login', params: { user: { login: user.username, password: password } }
  end

  def logged_in?
    get '/'
    response.successful? && !response.body.include?('name="user[password]"')
  end
end
