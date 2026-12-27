# Interfaccia I6: la prima schermata

**Spec:** `docs/superpowers/specs/2026-12-26-interfaccia-brughiera-design.md` ("Prima schermata"), bozzetto `docs/bozze/interfaccia/8_prima_schermata.jpg`.
**Via libera di Davide:** 2026-12-27, "Va bene, fai I6".

## Cosa fa

Gli otto mostri in fila al tramonto, in ombra; quello guardato fa un passo avanti ed entra in luce. Tre passi: chi viene con te, la sua passiva e le mosse, la tua classe (stessa scena, col domatore nelle tre versioni). Invio va avanti, Esc indietro. Le prove si aprono con P.

## Pezzi

| File | Compito |
|---|---|
| `scripts/ui/squad_select.gd` (`SquadSelect`) | regole, memoria, tasti, mouse, segnali (gli stessi di prima) |
| `scripts/ui/first_state.gd` (`FirstState`) | la fotografia di cosa c'è da mostrare |
| `scripts/ui/first_page.gd` (`FirstPage`, estende `MenuPage`) | tutte le scritte e i posti da cliccare |
| `scripts/ui/sunset_stage.gd` (`SunsetStage`) | cielo, sagome, mostri e domatori, e come si muovono |
| `scripts/ui/first_screen_config.gd`, `data/config/first_screen.tres` | misure e tempi |
| `shaders/dusk_sky.gdshader`, `shaders/dusk_figure.gdshader` | il tramonto; ombra, filo di luce e colori di una figura |
| campo `pitch` di `MonsterData` | come combatte ogni linea, in una frase (nel bozzetto c'era) |

Cambiano `ZonesSquadSelect` (un mostro solo), `TamerView` (fermo oltre che girante), le prove che sceglievano la squadra coi tasti.

## Regole (scelte di Claude, dove la spec non dice)

- **Un tasto diretto porta al suo passo:** 1-8 al primo, Q E R F al secondo, Z X C al terzo. Così un tasto non cambia mai una cosa che non si vede, e chi sa già cosa vuole fa "1, Z, Invio".
- **Invio porta al primo passo a cui manca qualcosa**, e se non manca niente all'ultimo parte.
- **Brughiera:** quello in luce è quello che parte. **Arena e canyon:** Invio mette in squadra chi è in luce, chi è scelto resta illuminato a metà; Esc toglie l'ultimo.
- **Guardando le classi non si perde nessuno:** chi non ci sta resta fuori solo se si parte o si torna a scegliere i mostri.
- **La passiva ora si cambia anche da tastiera** (W e S): prima solo col mouse.
- "Cambia il primo" dalle offerte riapre il primo passo.

## Passi

- [x] Shader, scena, configurazione
- [x] Stato, pagina, regole
- [x] Prova `test_squad_screen` rifatta, prove che scelgono la squadra aggiornate
- [x] Foto, filmato
- [x] Tutte le prove, documenti, PR
