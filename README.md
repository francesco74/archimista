# Archimista

Archimista è un'applicazione web open source per la descrizione di archivi storici: complessi
archivistici, unità, soggetti produttori, soggetti conservatori, strumenti di ricerca, fonti e
oggetti digitali.

Questo repository contiene la versione adottata dalla **Rete Documentaria Lucchese** (Provincia di
Lucca), derivata da Archimista 3.1.1 di ICAR e mantenuta dalla Provincia. Archimista è la banca
dati unica della Rete: vi confluiscono i risultati dei vari progetti di inventariazione, e i
professionisti incaricati vi lavorano via web, anche da remoto.

## Cosa permette di fare

- **Descrivere gli archivi per livelli**: complessi archivistici con il loro albero (fondi, serie,
  sottoserie...), unità con sottounità e sotto-sottounità. L'albero si riordina, un complesso si può
  dividere o unire a un altro, le unità si riclassificano da un livello all'altro.
- **Collegare i soggetti e il contesto**: soggetti produttori, soggetti conservatori, profili
  istituzionali e documentari, progetti, strumenti di ricerca e altre fonti, compilatori.
- **Usare schede speciali** per fotografie, stampe, disegni artistici e tecnici e cartografia storica.
- **Indicizzare** con lemmi (voci d'indice) e schede anagrafiche, anche importati da elenchi CSV, e
  con vocabolari controllati.
- **Collegare oggetti digitali** (JPEG, PDF e video MP4) a complessi, unità, soggetti e fonti.
- **Controllare la qualità** delle descrizioni: quali campi importanti mancano, quali segnature sono
  ripetute, quali date non tornano, quali fonti sono state inserite più volte.
- **Sapere chi ha modificato cosa**: ogni scheda ha la sua cronologia.
- **Stampare** inventari, elenchi di unità, struttura del complesso ed etichette, in PDF, RTF, CSV o XLS
  secondo il tipo di report.
- **Pubblicare** le schede, quando sono pronte, sul sito di consultazione.

Ogni ente aderente (gruppo) vede e modifica solo le proprie schede. Un utente può avere il ruolo di
amministratore, di autore o di supervisore, che consulta senza modificare.

## Standard e scambio dei dati

Le descrizioni seguono gli standard archivistici ISAD(G) e ISAAR(CPF) e si possono scambiare con altri
sistemi:

| Formato | A cosa serve |
|---|---|
| **AEF** | scambio completo, oggetti digitali compresi, con altre installazioni di Archimista, anche 3.1.1 |
| **EAD** ed **EAC-CPF** | descrizione dei complessi e dei soggetti secondo gli standard internazionali |
| **CAT-SAN** e **METS-SAN** | invio al Sistema Archivistico Nazionale |
| **ICAR-IMPORT** | scambio con i sistemi dell'Istituto Centrale per gli Archivi |

Prima di usare l'export per il SAN vanno inseriti i dati del proprio ente: lo fa chi gestisce
l'installazione (vedi [README-TECH.md](README-TECH.md)).

## La consultazione pubblica

Le schede pubblicate si consultano su [**Archivista**](https://github.com/francesco74/archivista), il
sito rivolto ai cittadini e agli studiosi: ricerca, albero dei complessi, immagini e documenti
digitalizzati. Le schede in lavorazione restano visibili solo in Archimista.

Gli oggetti digitali si possono anche riutilizzare altrove, per esempio in mostre virtuali con
Omeka S, attraverso lo standard internazionale IIIF.

## Novità rispetto alla 3.1.1

Il modo di inventariare resta lo stesso e gli archivi già descritti si conservano.

- **Ricerca** su unità, complessi, soggetti produttori e conservatori: per campo, dentro un singolo
  complesso, tra le schede pubblicate o ancora da pubblicare.
- **Editor visuale** per i testi delle schede (contenuto, note, storia archivistica...): grassetti,
  corsivi ed elenchi con un pulsante, senza scrivere codici. I file di scambio non cambiano.
- **Report anche per fondi molto grandi**, con migliaia di unità, con lo stesso aspetto di prima.
- **Scambio ICAR** allineato alla versione in uso presso l'Istituto.
- **Eliminazione di grandi complessi** in pochi secondi, senza lasciare dati residui.
- **Logo e intestazione del sito pubblico** modificabili da Archimista.
- **Sicurezza** molto rafforzata. **Chi usa ancora la 3.1.1 con accesso da Internet dovrebbe
  aggiornare.**

Con la **4.1**, in preparazione:

- **Nuova grafica** secondo le linee guida di Designers Italia, con caratteri più grandi, uso da
  tastiera e su schermi piccoli.
- **Percorso sempre visibile** in alto: da un'unità si risale alla serie, al fondo e all'elenco.
- **Riordino per segnatura in ordine archivistico**: la busta 2 viene prima della 10, la 5 bis dopo tutta la 5,
  il titolo IX dopo il V; riconosce buste, fascicoli, registri, volumi, quaderni e le loro abbreviazioni.
- **Anteprima del riordino**: prima di confermare si vede il nuovo ordine e quali unità si spostano; gli ultimi
  riordini si possono annullare.
- **Controllo dei dati delle unità** (Strumenti, Controllo qualità): segnature ripetute, mancanti o con un numero
  fuori scala, unità senza titolo o senza data, date invertite, improbabili o fuori dagli estremi del complesso.
  C'è anche l'elenco delle **date probabilmente sbagliate**, come un 1035 in mezzo a unità del 1935.
  Il programma segnala, decide l'archivista.
- **Cronologia delle modifiche**: chi ha modificato una scheda, quando, che cosa c'era prima e che cosa c'è ora.
  Parte dall'installazione della 4.1.
- **Avviso se due persone lavorano sulla stessa scheda**: chi salva per secondo non cancella più il lavoro
  dell'altro. Se i campi sono diversi si conservano entrambe le modifiche; se è lo stesso campo, si sceglie.
- **Titoli e descrizioni degli oggetti digitali in blocco**, da un modello con titolo, segnatura e data della
  scheda, con l'anteprima prima di confermare.
- **Stato di completezza delle schede**: bozza, da rivedere o completa. Si vede e si filtra negli elenchi e nella
  ricerca, si cambia anche per molte unità insieme; non dipende dalla pubblicazione e non si vede nel sito pubblico.
- **Elenco delle unità leggibile dal telefono**.
- **Scorrimento automatico delle immagini** nella home page del sito pubblico, se lo si desidera.

Non sono più disponibili la versione per singolo computer (*standalone*), i pacchetti per Windows e
la macchina virtuale: per quelle si veda il
[progetto ICAR](https://github.com/ProgettoArchimista/archimista).

## Installazione

Archimista si installa su un server e si usa dal browser. L'installazione, l'aggiornamento dalla 3.1.1 e
la configurazione richiedono un tecnico informatico: le istruzioni sono in
**[README-TECH.md](README-TECH.md)**.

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

## Contributi

Hanno contribuito alla revisione della versione 4 con segnalazioni e proposte:

* Bernardino Pasinelli, [ASiM – Archivi e Sistemi Multimediali](https://www.archivista.eu)

## Licenza

Archimista è rilasciato sotto licenza GNU General Public License v2.0 o successive.

Chiunque fosse interessato a contribuire è il benvenuto.
