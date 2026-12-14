# Studio monopattino

Apri studio.blend in Blender 4.3.2 per modificare la scena. Per rigenerare il modello originale dalla radice del repository usa `blender -b -P work/model.py -- hero side rear wheel close`. Il comando sovrascrive garage/rider.glb e genera work/rider.blend e cinque PNG in garage.

Importa garage/project.godot con Godot 4.8. Trascina per ruotare la vista, fai clic o usa le frecce per cambiare inquadratura e usa la rotella per lo zoom. Le cinque viste automatiche si acquisiscono con `godot --path garage --resolution 900x1125 -- --capture` dopo l'importazione. Serve un display grafico.

Studio statico. Mancano rig animato, fisica e controllo di guida. Il test CI usa il renderer Compatibility su Linux. Non misura prestazioni Android.
