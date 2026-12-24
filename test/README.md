# Test automatici

Test di integrazione (Minitest, incluso in Rails) sulle parti più delicate di Archimista:
accesso e password, separazione tra gruppi, gestione utenti, griglia delle unità, export EAD,
import/export ICAR, report PDF, zip degli oggetti digitali e gli errori corretti nella 4.0.

## Esecuzione

Serve solo Docker:

```bash
docker/run-tests.sh                                        # costruisce l'immagine e lancia tutti i test
docker/run-tests.sh test/integration/icar_test.rb          # un solo file
docker/run-tests.sh test/integration/icar_test.rb:37       # un solo test (riga)
IMAGE=registro/archimista-plu:4.1.0-rc1 docker/run-tests.sh    # un'immagine già costruita
```

Lo script avvia un MySQL temporaneo (in memoria, stesso `sql-mode` della produzione), carica
`db/schema.rb` e i vocabolari di `db/seeds` nel database `archimista_test` e lancia i test.
Alla fine il database viene eliminato: nessun dato reale viene letto o modificato.
La cartella `test/` è montata nel container, quindi i test si modificano senza ricostruire
l'immagine; le modifiche al codice dell'applicazione invece richiedono il rebuild (automatico
senza `IMAGE`).

## Scrivere un test

- I dati si creano nel test con gli helper di `test/test_helper.rb` (`create_group`,
  `create_user`, `create_fond`, `create_unit`, `login`): ogni test gira in una transazione
  annullata alla fine. Nessun dato reale nei file di test (il repository è pubblico).
- Un test che verifica una correzione dovrebbe fallire sul codice precedente: per provarlo si
  possono montare i file vecchi con `DOCKER_TEST_ARGS="-v /percorso/file_vecchio.rb:/usr/src/app/app/...:ro"`.
- `test_helper.rb` si rifiuta di partire se il database non si chiama `*_test`.
