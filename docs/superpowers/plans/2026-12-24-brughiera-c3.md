# Brughiera, pezzo C3: il gigante nella tana

*Regole approvate: `docs/PIANO_TANA.md`. Chiesto da Davide il 2026-12-24 ("Unisci e fai il gigante"). Solo la parte "prova 2" della sezione 6: gigante, orda rada, zampata, apertura, 10 tacche, caduta, duello che comincia col boss a terra. Spazzata, mossa della linea, rabbia a metà barra e sbucare alle 20:00 sono della prova 3.*

## Pezzi

1. **Dati** (`zones_config.gd`, gruppo "Il gigante"; `tools/moor_data.py`: tana larga 22).
2. **Zampa e braccio** (`tools/moor_art.py`: `art/moor/giant_paw.png`, `giant_arm.png`).
3. **Regole** (`zones_giant.gd`, `ZonesGiant`): fasi, orologi, zampata, tacche, ultima orda, caduta. Parla solo a segnali.
4. **Disegno** (`zones_giant_view.gd`) con lo shader del boss del duello; **barra** (`zones_giant_hud.gd`).
5. **Agganci spenti nel gioco vero**: `Tamer.on_fence_changed`, `CameraRig.on_shared_changed` e `on_shaken`, `RunSystem.on_clock_held`, `DuelGate.on_boss_floored`, `DuelSetup.boss_starts_down`.
6. **Duello**: `DuelSystem.start` col boss a terra, entrata apposta (`DuelMoments`).
7. **Prove**: gruppo `giant` in `zones_checks.gd`, `lair` e `trip` adattati, partita automatica che lo combatte, foto, equilibrio (`test_duel_balance -- --floored`).

## Scelte di Claude (il progetto non le dice)

- A zampa piantata conta ogni mossa che fa danno e la cui area tocca la zampa, una volta sola per lancio (segnale `shot_landed`), anche se colpisce un attimo dopo (creature, aghi, trappole). Scudi, barriere, cure, potenziamenti ed esche no. L'All-Out per ora non fa tacche.
- A zampa piantata i mostri le corrono addosso: senza, metà delle mosse (quelle attorno al mostro o da vicino) non ci arrivava e con 2 mostri servivano 3 minuti.
- La zampa non si alza a raffica in corso: chi apre il Focus in tempo ha tutta la sua raffica.
- Ogni zampata schivata dà 15 Focus: senza, chi entra a Focus zero resta bloccato per minuti.
- Nel Focus la mira dice "Prende la zampa: +1 tacca" (o +2) e la camera tiene dentro anche la zampa; le tacche stanno in basso, in mezzo.
- La camera sta a 32 di distanza e 36 gradi (il progetto diceva circa 27): da più vicino la testa del gigante, alto 9, usciva dallo schermo.
- L'ultima orda ha un numero: 260, al massimo 95 in campo. Finita quella, resta lui.
- Dalla conferma l'orologio delle 20:00 si ferma e il boss non cresce più; dalla conferma non ci si può allontanare dalla tana, e dentro non si esce.
- Se il domatore si allontana, il gigante cammina piano verso di lui.
- Il danno dei colpi segue la crescita già decisa del boss (85%-100%).
- F7 nella brughiera porta davanti alla tana aperta (premuto di nuovo salta al duello): serve per provarlo subito.
