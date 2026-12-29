# Archimista 4 – documentazione tecnica

Per chi installa, aggiorna e mantiene Archimista. Cos'è l'applicazione e cosa permette di fare:
[README.md](README.md). Il sito pubblico ha una documentazione analoga nel repository
[archivista](https://github.com/francesco74/archivista).

## Componenti

| | 3.1.1 | 4.0 |
|---|---|---|
| Sistema dell'immagine | Debian 9 (fuori supporto dal 2022) | Debian 13 (`ruby:3.4.13-trixie`) |
| Ruby / Rails | 2.3 / 4.2.1 | 3.4 / 8.1 |
| Autenticazione | devise 4.8, password SHA1 | devise 5, bcrypt (conversione automatica, vedi sotto) |
| Report PDF | wkhtmltopdf (archiviato) | Chromium headless (pacchetto Debian) + qpdf |
| Database | MySQL 5.7 | MySQL 8.4 LTS (obbligatorio: con 5.7 il container non parte) |
| Utente nel container | root | `app`, uid/gid 1000 |
| Librerie JavaScript | jQuery 1.7, jQuery UI 1.8, Fancybox 1.3 | jQuery 3.7, jQuery UI 1.13, Magnific Popup 1.2, Quill 2.0 (editor visuale) |

Le versioni delle gemme sono bloccate da `Gemfile.lock`, versionato.

### Cosa cambia nella 4.x per chi gestisce il sistema

- Le immagini Docker si costruiscono dai sorgenti, senza interventi manuali.
- **Database**: uno solo, condiviso da Archimista e Archivista.
- **Report PDF** con Chromium al posto di wkhtmltopdf, non più mantenuto, con lo stesso aspetto di prima;
  i report molto grandi (migliaia di pagine) vengono stampati a pezzi e uniti con qpdf.
- **Sicurezza**: corrette vulnerabilità di tipo SQL injection, cross-site scripting, escalation dei
  privilegi tra gruppi e ruoli, esecuzione di comandi sul server, lettura di file arbitrari e
  scrittura fuori cartella durante l'import di archivi. Aggiunti protezione CSRF, blocco temporaneo dopo
  troppi login falliti, scadenza della sessione, password con bcrypt, solo HTTPS (`FORCE_SSL`),
  container senza privilegi di root.
- **Editor visuale**: i testi restano salvati in Textile, quindi gli export AEF, EAD e ICAR non cambiano.
- **Ricerca avanzata**: integrata in Archivista; i progetti separati archivista-ng e archimista-api
  non servono più.
- **Oggetti digitali via IIIF**: un server come Cantaloupe (facoltativo) legge la stessa cartella
  e li espone ad altri siti (`IIIF_SERVER_URL`).

### Primo accesso ed export SAN

In un database nuovo vengono creati due utenti, `admin_archimista` e `guest`, con password uguale al nome
utente: **cambiarle (o eliminare `guest`) al primo accesso.**

Prima di usare l'export SAN inserire i dati del proprio ente in `lib/exporter/Configurazione_dl.rb`
(ora contiene i valori d'esempio di ICAR).

### File principali

| Percorso | Contenuto |
|---|---|
| `Dockerfile`, `.dockerignore` | immagine dell'applicazione |
| `docker/entrypoint.sh` | avvio: controlla le cartelle scrivibili e la versione di MySQL, migrazioni facoltative (`DB_MIGRATE`) |
| `docker/check-db-version.rb` | controllo della versione del database (MySQL 8.4 o successivo) |
| `docker/database.yml` | configurazione del database dalle variabili d'ambiente |
| `docker/imagemagick-policy.xml` | formati e risorse ammessi per ImageMagick |
| `docker/run-tests.sh`, `test/` | test automatici ([test/README.md](test/README.md)) |
| `app/services/pdf_renderer.rb` | report PDF con Chromium |
| `app/services/record_search.rb` | ricerca del backoffice |
| `app/controllers/concerns/group_access.rb` | controllo del gruppo dei record di ogni richiesta |
| `lib/exporter/Configurazione_dl.rb` | dati dell'ente per l'export SAN (da compilare) |

## Costruire l'immagine

```bash
docker build -t <registry>/archimista-plu:4.1.0-rc3 .
```

La build fallisce se `Gemfile` e `Gemfile.lock` non sono allineati. Per cambiare una gemma si
rigenera il lock con la stessa Ruby dell'immagine e lo si versiona:

```bash
docker run --rm -u 1000 -e HOME=/tmp -v "$PWD:/app" -w /app ruby:3.4.13-trixie bundle lock --update <gemma>
```

Controllo delle vulnerabilità note delle gemme (da ripetere periodicamente; ricostruire
l'immagine porta anche gli aggiornamenti di sicurezza di Debian e Chromium):

```bash
docker run --rm -v "$PWD:/app" -w /app ruby:3.4.13-trixie \
  sh -c 'gem install -N bundler-audit && bundle-audit check --update'
```

Prima di pubblicare un'immagine: `docker/run-tests.sh` (MySQL temporaneo, nessun dato reale).

## Variabili d'ambiente

| Variabile | Default | Uso |
|---|---|---|
| `SECRET_KEY_BASE` | (obbligatoria) | chiave di Rails per sessioni e cookie, condivisa con ArchiVista: generarne una nuova (`openssl rand -hex 64`). Non riusare quella della 3.1.1: l'immagine pubblica di ICAR la contiene |
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`, `DB_POOL` | `db`, 3306, `archimista`, `root`, —, 5 | database. In alternativa si può montare un proprio `config/database.yml` |
| `DB_WAIT_SECONDS` | 60 | attesa del database per il controllo di versione all'avvio; scaduta, il container prosegue con un avviso |
| `DB_MIGRATE` | (vuota) | `true`: `rake db:migrate` all'avvio. Una sola replica |
| `FORCE_SSL` | (vuota) | `true` in produzione dietro un proxy HTTPS: redirect a HTTPS, cookie `secure`, HSTS di un anno. Il proxy deve inviare `X-Forwarded-Proto: https`, altrimenti redirect infinito |
| `LOGIN_MAX_ATTEMPTS` | 10 | login falliti prima del blocco temporaneo dell'account |
| `LOGIN_UNLOCK_MINUTES` | 15 | durata del blocco |
| `SESSION_TIMEOUT_MINUTES` | 60 | scadenza della sessione per inattività; `0` = mai |
| `REMEMBER_ME_DAYS` | 14 | durata di "Ricordami" (chi lo spunta non è soggetto alla scadenza per inattività) |
| `DEVISE_SECRET_KEY` | `SECRET_KEY_BASE` | chiave dei token di Devise, se la si vuole separata |
| `CSRF_MODE` | (vuota) | solo in emergenza: `log` registra le richieste senza token CSRF invece di bloccarle |
| `IIIF_SERVER_URL` | (vuota) | base IIIF di Cantaloupe, con la barra finale (es. `https://iiif.example.org/iiif/3/`): nella lista degli oggetti digitali compare il pulsante "Copia link IIIF"; vuota = nessun pulsante |
| `PDF_TIMEOUT_SECONDS` | 900 | tempo massimo di un report PDF (11.000 unità, 3.500 pagine: circa un minuto) |
| `PDF_SPLIT_MIN_BLOCKS` | 1000 | oltre questo numero di blocchi (unità/complessi) il report si stampa a pezzi |
| `RAILS_LOG_TO_FILE` | (vuota) | `true`: log in `log/production.log` invece che sullo standard output |
| `IMPORT_MAX_UNZIPPED_MB` | 4096 | dimensione massima di un file `aef` decompresso (dati e oggetti digitali): oltre, l'import è rifiutato |
| `PDF_CHUNK_BLOCKS` | 600 | blocchi per pezzo; `0` = mai dividere |
| `CHROMIUM_PATH`, `QPDF_PATH` | pacchetti Debian | percorsi dei programmi, se diversi |

## Volumi

Sono scrivibili solo queste cartelle, da rendere persistenti:

| Cartella | Contenuto | Accesso via web |
|---|---|---|
| `public/digital_objects` | oggetti digitali e miniature | pubblico (Archivista, server IIIF) |
| `public/group_images` | loghi e immagini dei gruppi; in `site/` il logo di "Sito pubblico" | pubblico |
| `public/downloads` | report ed export generati | solo tramite l'applicazione, con login |
| `public/imports`, `public/exports` | file di import/export | solo tramite l'applicazione |

**Non montare un volume su tutta `public/`**: nasconderebbe JavaScript, CSS e immagini della
nuova immagine con la copia vecchia rimasta nel volume.

Se archivista si serve degli oggetti digitali da questo server (`DIGIT_OBJ_HOST_URL`), i file
statici non hanno restrizioni sui frame: i PDF si possono mostrare dentro le pagine di archivista.

## Container senza root

L'applicazione gira come utente `app` (uid/gid 1000). Il codice resta di root e non è modificabile
dall'applicazione; sono scrivibili solo `tmp/`, `log/` e le cartelle della tabella precedente.

I file scritti dalle versioni precedenti (che giravano come root) non sono modificabili
dall'utente 1000. Se una cartella non è scrivibile il container non parte e il log lo dice
(`ERRORE: ... non è scrivibile dall'utente 1000`). Rimedio, una volta sola:

- **docker compose**:
  ```bash
  docker compose run --rm --no-deps -u 0 --entrypoint chown archimista -R 1000:1000 \
    public/digital_objects public/group_images public/downloads public/imports public/exports
  ```
- **Kubernetes**: un initContainer eseguito come root, con la stessa immagine, che assegna le
  cartelle dei volumi a uid 1000 solo se non lo sono già:
  ```yaml
  initContainers:
  - name: volume-permissions
    image: <registry>/archimista-plu:4.1.0-rc3
    securityContext: { runAsUser: 0, runAsNonRoot: false }
    command: ["sh", "-c", "for d in /data/files/downloads /data/files/imports /data/files/exports /data/files/group_images /data/digital-objects/digital_objects; do mkdir -p $d; [ \"$(stat -c %u $d)\" = 1000 ] || chown -R 1000:1000 $d; done"]
    volumeMounts: [...]   # gli stessi volumi del container, montati sotto /data
  ```
  Al primo avvio il `chown` attraversa tutti gli oggetti digitali (qualche minuto). Il server
  IIIF continua a leggere i file (permessi 644/755).

## Avvio con docker compose

Esempio con le due applicazioni e il database (i repository `archimista` e `archivista` nella
stessa cartella del file):

```yaml
name: archimista
services:
  db:
    image: mysql:8.4
    # stessi parametri in produzione: utf8mb4_unicode_ci come le tabelle (migrazione ConvertToUtf8mb4),
    # altrimenti le tabelle nuove avrebbero un'altra collation ("Illegal mix of collations")
    command: ["--sql-mode", "STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION",
              "--character-set-server", "utf8mb4", "--collation-server", "utf8mb4_unicode_ci"]
    environment: { MYSQL_DATABASE: archimista, MYSQL_ROOT_PASSWORD: "${DB_PASSWORD}" }
    volumes: [db:/var/lib/mysql]
    healthcheck:
      test: ["CMD-SHELL", "mysqladmin ping -h 127.0.0.1 -uroot -p\"$$MYSQL_ROOT_PASSWORD\" --silent"]
      interval: 5s
      retries: 30
  archimista:
    build: ./archimista
    environment: &env
      DB_HOST: db
      DB_PASSWORD: "${DB_PASSWORD}"
      SECRET_KEY_BASE: "${SECRET_KEY_BASE}"
      DB_MIGRATE: "true"
    volumes:
      - digital_objects:/usr/src/app/public/digital_objects
      - group_images:/usr/src/app/public/group_images
      - downloads:/usr/src/app/public/downloads
      - imports:/usr/src/app/public/imports
      - exports:/usr/src/app/public/exports
    ports: ["3010:3000"]
    depends_on: { db: { condition: service_healthy } }
  archivista:
    build: ./archivista
    environment:
      <<: *env
      DB_MIGRATE: "false"
      DIGIT_OBJ_HOST_URL: http://localhost:3010
      GROUP_IMAGES_HOST_URL: http://localhost:3010
    ports: ["3011:3000"]
    depends_on: { db: { condition: service_healthy } }
volumes: { db: {}, digital_objects: {}, group_images: {}, downloads: {}, imports: {}, exports: {} }
```

`SECRET_KEY_BASE` e `DB_PASSWORD` in un file `.env` accanto (da non versionare).

**Database esistente** (dump della produzione):

```bash
docker compose up -d db
docker compose exec -T db sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" --default-character-set=utf8mb4 archimista' < dump.sql
docker compose up -d
```

**Database nuovo** (schema, vocabolari e utenti iniziali):

```bash
docker compose up -d db
docker compose run --rm -e DB_MIGRATE=false -e DISABLE_DATABASE_ENVIRONMENT_CHECK=1 \
  archimista bundle exec rake db:schema:load db:seed
docker compose up -d
```

Crea gli utenti `admin_archimista` e `guest` con password uguale al nome: cambiarle subito.

Archimista risponde su http://localhost:3010, Archivista su http://localhost:3011 (al primo avvio
indicizza i dati per la ricerca, circa un minuto). In locale lasciare `FORCE_SSL` vuota.

## Kubernetes

Indicazioni per un'installazione con Deployment, PVC e Ingress (ingress-nginx):

- `SECRET_KEY_BASE` da un Secret, non nell'immagine né nel manifest:
  `kubectl create secret generic archimista-rails-secret --from-literal=secret-key-base='...'`.
- Deployment con una replica e strategia `Recreate` (le migrazioni all'avvio con `DB_MIGRATE`
  non vanno eseguite da più pod insieme).
- `securityContext` con `runAsUser: 1000`, `runAsNonRoot: true`, `allowPrivilegeEscalation: false`,
  `capabilities.drop: ["ALL"]`; initContainer per i permessi (vedi sopra).
- Volumi montati con `subPath` sulle sole cartelle dei dati.
- Ingress:
  - `proxy-body-size` adeguato agli import `aef` con oggetti digitali (in uso: 512 MB) e timeout
    lunghi per i report PDF molto grandi (in uso: 1800 secondi);
  - deve inviare `X-Forwarded-Proto: https` (con `FORCE_SSL=true`);
  - consigliato un Ingress separato per `/users/login` con un limite di richieste per IP
    (`nginx.ingress.kubernetes.io/limit-rpm`), che funziona solo se ingress-nginx vede il vero IP
    dei client (`externalTrafficPolicy: Local` o proxy protocol).
- Memoria: l'immagine pesa circa 1,8 GB; durante un report PDF Chromium usa memoria in più
  (circa 600 MB per 1000 pagine).

## Aggiornamento dalla 3.1.1

1. **Copia di sicurezza** del database e dei volumi.
2. **Database da MySQL 5.7 a 8.4**, prima di avviare la 4.0: la 4.0 non parte con un database
   più vecchio di 8.4 (sezione "Database: MySQL 8.4").
3. **`SECRET_KEY_BASE`**: generarne una nuova (`openssl rand -hex 64`) e passarla come variabile.
   Non riusare quella di `config/secrets.yml` della 3.1.1: è anche nell'immagine pubblica di ICAR, e
   chi la conosce può falsificare i cookie. Gli utenti dovranno solo rifare il login.
4. **Volumi**: se `public/` era montata per intero, montare solo le sottocartelle (i dati sono
   già lì); permessi per l'utente 1000 (sezione "Container senza root").
5. **Avvio con `DB_MIGRATE=true`**: due migrazioni, entrambe ignorate dalla 3.1.1:
   - aggiunge a `users` le colonne `failed_attempts` e `locked_at` (blocco dei login);
   - crea la tabella `site_settings` (logo e testi dell'intestazione di Archivista).
6. **Archivista**: aggiornarlo insieme (stesso database). La ricerca avanzata è integrata:
   archivista-ng e archimista-api si possono spegnere.
7. **Export SAN**: compilare `lib/exporter/Configurazione_dl.rb` con i dati dell'ente.

**Password**: al primo login riuscito sulla 4.0 la password di ciascun utente passa da SHA1 a
bcrypt; chi non accede resta con SHA1 e la vecchia password continua a valere.

## Database: MySQL 8.4

La 4.0 richiede **MySQL 8.4 LTS** o successivo: MySQL 5.7 non riceve aggiornamenti di sicurezza
dall'ottobre 2023. All'avvio archimista e archivista controllano la versione del database e, se
è più vecchia (o è MariaDB), si fermano con un messaggio nel log. MySQL 8.4 inoltre non soffre del
problema di memoria di 5.7 in Docker (molti GB occupati all'avvio con un limite di file aperti alto).

Dalla 3.1.1 il database si migra nella stessa finestra di fermo dell'aggiornamento, prima di avviare
la 4.0:

- Il passaggio si fa con **dump e ripristino** in un database nuovo: un volume 5.7 non si apre
  direttamente con 8.4; il vecchio database resta intatto come copia.
  ```bash
  mysqldump -uroot -p --single-transaction --routines --triggers --events --hex-blob \
    --default-character-set=utf8mb4 --databases archimista > archimista-57.sql
  mysql -uroot -p --default-character-set=utf8mb4 < archimista-57.sql     # sul nuovo server
  ```
  Fermare le applicazioni durante la copia e confrontare i conteggi delle tabelle principali
  (`units`, `fonds`, `creators`, `custodians`, `digital_objects`, `users`) sui due database.
- Avviare 8.4 con lo stesso `--sql-mode` del 5.7 e `--character-set-server utf8mb4
  --collation-server utf8mb4_unicode_ci` (vedi l'esempio compose).
- **utf8mb4**: al primo avvio la migrazione `ConvertToUtf8mb4` converte le tabelle da utf8 (utf8mb3)
  a utf8mb4 / `utf8mb4_unicode_ci` (stesse regole di confronto di `utf8_unicode_ci`), riportando i
  campi TEXT al tipo di prima. In `config/database.yml` (o nella ConfigMap che lo sostituisce):
  `encoding: utf8mb4` e `collation: utf8mb4_unicode_ci`, anche per archivista. Archimista va
  avviato prima di archivista, così l'indice di ricerca si costruisce sulle tabelle già convertite.
- **La 3.1.1 non si collega a MySQL 8.4** (client troppo vecchio per `caching_sha2_password`):
  per questo database e applicazione si aggiornano nella stessa finestra di fermo.
- Kubernetes: `misc/k8s/archimista-db-8.4.yaml` e la procedura passo passo in `DOCKER.md`.
- Archivista ricostruisce l'indice di ricerca al riavvio.

### Righe rimaste senza la loro unità

Fino alla 4.0.0 eliminare un'unità lasciava nel database le righe collegate (schede speciali, lingue,
compilatori, voci d'indice...). Dalla 4.0.1 non succede più; per quelle già presenti:

```bash
docker compose exec archimista bundle exec rake repair:orphans             # le conta, non modifica nulla
docker compose exec archimista bundle exec rake repair:orphans ESEGUI=si   # le cancella
```

Su Kubernetes: `kubectl -n <namespace> exec deploy/archimista -- bundle exec rake repair:orphans`.
La cancellazione è definitiva: prima serve una copia di sicurezza del database. Gli oggetti digitali
senza unità vengono solo elencati; con `OGGETTI_DIGITALI=si` si cancellano anche loro, file compresi.

### Riordino delle unità per segnatura

La voce "Segnatura in ordine numerico" di "Riordina" non usa una colonna: `app/services/reference_order.rb`
scompone in livelli le segnature del complesso e assegna a ogni unità un posto, che
`lib/tree_ext/order_options_builder.rb` unisce alla query come tabella derivata. Le regole (tipi e abbreviazioni,
bis, numeri romani o lettere) sono descritte all'inizio del primo file; un'abbreviazione nuova si aggiunge a
`CONTAINERS`, con un caso in `test/services/reference_order_test.rb`. A parità dei campi scelti, qualunque
siano, le unità mantengono l'ordine che hanno già.

L'anteprima (`UnitReordering#preview`) esegue il riordino vero in una transazione che poi annulla, quindi mostra
esattamente il risultato. Prima di ogni riordino l'ordine di partenza è salvato in `unit_reorders` (gli ultimi 10
per complesso di primo livello): si annulla dall'ultimo all'indietro. Se intanto sono state aggiunte, tolte o spostate
unità, si ricostruisce l'ordine di prima e le unità nuove vanno in fondo al loro livello.

### Controllo dei dati delle unità

`app/services/unit_quality_check.rb`: un metodo per controllo, soglie nelle costanti in cima al file, testi in
`unit_quality` di `config/locales/it.yml`. Le segnature sono lette da `ReferenceOrder`, come nel riordino. Per ogni
controllo si elencano al massimo 200 unità; 45.000 unità si controllano in circa 3 secondi.

Le date probabilmente sbagliate sono in `app/services/suspect_dates.rb`, con le soglie in cima al file. Un'unità è segnalata se:

- l'unico anno del titolo differisce dalla data per una cifra, o per due cifre scambiate (non per un solo anno, e non
  nelle liste di leva, dove è l'anno di nascita);
- la data è lontana almeno 50 anni dalle 5 unità prima e dalle 5 dopo, se queste sono di uno stesso periodo e il titolo
  non conferma la data. Se in un livello le date lontane sono più dell'1% (e più di 3), le unità non sono in ordine
  cronologico e si segnalano solo distanze di almeno 150 anni.

### Stato di completezza

Colonna `completeness` (`draft`, `review`, `complete` o vuota) di complessi, unità, soggetti, fonti, progetti e profili,
aggiunta da una migrazione della 4.1. Regole in `app/models/concerns/has_completeness.rb`. È un dato interno: Archivista non
lo mostra e i file di scambio (AEF e CSV delle unità) non lo contengono, perché la 3.1.1 rifiuterebbe un campo sconosciuto.

### Cronologia delle modifiche

Tabella `record_changes`. `lib/record_history.rb` registra creazioni, modifiche ed eliminazioni di tutte le schede e
delle loro parti, nella stessa transazione; le scritture che non passano dai modelli (`update_all`, SQL) vanno
registrate a mano con `RecordChange.log` o `RecordChange.log_many`. Un'importazione lascia una sola voce. Fanno
eccezione l'unione delle fonti ripetute (Occorrenze multiple), di cui non si registrano i collegamenti spostati, e
l'eliminazione di un complesso, che per le sue unità registra solo il numero.

Ognuno vede solo le modifiche ai propri gruppi. La cronologia contiene nomi utente e testi delle schede, anche di
quelle eliminate, e non si svuota da sola: per conservarne, per esempio, due anni

```bash
docker compose exec archimista bundle exec rake history:prune MESI=24
```

## Controlli di salute

- `/up`: l'applicazione risponde (usare per *startup* e *liveness*);
- `/up/ready`: risponde anche il database, altrimenti 503 (usare per *readiness*).

Non richiedono accesso e non compaiono nei log.

## Sicurezza: note operative

- **Sbloccare un utente** prima della scadenza del blocco:
  `bundle exec rails runner 'User.find_by(username: "NOME").unlock_access!'`
- **"Sessione scaduta o richiesta non valida"** dopo un aggiornamento: una richiesta non invia il
  token CSRF. Impostare temporaneamente `CSRF_MODE=log` e cercare nel log `CSRF (solo log)` per
  sapere quale URL correggere. Il token è aggiunto alle chiamate AJAX da
  `app/assets/javascripts/csrf.js`.
- **Permessi**: ogni richiesta verifica il gruppo dei record coinvolti (lettura: qualsiasi ruolo
  nel gruppo; modifica: admin o author). Un accesso negato è registrato nel log con
  `Permessi: ... senza accesso`. Nessun utente cambia i propri ruoli; l'admin assegna solo
  author/admin nei propri gruppi; solo il superadmin assegna il ruolo superadmin.
  Gli id nei parametri devono essere interi: un valore come `12abc` è rifiutato (nel log
  `Permessi: ... id non valido`), perché le ricerche per id lo leggerebbero come 12.
- **Campi dei form**: autore, date e origine dei dati di una scheda (`created_by`, `updated_by`,
  `created_at`, `updated_at`, `db_source`) li assegna il server e i valori inviati dal form sono
  ignorati (`without_server_managed` in `ApplicationController`).
- **Import**: gli oggetti digitali di un file `aef` sono estratti solo nel percorso previsto; i
  dati importati creano solo record archivistici, mai utenti, gruppi o ruoli.
- **ImageMagick** (miniature): `docker/imagemagick-policy.xml` vieta i formati che leggono file,
  eseguono comandi o scaricano URL, e limita le risorse.
- **Report PDF**: Chromium riceve solo l'HTML del report, con JavaScript disattivato e senza
  accesso alla rete né ai file.
- **Header HTTP**: `Content-Security-Policy` (niente inclusione in frame di altri siti, niente
  plugin, form solo verso lo stesso sito), `Referrer-Policy`, `Permissions-Policy`.

## Sito pubblico

Voce "Sito pubblico" nel menu Strumenti, solo per il superadmin: logo (JPEG o PNG, massimo
2 MB, ridotto a 128 pixel di lato), ente di appartenenza con il suo sito, sottotitolo. Sono
mostrati nell'intestazione di Archivista, che li legge dal database (tabella `site_settings`,
una riga). Il logo è salvato in `public/group_images/site/<token>/` e servito come le immagini
dei gruppi; il token cambia a ogni caricamento, così i browser non mostrano il logo vecchio.
Nelle pagine di un gruppo con un proprio logo, Archivista mostra quello del gruppo.
Nella stessa pagina si può accendere lo scorrimento automatico delle immagini nella home page di
Archivista (spento in partenza) e sceglierne la durata, da 5 a 60 secondi per immagine: colonne
`carousel_autoplay` e `carousel_interval`, aggiunte da una migrazione della 4.1.
Lo stesso logo compare nella pagina iniziale di Archimista (al posto di quello della Regione
Lombardia della 3.1.1).

## Editor visuale

Due usi dello stesso editor (Quill 2.0.3, licenza BSD, in `public/javascripts/quill` e
`public/stylesheets/quill`), caricato dal layout nelle pagine di creazione e modifica e
nell'albero dei complessi.

**Campi Textile** (`public/javascripts/textile-editor.js`): tutte le `textarea.textile` di unità
(contenuto, note, storia archivistica, descrizione fisica, condizioni di accesso...), complessi,
soggetti produttori, conservatori, progetti, istituzioni e tipologie documentarie. Al posto della
barra markItUp: grassetto, corsivo, elenchi, collegamenti; il pulsante "Textile" mostra il testo con
i simboli. **Il dato resta Textile**, come nella 3.1.1: è quello che leggono archivista, i report e
gli export (AEF, EAD, ICAR), e che ICAR usa per la conversione verso il SIA. L'editor converte il
testo all'apertura e lo riscrive al salvataggio; un campo non modificato si salva identico. Un testo
che l'editor non riprodurrebbe uguale (formattazioni annidate o non gestite) si apre come testo,
con un avviso. Verificato su tutti i 71.924 testi del database della Rete: uno solo si apre come
testo. Nell'albero dei complessi il form arriva via AJAX: `fonds-treeview.js` richiama
`ArchimistaTextile.init()` dopo ogni caricamento.

**Export EAD3 (EAD e ICAR-Import)**: il Textile diventa marcatura EAD3 (`app/models/textile_ead.rb`),
con le stesse regole dell'editor: paragrafi `<p>` con `<lb/>` per gli a capo, `<emph render="italic">`
e `<emph render="bold">`, `<ref href>` per i collegamenti, `<list>`/`<item>` per gli elenchi. Gli
elementi che ammettono solo testo (`physdesc`, `part`) ricevono il testo senza simboli. Il reimport
di un file ICAR riporta la marcatura in Textile. L'export AEF resta Textile. Verificato sui testi del
database della Rete: export validi per lo schema EAD3; all'andata e ritorno 69.624 testi su 69.632
tornano uguali (a meno di a capo Windows, spazi finali e righe vuote ripetute). Gli altri contengono
caratteri di controllo non ammessi in XML, o una riga di testo attaccata a un elenco, che torna
separata da una riga vuota.

Le sigle di blocco Textile a inizio riga ("p. ", "h3. ", "bq. "...) non sono più interpretate
(`textilize` in `application_helper.rb`, archimista e archivista): nei dati sono abbreviazioni, e
"p. 1" in una consistenza veniva mostrato come "1".

**Campi HTML**: descrizione e crediti del gruppo, mostrati in Archivista come HTML, con titoli,
grassetto, corsivo, elenchi, collegamenti. Il pulsante "HTML" mostra il codice, che si può correggere
a mano. Il campo del form resta una textarea con `data-html-editor`
(`public/javascripts/html-editor.js`): per usarlo su un altro campo HTML basta aggiungere
l'attributo e includere `html-editor.js` come in `app/views/groups/_form.html.erb`. Senza JavaScript
il campo funziona come prima. Archivista filtra l'HTML con `sanitize` (niente script né stili).

## JavaScript e CSS

Due posti diversi:

- `app/assets/javascripts/application.js` (Sprockets): jQuery 3.7.1 (gemma `jquery-rails`),
  jQuery UI 1.13.3, Magnific Popup 1.2.0,
  blockUI 2.70, markItUp 1.1 e altri file in `vendor/assets/javascripts`.
- `public/javascripts` e `public/stylesheets`: codice dell'applicazione e plugin vecchi (jsTree
  1.0-rc3, jqGrid 4.3.1, jQuery File Upload 5.19, Quill 2.0.3), inclusi pagina per pagina. Il loro indirizzo
  riceve `?v=<impronta del contenuto>` (`config/initializers/public_folder_assets.rb`): dopo un
  aggiornamento i browser non usano la copia vecchia in cache.

Da sapere prima di modificarli:

- Non c'è jQuery Migrate. `vendor/assets/javascripts/jquery.browser-compat.js` reintroduce solo
  quello che serve ai plugin vecchi (`$.browser`, `.andSelf()`, `.size()`, `.unload()`).
- **Bootstrap Italia** (`public/bootstrap-italia`) fornisce CSS e JavaScript: schede, menu,
  sezioni a scomparsa, avvisi e finestre modali si attivano con gli attributi `data-bs-*`.
  Bootstrap 2 non c'è più; `public/stylesheets/bs2-compat.css` tiene solo le classi di
  Bootstrap 2 ancora usate nel markup. `$(...).modal()` funziona ancora grazie a un ponte in
  `public/javascripts/archimista-layout.js`, che rilancia anche gli eventi `show`/`shown`/`hide`/`hidden`.
- **jsTree**: `jquery.jstree.js` e `jquery.jstree.min.js` hanno la stessa piccola correzione
  (`initially_open` con selettori che iniziano con `[`); il file non minimizzato ha fine riga CRLF.
- jQuery UI 1.13 cerca le maniglie di `resizable` date come selettore solo tra i figli diretti:
  passare l'elemento (`handles: { e: $("#handle") }`).

## Test

```bash
docker/run-tests.sh                                   # tutti
docker/run-tests.sh test/integration/icar_test.rb     # un file
```

Usa un MySQL 8.4 temporaneo e non legge né
modifica dati reali. Dettagli e regole per scrivere un test: [test/README.md](test/README.md).

Su GitHub `.github/workflows/controlli.yml` esegue gli stessi test a ogni push e cerca le librerie con vulnerabilità
note (`docker/audit-gems.sh`), anche una volta alla settimana sul branch predefinito.

## Versione dell'applicazione

In `config/initializers/metadata.rb` ci sono due versioni:

- `APP_VERSION` (`4.1.0-rc3`): quella mostrata nell'interfaccia (login, cruscotto, piè di pagina).
- `AEF_VERSION` (`3.1.1`): quella scritta nei metadati dei file `aef` esportati. Le installazioni
  3.1.1 rifiutano all'import le versioni che non conoscono; il formato dei dati non è cambiato,
  quindi resta `3.1.1` per mantenere lo scambio di file con le altre installazioni di Archimista.
  Va cambiata (e aggiunta ad `AEF_COMPATIBLE_VERSIONS`) solo se cambia il formato dei dati.
