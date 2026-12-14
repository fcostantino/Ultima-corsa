# Studio monopattino

Apri studio.blend in Blender 4.3.2 per modificare la scena. Per rigenerare il modello originale dalla radice del repository usa `blender -b -P work/model.py -- hero side rear wheel close`. Il comando sovrascrive garage/rider.glb e genera work/rider.blend e cinque PNG in garage.

Importa garage/project.godot con Godot 4.8. Avvia studio.tscn per ispezionare i modelli. Trascina per ruotare la vista, fai clic o usa le frecce per cambiare inquadratura e usa la rotella per lo zoom. Le cinque viste automatiche si acquisiscono con `godot --path garage studio.tscn --resolution 900x1125 -- --capture` dopo l'importazione. Serve un display grafico.

Studio statico. Il modello nello studio è in posa fissa. La scena Pista applica il movimento durante la guida. Il test CI usa il renderer Compatibility su Linux. Non misura prestazioni Android.

## Prova A · Pista

Il progetto garage si avvia in ride.tscn. Due rettilinei da 100 m e due curve da 18 m di raggio. Per mantenere il controllo con due pollici, la direzione di fondo segue il circuito. Il giocatore sceglie la traiettoria laterale e la velocità. Il tempo finale include 1,5 s per ogni varco mancato. Il record resta sul dispositivo.

- Trascina sulla metà sinistra. Il punto iniziale del dito diventa il centro dello sterzo. Rilascia per smettere di spostarti lateralmente.
- Tieni GAS oppure SPINTA. Scorri verticalmente tra i due comandi senza staccare il dito. Il freno prevale su entrambi.
- Da tastiera usa le frecce, spazio per la spinta e R per ripartire.
- FPS mostra il contatore in gioco. AUDIO silenzia o riattiva gli effetti.
- L'inclinazione, la forcella e le deformazioni di Kinki sono procedurali. Il contatto con un paletto riduce la velocità. Il circuito non simula traffico o fisica stradale libera.

Dalla radice del repository con Godot 4.8 esegui `godot --headless --path garage --editor --import`, poi `godot --headless --path garage -s check_ride.gd`. Il video usa work/run_video.gd con tocchi simulati e registrazione a passo fisso. Il frame rate del filmato non misura quello del telefono.

L'APK usa il pacchetto com.fcostantino.ultimacorsa.pista. La chiave di debug viene generata nella singola build. Una build successiva firmata con una chiave diversa richiede di rimuovere la precedente Pista e ne perde il record. La vecchia demo Ticinese rimane separata. Vedi garage/CREDITS.md per Kinki.
