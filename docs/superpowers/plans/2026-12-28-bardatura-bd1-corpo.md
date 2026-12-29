# BD1, il corpo della Bardatura: piano

**Goal:** il modello 3D vero della Bardatura, con otto segni in tre stadi, da guardare in una vetrina e in foto nella brughiera. Niente entra nella partita.

**Spec:** `docs/superpowers/specs/2026-12-28-bardatura-design.md`. Approvato da Davide: "Approvo, fai BD1" (si costruisce qui, di fila).

**Architettura:** un forno in Python scrive il corpo (`bard.glb`, con le ossa) e otto segni (`sign_<linea>.glb`, stesse ossa). Nel gioco sono due figure sotto lo stesso scheletro: cambiare mostro in corsa vuol dire cambiare solo la seconda e i colori della luce. *(La spec diceva "un modello solo": due costano un disegno in più e rendono il cambio immediato. Scelta di Claude.)*

## Regole che valgono per tutto
- Al massimo 4500 triangoli, corpo più segno più ricco. Ogni pezzo di ferro è rigido: un osso solo.
- Mai viola, mai occhi rossi. Niente corna, niente bocca. Le ali del colibrì restano chiuse.
- Schiena larga quanto basta alla posa del domatore di oggi (`SADDLE` di `tamer_moves.py` non si tocca), domatore a grandezza 1.
- La luce è nel tessuto come valore da 0 a 1 e la colora lo shader con la scala dell'elemento.

## File
| File | Compito |
|---|---|
| `tools/bard_model.py` | Il forno: comandi, controlli, scrittura |
| `tools/bard_body.py` | Ossa, forme e tessuto della Bardatura |
| `tools/bard_signs.py` | Gli otto segni: forme e colori |
| `tools/bard_moves.py` | Le pose (in BD1: ferma, allungata, raccolta; i movimenti veri in BD2) |
| `art/bard/`, `data/bard/` | Quello che scrive il forno |
| `scripts/resources/bard_sign_data.gd`, `bard_model_config.gd` | I dati |
| `scripts/systems/bard_model.gd`, `scenes/bard_model.tscn` | La figura nel gioco (`wear(segno, stadio)`, `seat()`, `pose(nome)`) |
| `shaders/bard_model.gdshader` | Ferro col tessuto e luce che scorre |
| `scripts/ui/bard_model_test.gd`, `scenes/tests/test_bard_model.tscn` | Vetrina nella brughiera, foto e prova |

## Compiti
- [x] **1. Il forno del corpo.** Controlli: triangoli, ogni pezzo di ferro su un osso solo, facce girate in fuori, zoccoli a quota zero nella posa ferma, la luce mai fuori dai pezzi che la coprono sopra e davanti alla sella, larghezza sotto la sella. Si guarda con `--preview`.
- [x] **2. Gli otto segni.** Controlli: solo ossa del segno, triangoli, nessun colore viola o rosso acceso dove ci sono occhi, niente davanti al domatore più alto del suo petto.
- [x] **3. La figura nel gioco.** Controlli nella prova: gli otto segni e i tre stadi si vestono; cambiare segno non lascia niente del precedente; la coda dello stadio 3 è più grande dello stadio 1; il domatore sta sulla sella e guarda dove guarda lei, in otto versi; nessun errore di shader o di script.
- [x] **4. Foto nella brughiera** da 20, 45 e 70 gradi e a tutte le ore, tavola e video del giro per Davide; diario, CLAUDE.md.

## Da tenere d'occhio
- Da dietro e dall'alto (la vista di chi gioca) si devono leggere groppa e coda, non il muso.
- Metallo e Aria sono chiari: non devono sembrare la stessa cosa.
- Terra e Fulmine sono gialli tutti e due.
- Il tasso è rosa: di notte non deve sembrare l'orda viola.
- Il Fuoco non deve sembrare un nemico: occhi gialli.
