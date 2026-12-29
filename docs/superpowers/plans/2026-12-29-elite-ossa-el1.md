# EL1: un élite intero con le ossa (il furetto)

**Approvato da Davide il 2026-12-29** ("Approvo, fai EL1"). Progetto: `docs/superpowers/specs/2026-12-29-elite-con-le-ossa-design.md`. **Fatto il 2026-12-29.** Lavora la sessione stessa, un pezzo alla volta; prima la prova, poi il codice.

**Obiettivo:** l'élite del furetto si muove con le sue ossa dalla nascita alla fine, senza che cambi una regola.

## Come è fatto
- **`HordeBones`** (`scripts/systems/horde_bones.gd`), un pezzo dell'orda. Sa quali élite hanno un corpo (`on_bodies_changed`). A ogni fotogramma, dopo i conti e prima di mandare il disegno, dice come sta ognuno (`elite_poses_told(poses, seconds)`: un `ElitePose` per élite) e lascia nel riquadro **solo i segni** (verde della tinta = -1).
- **`EliteBones`** (`scripts/systems/elite_bones.gd`), nodo in `scenes/main.tscn`. Un `EliteBody` per élite; ascolta anche `EliteAttacks`. Numeri in `data/config/elite_bones.tres`: `lines` dice per quali linee vale (in EL1 il furetto; vuoto = tutte).
- **`EliteBody`** (`scripts/ui/elite_body.gd`): sceglie il passo, carica, colpisce, trasale, cade, si rialza.
- **Shader** `elite_body.gdshader`: la corruzione, più lampo, mira, scuro a terra, pietra, luci e trasparenza. Quello che serve anche all'orda sta in due pezzi in comune (`enemy_seen.gdshaderinc`, `enemy_stone.gdshaderinc`).
- **`ReturnFigure`** parte dalla posa svenuta invece che dal cartoncino steso, se c'era un corpo.

## Cosa non deve cambiare
Le impronte dell'orda; l'orda senza corpi (canyon, prove a parte) disegnata come prima; F6 rimette tutto com'era; nelle scene ferme (tana, caduta, evoluzione) per ora torna il disegno intero.

## I pezzi, in ordine
1. **Due movimenti nuovi di Fioretto** (`tools/rig_fioretto.py`): `prowl`, il passo pesante a 1,6 unità al secondo, e `tail`, la spazzata di coda per Tail Sweep. Controlli della vetrina e fogli verdi.
2. **Shader in comune** e `elite_body`: l'orda deve restare identica pixel per pixel.
3. **`HordeBones`, `EliteBones`, `EliteBody`**, i dati e i collegamenti.
4. **`ReturnFigure`** dalla posa svenuta.
5. **Prova** `scenes/tests/test_elite_bones.tscn`: nascita, posto e misura uguali all'orda, passo che non pattina, il colpo che arriva col segno, balzo, tacca, a terra, si rialza, battuto, patto, fuga, segni, tinta, pietra, F6, scene, due élite insieme, chi muore mentre carica.
6. Impronte, prove vicine, video, documenti.

## Casi da non dimenticare
- Chi muore, o va a terra, mentre carica: niente colpo a vuoto, cade da lì.
- Chi è steso quando arriva il colpo mortale: non cade due volte.
- Il tempo a terra si allunga mentre si sta già rialzando: torna giù.
- Lo scheletro non è ancora letto quando l'élite nasce: si vede il disegno intero, mai niente.
- La telecamera gira durante la caduta, e il gioco è fermo (Focus, pausa): resta nella posa.
