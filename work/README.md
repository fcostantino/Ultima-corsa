# Studio monopattino

Apri studio.blend in Blender 4.3.2 per modificare la scena. Per rigenerare il modello originale dalla radice del repository usa `blender -b -P work/model.py -- hero side rear wheel close`. Il comando sovrascrive garage/rider.glb e genera work/rider.blend e cinque PNG in garage.

Importa garage/project.godot con Godot 4.8. Trascina per ruotare la vista, fai clic o usa le frecce per cambiare inquadratura e usa la rotella per lo zoom. Le cinque viste automatiche si acquisiscono con `godot --path garage --resolution 900x1125 -- --capture` dopo l'importazione. Serve un display grafico.

Studio statico. Mancano rig animato, fisica e controllo di guida. Il test CI usa il renderer Compatibility su Linux. Non misura prestazioni Android.

## Kinki

La scena principale apre lo studio con Kinki. Avvia la prova separata con `godot --path garage ride.tscn`. Usa le frecce e spazio per la spinta continua, R per ripartire, oppure i cinque comandi touch. Il tratto da 100 m riparte automaticamente. Posa fissa, inclinazione del mezzo e rotazione delle ruote, urti semplificati sui paletti. La prova automatica si esegue con `godot --headless --path garage -s check_ride.gd` dopo l'importazione. Crediti e istruzioni di conversione in garage/CREDITS.md.
