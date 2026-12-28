# Ultima Corsa · Milano

La scena Godot 4.8 usa la base della PR 3, ramo studio/parchetto-3d, commit 9e60900fb261b2d768cf690b645ad20d15fb117e. Riutilizza i due modelli GLB, il calcolo della posa e dell’appoggio del piede, la gestione del tocco e gli effetti sonori. La guida segue una traiettoria assistita, con sterzo laterale, freno, gas e turbo alimentato dalle corone.

## Milano Notte 0.2.0

Sul ramo milano/sfide-navigli importa garage/project.godot con Godot 4.8 e premi F5. Per la vecchia pista apri garage/ride.tscn e premi F6. L’APK di prova usa Vulkan su Android ARM64 e il pacchetto com.fcostantino.ultimacorsa.milano.notte. Può convivere con Milano 0.1.0, con classifiche locali indipendenti.

La scena usa una luce calda che segue il lampione più vicino, ombre di contatto, riflessi calcolati in funzione della camera e un panorama al crepuscolo. Le superfici della città usano un modello di luce semplificato, con texture di facciata, vegetazione e passanti su piani. Il profilo del Duomo è scenografico. Le sei nuove texture sono state generate per il gioco. I fotogrammi e il filmato di verifica provengono dal motore di gioco.

## Sfide proposte

1. Ascanio di notte. Sfida Zeta, un avversario fantasma, su 682 metri di via Ascanio Sforza. Chi perde offre il kebab.
2. Flex in Darsena. Su viale Gorizia prendi 9 corone su 13 in 70 secondi. Il percorso è lungo 612 metri.
3. Ultimo tram. Percorri 614 metri di corso San Gottardo in 62 secondi con al massimo un urto. Il secondo chiude la gara.

Seleziona con le frecce e premi Invio. In gara usa sinistra e destra, su per accelerare, giù per frenare e spazio per il turbo. C cambia la vista, M commuta l’audio, Esc mette in pausa, R riparte. Tab apre e chiude la mappa nel menu. Sul telefono trascina il pollice sinistro e tieni premuti i pedali a destra. Scorri da gas a turbo senza alzare il dito. I record restano sul dispositivo.

## Mappa e grafica

I tracciati provengono dall’estratto godot/ticinese.gd del ramo rebuild/turno-porta-ticinese. In ticinese.json le coordinate sono metri verso est e sud dall’origine 45.4597 N, 9.1687 E. Ogni coppia di nodi consecutivi appartiene al grafo delle strade. Le sfide usano i percorsi anche in senso inverso in un circuito virtuale chiuso. Non sono indicazioni per la circolazione reale. La mappa è visibile dal menu. Palazzi, insegne, illuminazione, tram, larghezze e distanze dalle sponde sono scenografie di fantasia. L’area percorribile è limitata ai tre tracciati.

© OpenStreetMap contributors. https://www.openstreetmap.org/copyright
Dati derivati inclusi con licenza ODbL 1.0. https://opendatacommons.org/licenses/odbl/1-0/
Kinki di Abrazafarolas, CC BY 4.0, adattato per posa, abiti, braccia e texture. https://sketchfab.com/models/463aec0bae364885a908d5434703bbbf · https://creativecommons.org/licenses/by/4.0/
Barlow Condensed. Vedi garage/milano/OFL.txt.

## Test e rigenerazione

Dalla radice del progetto, con Godot 4.8 disponibile nel PATH, esegui i comandi seguenti.

    godot --headless --path garage --editor --import
    godot --headless --path garage -s check_ride.gd
    godot --headless --path garage -s milano/test.gd

I test simulano gli input. Per controllare fluidità, resa visiva e compatibilità occorre una prova grafica sul dispositivo di destinazione.

Le mesh e le texture sono già incluse. Per aggiornare le geometrie esegui i comandi seguenti dalla radice.

    node work/milano_sorgenti/bake.cjs
    python3 work/milano_sorgenti/drawmap.py
    godot --headless --path garage -s ../work/milano_sorgenti/mesh.gd

Il primo comando scrive file binari intermedi in work/milano_sorgenti. Il terzo li converte in scene .scn, suddivise in blocchi da 48 metri. L’atlante è stato disegnato con art.cjs usando @napi-rs/canvas e codificato in WebP a qualità 92. Godot esegue tutto il gioco in GDScript e shader nativi.
