# Ultima Corsa — Godot mobile

Progetto Godot 4 per Android, orientamento orizzontale. È un gioco arcade top-down: guida tra le strade, schiva il traffico e completa tre consegne prima che finisca il turno.

## Aprirlo

1. Installa Godot 4.3 o più recente.
2. Importa `project.godot` dal Project Manager.
3. Premi **F6/F5** per giocare da tastiera.

## Comandi

- **WASD / frecce**: guida
- **Shift**: turbo (consuma energia, si ricarica)
- **E / spazio**: consegna quando sei sulla fermata
- **Touch**: frecce, turbo e consegna sullo schermo

## Android

1. Installa i template di esportazione della stessa versione di Godot. Configura Android SDK e Java 17 in **Editor Settings → Export → Android**.
2. In **Project → Export**, seleziona il preset **Android** già incluso ed esporta una build di debug. Il preset genera un APK per ARM64.
3. Da GitHub Actions, scarica l’artefatto **Ultima-Corsa-Android** di una build riuscita. L’APK di debug è da provare sul telefono, non da pubblicare sul Play Store.

Test rapido con Godot 4.3 dalla radice del repository:

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/smoke.gd
```
