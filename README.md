# Archimista

Archimista è un'applicazione web open source per la descrizione di archivi storici: complessi
archivistici, unità, soggetti produttori, soggetti conservatori, strumenti di ricerca, fonti e
oggetti digitali, secondo gli standard archivistici (ISAD, ISAAR, EAD, EAC, SAN, ICAR).

Questo repository contiene la versione adottata dalla **Rete Documentaria Lucchese** (Provincia di
Lucca), derivata da Archimista 3.1.1 di ICAR e mantenuta dalla Provincia. Archimista è la banca
dati unica della Rete: vi confluiscono i risultati dei vari progetti di inventariazione, e i
professionisti incaricati vi lavorano via web, anche da remoto.

## Come è fatto il sistema

| Componente | Ruolo |
|---|---|
| **Archimista** (questo repository) | backoffice: inventariazione, gestione utenti e gruppi, import/export, report PDF |
| [**Archivista**](https://github.com/francesco74/archivista) | sito pubblico di consultazione delle schede pubblicate, con ricerca |
| **MySQL** | database unico, condiviso dalle due applicazioni |
| **Cantaloupe** (opzionale) | server IIIF che espone gli oggetti digitali, riutilizzabili ad esempio in mostre virtuali con Omeka S |

Ogni gruppo (ente aderente) vede e modifica solo le proprie schede; i ruoli sono superadmin,
admin, author e supervisor (sola lettura).

## Versione 4.0

La 4.0 è un aggiornamento completo della 3.1.1, che si basava su software non più mantenuto da
anni (Ruby 2.3, Rails 4.2, Debian 9). Il funzionamento per chi inventaria resta lo stesso.

- **Piattaforma aggiornata**: Ruby 3.4, Rails 8.1, Debian 13, MySQL 8.4 LTS. Le immagini Docker
  si costruiscono dai sorgenti, senza interventi manuali.
- **Sicurezza**: corrette vulnerabilità di tipo SQL injection, cross-site scripting, escalation
  dei privilegi tra gruppi e ruoli, esecuzione di comandi sul server, lettura di file arbitrari e
  scrittura fuori cartella durante l'import di archivi. Aggiunti protezione CSRF, blocco
  temporaneo dopo troppi login falliti, scadenza della sessione, password con bcrypt, solo HTTPS,
  container senza privilegi di root, librerie JavaScript aggiornate.
  **Chi usa ancora la 3.1.1 con accesso da Internet dovrebbe aggiornare.**
- **Ricerca nel backoffice**: menu "Ricerca" su unità, complessi, soggetti produttori e
  conservatori, per campo, con filtri per complesso e stato di pubblicazione; ognuno vede solo le
  schede dei propri gruppi.
- **Report PDF** prodotti con Chromium (wkhtmltopdf non è più mantenuto), con lo stesso aspetto di
  prima; i report molto grandi (migliaia di pagine) vengono stampati a pezzi e uniti.
- **Import/export ICAR** allineati alla versione in uso presso ICAR.
- **Editor visuale** per i testi delle schede (contenuto, note, storia archivistica...) e per
  descrizione e crediti dei gruppi. I testi delle schede restano nel formato di prima (Textile), quindi
  export AEF, EAD e ICAR non cambiano.
- La ricerca avanzata, prima affidata ai progetti separati archivista-ng e archimista-api, è ora
  integrata in Archivista: quei due componenti non servono più.

Non sono più disponibili la versione *standalone*, i pacchetti per Windows e la macchina
virtuale: per quelle si veda il [progetto ICAR](https://github.com/ProgettoArchimista/archimista).

## Installazione

Serve Docker (o Kubernetes) e un database MySQL 8.4 LTS: il MySQL 5.7 della 3.1.1 va migrato,
perché la 4.0 non parte con un database più vecchio. Le istruzioni complete, compresi
l'aggiornamento dalla 3.1.1 e la configurazione, sono in **[README-TECH.md](README-TECH.md)**.

In un database nuovo vengono creati due utenti, `admin_archimista` e `guest`, con password uguale
al nome utente: **cambiarle (o eliminare `guest`) al primo accesso.**

Prima di usare l'export SAN inserire i dati del proprio ente in
`lib/exporter/Configurazione_dl.rb` (ora contiene i valori d'esempio di ICAR).

## FAQ

Per l'uso di Archimista restano valide le
[FAQ del progetto ICAR](https://github.com/ProgettoArchimista/archimista/blob/master/FAQ.md).

## Crediti

Archimista è un progetto promosso da:
* [Direzione Generale per gli Archivi](http://www.archivi.beniculturali.it/)
* [ICAR – Istituto Centrale per gli Archivi](http://www.icar.beniculturali.it/)
* [Regione Lombardia, Direzione Generale Istruzione, Formazione e Cultura](http://www.regione.lombardia.it/wps/portal/istituzionale/HP/istituzione/direzioni-generali/direzione-generale-autonomia-e-cultura)
* [Università degli Studi di Pavia](http://www.unipv.eu/site/home.html)
* [Politecnico di Milano](https://www.polimi.it/)
* [Regione Piemonte](https://www.regione.piemonte.it/)

## Autori

* Codex Società Cooperativa, Pavia ([http://www.codexcoop.it](http://www.codexcoop.it))
* TAI S.a.s. ([http://www.taisas.com](http://www.taisas.com))
* INGLOBA360 s.r.l. ([http://www.ingloba360.it](http://www.ingloba360.it)), fino alla versione 3.1.1
* Provincia di Lucca, Rete Documentaria Lucchese – sezione Archivi
  ([sito](http://bibliolucca.it/SebinaOpacLUA/article/rete-archivistica-lucchese-sezione-archivi/archivi)):
  integrazione IIIF e versione 4.0

## Licenza

Archimista è rilasciato sotto licenza GNU General Public License v2.0 o successive.

Chiunque fosse interessato a contribuire è il benvenuto.
