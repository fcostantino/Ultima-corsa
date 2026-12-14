# Ultima Corsa per Android

Godot 4.3 stable, renderer GL Compatibility, viewport 960 × 540 in orizzontale. La simulazione opera a 60 tick al secondo anche quando il rendering è limitato a 30 fps.

## Progetto

- `drive.gd` integra velocità, aderenza, angolo di sterzo e turbo.
- `city.gd` gestisce corsie, attraversamenti, vigili e collisioni relative con i tram. `route.gd` usa Dijkstra sul grafo inverso delle strade ammesse.
- `shift.gd` gestisce regole e cronometraggio indipendentemente dal disegno.
- `district.gd` disegna la città con primitive CanvasItem. Le luci sono trasparenze sovrapposte. `sound.gd` genera in memoria motore, aria, campanello, impatti e accompagnamento.
- `main.gd` collega input, navigazione, camera, menu e record in user://ticinese_real.cfg.

Grafica, icona e suoni sono generati dal codice originale del progetto o disegnati in SVG. Il carattere è quello integrato in Godot.

## Verifiche

Con Godot 4.3 disponibile nel PATH, dalla radice esegui

```sh
godot --headless --path godot --script res://tests/bake.gd
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/block.gd
godot --headless --path godot --script res://tests/traffic.gd
godot --headless --path godot --script res://tests/circuit.gd
godot --headless --path godot --script res://tests/resume.gd
godot --headless --path godot --script res://tests/context_test.gd
godot --headless --path godot --script res://tests/smoke.gd
```

Il pilota automatico invia direzioni, gas e frenate al modello di guida. Il test di integrazione usa anche eventi touch distinti e una sequenza di trascinamento. La registrazione in `tests/ride.gd` usa la scena principale e salta i tratti tra le riprese guidandoli fuori campo. La cadenza del filmato è imposta e non costituisce un benchmark.

Su desktop usa WASD o frecce, Spazio per gas o avvio, Ctrl per frenare, Maiusc per il turbo e M per la mappa.

## Export

Il primo comando di verifica prepara le sei risorse audio prima dell’export per evitare la sintesi all’avvio su Android. Quando mancano, la versione di sviluppo genera gli stessi suoni all’avvio. Installa i template 4.3, JDK 17 e Android SDK. Configura i percorsi in Editor Settings → Export → Android. Esegui dalla cartella godot

```sh
godot --headless --export-debug Android ../Ultima-Corsa.apk
apksigner verify --verbose ../Ultima-Corsa.apk
```

La pipeline controlla che le librerie native siano esclusivamente arm64-v8a. La firma è per test. Prima della distribuzione su store occorrono chiavi di produzione e verifiche su hardware fisico.

## Prova su dispositivo

1. Verifica il primo avvio in modalità aereo e il ritorno dopo un cambio app.
2. Tieni una direzione, passa dal gas al turbo e solleva solo il dito destro. Controlla la frenata davanti al cinema e la leggibilità dei binari.
3. Completa il turno, riprova e riapri l'app per controllare la persistenza dei record.
4. Confronta tempi per fotogramma dopo almeno un turno, in particolare al passaggio del tram. Gli obiettivi sono 16,7 ms su fascia media e 33,3 ms col limite ridotto. Questi valori richiedono verifica su telefono.

## Dati e approssimazioni

© [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). Il file ticinese.gd, database derivato sotto [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/), contiene l’estratto semplificato dell’11 dicembre 2026. Riquadro geografico da 9.1687 E, 45.4431 N a 9.1879 E, 45.4597 N. Coordinate locali in metri da nord-ovest, arrotondate. Le coordinate vengono ruotate e scalate a 18 unità per metro.

- NODES contiene est, sud e tipo di attraversamento (0, 1 o 2 per semaforo). SEGS contiene partenza, arrivo, indice in NAMES, senso unico, velocità di gioco e strada principale.
- Sono esclusi i tratti non connessi, molte vie di servizio e gli accessi privati. Le geometrie semplificate non codificano tutte le restrizioni di svolta, ZTL e ordinanze. Dove manca maxspeed si usano 30 km/h o 50 sulle arterie principali e secondarie. Il limite massimo del gioco è 50.
- BUILDINGS contiene piani (tre se assenti) e coppie di coordinate. RIVERS e RAILS descrivono acqua e binari. Il 3 percorre il tratto modellato di Corso San Gottardo. Fermata, frequenza, densità pedonale e turni dei vigili sono simulati.
