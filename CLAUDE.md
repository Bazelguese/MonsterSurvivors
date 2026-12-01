# Monster Survivors — istruzioni per Claude Code

Questo file viene letto all'inizio di ogni sessione. Contiene le regole del progetto: seguile sempre.

## Il progetto

Un monster taming in stile Vampire Survivors, sviluppato in **Godot 4** (ultima versione stabile 4.x) con **GDScript**.
Il giocatore è un domatore con 3 mostri che combattono da soli contro un'orda; tenendo premuto un tasto (Focus) il tempo rallenta e il giocatore mira e mette in coda le tecniche dei mostri.

Il design completo è in `docs/DESIGN.md`. È la fonte di verità per regole e numeri: leggilo prima di implementare qualunque sistema. Se il design non copre un caso, chiedi invece di inventare.

## Con chi lavori

Davide progetta, non programma. Quindi:

- Spiega cosa fai in parole semplici, senza dare per scontato il gergo tecnico.
- Alla fine di ogni compito digli **esattamente come provarlo** in Godot: quale scena aprire, quali tasti premere, cosa dovrebbe vedere.
- Prima di una decisione che cambia il design o l'architettura, chiedi. Per i dettagli tecnici interni decidi tu e spiega in una riga cosa hai scelto.
- Se qualcosa non funziona e lui ti descrive un problema, chiedi i messaggi di errore dal pannello Output/Debugger di Godot.

## Fase attuale

**Fase 0 — Base tecnica: chiusa il 2026-12-01.** Gate superato sul PC di Davide (300 nemici a schermo a 60 fps; il test è `scenes/tests/test_gate.tscn`).

**Fase 1 — Il cuore: Focus. In corso.** Piano a passi approvato da Davide il 2026-12-01: è in `docs/DIARIO.md`, alla voce "Piano della fase 1", insieme alle domande ancora aperte.
Contenuto: ruota delle tecniche, mira con raggio e gittata, coda di 3, `sim_speed`. Ancora forme segnaposto, nessuna arte.
Gate per passare alla fase 2: in 10 run il Focus si usa da solo ogni 15-30 s, senza restare sempre acceso.

Decisioni di Davide che superano `docs/DESIGN.md` (il design non è ancora stato aggiornato: non "correggerle" per riallinearle al documento):

- **Focus a interruttore** (2026-12-01): il tasto Focus (Spazio) apre e richiude il Focus, non va tenuto premuto. A Focus aperto il tempo rallenta al 15%.
- **Costo del Focus** (2026-12-01): aprire e chiudere è gratis. Ogni tecnica confermata costa 25 Focus. Non c'è più il consumo di 25 al secondo.
- **Coda** (2026-12-01): dopo una tecnica la ruota resta aperta; se ne mettono in coda fino a 3, una per mostro; si esce con Spazio e partono in ordine.

Fasi successive, dal diagramma "piano del prototipo" del design:

- **Fase 2 — Squadra e tipi.** Doppi tipi, knockdown, 3 classi con il loro All-Out, ondate tipizzate, level-up. I 6 mostri come forme colorate per tipo. Gate: vincono sia una squadra monotipo sia una mista, con classi diverse.
- **Fase 3 — Élite, patto e arte.** Élite, patto di reclutamento, boss a doppio tipo. Pipeline AI completa sui 6 mostri, style bible applicata. Gate: i 6 mostri sembrano della stessa mano, anche in mezzo all'orda.
- **Poi:** decisione su pagina Steam e demo.

Non implementare sistemi delle fasi successive (tipi e debolezze, knockdown, classi, All-Out, ondate tipizzate, level-up, élite, patto, arte) finché Davide non dice che la fase in corso è chiusa. Quando una fase si chiude, aggiorna questa sezione.

## Regole di architettura (non negoziabili)

1. **I dati stanno fuori dal codice.** Mostri, tecniche, tratti, tipi e ondate sono `Resource` personalizzate salvate come file `.tres` in `data/`. Per aggiungere un mostro si crea un file di dati, non si scrive codice. I numeri di bilanciamento non vanno mai scritti dentro gli script.
2. **Il tempo del gioco non è il tempo del motore.** Un sistema Tempo possiede `sim_speed` (1.0 normale, 0.15 in Focus). Orda, proiettili, cooldown ed effetti moltiplicano il loro delta per `sim_speed`. UI, cursore e anteprime usano il delta reale. Non usare mai `Engine.time_scale`.
3. **L'orda non è fatta di nodi.** I nemici sono array di dati (posizione, velocità, HP, tipo, stato) aggiornati in un unico ciclo e disegnati con un `MultiMeshInstance3D`. Collisioni tramite griglia spaziale, non tramite la fisica di Godot. Niente nodo per nemico.
4. **Camera fissa, sprite come quad rivolti alla camera.** La camera non ruota. Nessun billboard.
5. **Proiettili in un pool**: creati all'avvio e riutilizzati, mai istanziati e distrutti a ogni colpo.
6. **Un sistema per file.** I sistemi comunicano tramite segnali, non leggendo le variabili l'uno dell'altro.
   Eccezione decisa da Davide il 2026-12-01: l'orda offre poche **funzioni di domanda** (`nearest_enemy_position`, `hit_first_enemy`) che gli altri sistemi possono chiamare, perché un segnale non può restituire una risposta. Nessuno legge o modifica direttamente i dati dell'orda. Prima di aggiungere altre funzioni di questo tipo, chiedi.
7. **GDScript tipizzato** (`var hp: int`, `func f(x: float) -> void`), nomi in inglese nel codice, commenti brevi in italiano dove serve.

## Struttura delle cartelle

```
data/          file .tres (monsters/, techniques/, types/, waves/)
scripts/
  systems/     un file per sistema: run, time, tamer, squad, horde, combat, progression
  resources/   definizioni delle Resource (monster_data.gd, technique_data.gd, ...)
  ui/          HUD e overlay di debug
scenes/
  main.tscn    la scena di gioco
  tests/       una scena di prova per ogni sistema
docs/
  DESIGN.md    il design (non modificarlo senza chiedere)
  DIARIO.md    il diario di lavoro (lo aggiorni tu)
```

## Come lavorare

- **Compiti piccoli.** Un sistema o una funzione alla volta. Prima di iniziare un compito grande, scrivi un piano a passi e aspetta l'ok.
- **Scena di test** per ogni sistema nuovo, in `scenes/tests/`, prima di collegarlo al gioco.
- **Overlay di debug** sempre attivo in sviluppo: fps, numero di nemici, Focus, carica dell'All-Out (quando esisteranno).
- **Verifica prima di dire "fatto".** Se l'eseguibile di Godot è disponibile da riga di comando, aprilo in modalità headless per controllare che il progetto si carichi senza errori di script. Se non puoi verificarlo, dillo.
- **Git**: un commit per ogni compito che funziona, con un messaggio chiaro in italiano. Se qualcosa si rompe si torna indietro.
- **Diario**: a fine compito aggiungi due righe in `docs/DIARIO.md` (data, cosa è stato fatto, cosa resta aperto).

## Grafica nel prototipo

Solo forme segnaposto: capsule, sfere, quad colorati. Colori per tipo: Fuoco rosso, Natura verde, Terra marrone/ocra, Acqua blu. Il domatore bianco. Gli alleati con un contorno o un alone che li distingua dall'orda.
