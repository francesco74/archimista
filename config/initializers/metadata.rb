# Application metadata
APP_NAME = "Archimista"
# Versione mostrata nell'interfaccia
APP_VERSION = "4.1.0-rc1"
# Versione del formato dei file aef, scritta nei metadati degli export. Resta 3.1.1 perché il formato
# non è cambiato e le installazioni 3.1.1 rifiutano all'import le versioni che non conoscono
# (AEF_COMPATIBLE_VERSIONS). Va cambiata solo se cambia il formato dei dati esportati.
AEF_VERSION = "3.1.1"
APP_STATUS = ""
AEF_COMPATIBLE_VERSIONS = [110, 120, 121, 200, 210, 211, 220, 300, 301, 302, 310, 311]
APP_CREATOR = "INGLOBA360 srl"
APP_EDITION = "server" # server | standalone | hub
# ImageMagick disponibile (stessa verifica di DigitalObject.is_enabled?): da Rails 7 gli
# initializer non possono usare le classi caricate automaticamente come DigitalObject
IM_ENABLED = begin
  Paperclip.run("identify", "\"#{Rails.root.join('public', 'images', 'image_magick.jpg')}\"")
  true
rescue StandardError
  false
end

DEST_DIR = "."

# Sistema aderente SAN.
PROVIDER = "ARC-ICAR"

# Url base
BASE_URL = "http://archivista.icar.beniculturali.it"

# Url base dei complessi archivistici.
FONDS_URL = "#{BASE_URL}/fonds"

# Url base dei soggetti produttori.
CREATORS_URL = "#{BASE_URL}/creators"

# Url base dei soggetti conservatori.
CUSTODIANS_URL = "#{BASE_URL}/custodians"

# Url base delle fonti archivistiche.
SOURCES_URL = "#{BASE_URL}/sources"

# Url base delle unità archivistiche.
#UNITS_URL = "#{BASE_URL}/units"

# Url base delle unità archivistiche, relativa alla Url base dei complessi archivistici FONDS_URL
UNITS_URL = "units"

# Url base degli oggetti digitali.
DIGITAL_OBJECTS_URL = "#{BASE_URL}/digital_objects"

# Url base dei profili documentari.
DOCUMENT_FORMS_URL = "#{BASE_URL}/document_forms"

# Url base dei profili istituzionali.
INSTITUTIONS_URL = "#{BASE_URL}/institutions"

# ICAR-IMPORT dati statici
ICAR_IMPORT_SYSTEM_TITLE = "Archimista ICAR"
ICAR_IMPORT_CONTACT_MAIL = "email@archimista.it"
ICAR_IMPORT_FILE_DESC_TITLE = "Export ICAR-IMPORT"
ICAR_IMPORT_FILE_DESC_ABSTRACT = "Esportazione complesso archivistico."

