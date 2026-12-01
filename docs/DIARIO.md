# Diario di lavoro

Una voce per ogni compito: data, cosa è stato fatto, cosa resta aperto.

## 2026-12-01 — Fase 0, passo 0: scheletro del progetto

- Fatto: progetto Godot 4.7 (renderer Compatibility), cartelle di `CLAUDE.md`, `docs/DESIGN.md`, scena `scenes/main.tscn` ancora vuota.
- Aperto: nell'export del design mancano i diagrammi (ciclo dei tipi, zone, ciclo di combattimento, piano a 4 fasi con i gate). I gate delle fasi 1-3 vanno riscritti a parole prima della fase 1.
- Prossimo: passo 1, arena, camera e domatore.

## 2026-12-01 — Fase 0, passo 1: arena, camera e domatore

- Fatto: pavimento a griglia di 200×200 unità, domatore (capsula bianca) che si muove con WASD e si ferma al bordo, camera fissa in diagonale che lo segue. Angolo, distanza e apertura della camera sono in `data/config/camera.tres`; HP e velocità del domatore in `data/config/tamer.tres`; lato dell'arena in `data/config/arena.tres`. Scena di prova: `scenes/tests/test_tamer.tscn`.
- Verificato da riga di comando: nessun errore di script, velocità 6 unità/s, schermo largo 24 unità al centro (32 in alto, 19 in basso, perché la camera è prospettica).
- Aperto: gli HP del domatore esistono ma non si vedono ancora (l'overlay arriva al passo 2). I numeri di domatore, arena e camera sono proposte iniziali, non vengono dal design.
- Prossimo: passo 2, sistema Tempo e overlay di debug.

## 2026-12-01 — Fase 0, passo 2: sistema Tempo e overlay di debug

- Fatto: sistema Tempo (`scripts/systems/time.gd`) che possiede `sim_speed` e la comunica agli altri sistemi con un segnale; tasto F1 che la porta a 0.15 e ritorno; overlay di debug con fps, HP del domatore, `sim_speed`, tempo reale e tempo di gioco. Le due velocità sono in `data/config/time.tres`. Scena di prova: `scenes/tests/test_time.tscn`.
- Deciso da Davide: con il tempo rallentato rallenta anche il domatore.
- Verificato da riga di comando: nessun errore di script; il domatore passa da 6 a 0,9 unità/s con F1 e torna a 6; l'overlay continua a tempo reale; `Engine.time_scale` resta a 1.
- Aperto: l'overlay non mostra ancora il numero di nemici (arriva con l'orda al passo 3). Da decidere prima del passo 4: se i nemici si spingono tra loro, cosa succede a 0 HP; prima del passo 6: se il Golem blocca i nemici.
- Prossimo: passo 3, l'orda.
