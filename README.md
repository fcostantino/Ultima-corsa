# Ultima Corsa · Il parchetto

Demo di guida libera per Android ARM64, Godot 4.3. Si parte direttamente con il monopattino. Nessun login, profilo, storia o obiettivo. La versione narrativa rimane nella cronologia del branch al commit 81e7c17e.

- Tieni GAS e punta lo stick nella direzione voluta. Puoi girarti da fermo. Il freno ha precedenza sul gas.
- Tocca il nome di un mezzo per fermarti e cambiarlo sul posto. Prova il monopattino nel parco, la fat e-bike tra i coni e il Booster Spirit lungo i binari.
- A nord si trovano le botteghe e lo slalom, a sud il canale. La pausa permette di tornare al parco.
- Su desktop usa W e S, frecce laterali, 1–3, P e R.

Il quartiere è una composizione originale ispirata a Milano. La bottega è una libera interpretazione di un minimarket di via Padova. Il ciclomotore è un'illustrazione ispirata al modello citato, senza marchi. Le quattro tavole in godot/free sono state generate con OpenAI per questa demo. Il suono di rotolamento e i rumori meccanici sono sintetizzati localmente.

## Verifica

Dalla radice del progetto con Godot 4.3

```sh
godot --headless --path godot --editor --import
godot --headless --path godot --script res://tests/free_test.gd
godot --path godot --write-movie giro.avi --fixed-fps 30 --quit-after 1080 --script res://tests/free_movie.gd
```

La registrazione usa lo stesso modello di guida con comandi simulati. Il progetto precedente conserva i suoi test e l'attribuzione della cartografia in godot/README.md. La demo attiva non usa quel tracciato.
