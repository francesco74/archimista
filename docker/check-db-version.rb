# Controllo all'avvio del container: la 4.0 richiede MySQL 8.4 o successivo.
# Legge la stessa configurazione dell'applicazione (config/database.yml, anche se montato).
# Versione troppo vecchia o server diverso da MySQL: esce con errore e il container non parte.
# Database non raggiungibile entro DB_WAIT_SECONDS: avvisa e lascia proseguire (l'errore
# di connessione lo darà l'applicazione, come prima).
require 'erb'
require 'yaml'
require 'mysql2'

MIN_VERSION = Gem::Version.new('8.4')
env = ENV.fetch('RAILS_ENV', 'production')
config = YAML.safe_load(ERB.new(File.read('config/database.yml')).result, aliases: true).fetch(env)
wait = ENV.fetch('DB_WAIT_SECONDS', '60').to_i

version = nil
deadline = Time.now + wait
begin
  client = Mysql2::Client.new(host: config['host'], port: config['port'].to_i, socket: config['socket'],
                              username: config['username'], password: config['password'],
                              connect_timeout: 5)
  version = client.query('SELECT VERSION() AS v').first['v']
  client.close
rescue Mysql2::Error => e
  if Time.now < deadline
    sleep 3
    retry
  end
  warn "ATTENZIONE: database non raggiungibile per il controllo di versione (#{e.message})"
  exit 0
end

number = version[/\A\d+(\.\d+)*/]
if version =~ /mariadb/i || number.nil? || Gem::Version.new(number) < MIN_VERSION
  warn "ERRORE: il database è #{version}: questa versione richiede MySQL #{MIN_VERSION} o successivo."
  warn "Migrare il database con dump e ripristino: vedi README-TECH.md, 'Database: MySQL 8.4'."
  exit 1
end
puts "Database MySQL #{version}"
