# Regia del duello, passo G3: la schermata nuova — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** sostituire riquadri e lista del duello con ventaglio, targa del boss, striscia della squadra e misure in basso a destra, senza perdere nessuna informazione.

**Architecture:** `DuelHud` resta l'unico che ascolta i segnali e legge i tasti; scrive tutto in un `DuelHudState` e lo fa disegnare a quattro pezzi (`DuelFan`, `DuelBossPlate`, `DuelSquadStrip`, `DuelMeters`), figli creati da lui. Ogni pezzo deriva da `DuelHudPart`, che annota ogni scritta disegnata e dove (`shown_texts()`): è così che la prova sa che cosa si legge davvero. La scena manda la punta sullo schermo con un segnale nuovo.

**Tech Stack:** Godot 4.7, GDScript tipizzato, `ElectricUi`.

**Spec:** `docs/PIANO_REGIA_DUELLO.md`, sezioni 4 e 8.

## Global Constraints

- Danno e costo sempre visibili per tutte le mosse; ruolo, reazione e nota intera sulla voce scelta (W/S). 1-6 lanciano subito.
- Segno unico delle altre voci, in quest'ordine: CHIUDE, reazione, debolezza, resistenza, riposo, Focus che manca.
- Il ventaglio regge 6 voci. "Su chi?" usa lo stesso ventaglio.
- Mentre una mossa si gioca restano solo vita del boss e squadra; nei colpi forti due bande nere.
- Gli occhi del boss mai coperti nella scelta. 2, 3 e 4 mostri. Il duello va anche senza scena.
- Posizioni, misure e tempi in `data/config/duel_hud.tres` (`DuelHudConfig`); dentro i pezzi restano solo gli scarti fra una scritta e l'altra.
- Colori degli elementi e forme da `ElectricUi`. Nessuna scritta sotto i 15 pixel.
- Fuori: numeri e suoni all'impatto, coreografie (G4); entrata, tagli, finale (G5).

## L'elenco delle informazioni di oggi, e dove vanno

| Oggi | Dove va |
| --- | --- |
| Boss: nome, vita n/n, Squilibrio a tacche o "A TERRA" | targa in alto a destra, sempre |
| Boss: due elementi | targa, seconda riga |
| Segno; stati dell'elemento, vulnerabile, brucia (n), frastornato, resta (n) | foglietti a destra, sotto la targa |
| "In campo": trappole, mosse che restano, creature | foglietti a destra, dopo gli stati |
| "Giro N — tocca a te" | in alto a sinistra |
| Nome dell'attacco del boss; "Il boss è a terra: salta il turno" | in alto a sinistra |
| Nome del mostro di turno, contatore della linea (nome e tacche) | grande ai suoi piedi |
| "A / D: fai agire X o Y" | sotto il nome |
| Voci: numero, nome, danno, costo o "gratis" | tutte le strisce |
| Voci: elemento, ruolo, reazione, nota intera | voce scelta |
| Voci: CHIUDE!, reazione, DEBOLE!/resiste, riposo, Focus che manca | tutti sulla voce scelta, uno sulle altre |
| Voce che non si può usare; voce accesa perché chiude | striscia spenta; bordo e segno accesi |
| "Su chi?": bersagli, chi non si può scegliere, Indietro | ventaglio |
| Squadra: nome, vita n/n, KO, scudo, "(sotto)", bersaglio "!" | caselle in basso a sinistra |
| Domatore: vita n/n, "scudo: annulla un colpo", barriera n | casella del domatore |
| "Squadra potenziata" | sopra le caselle |
| Focus n/n, All-Out n/n, "Q: LANCIA L'ALL-OUT" | in basso a destra |
| Tasti (scelta, turno del boss, fine) | riga in basso a destra |
| Scritte volanti (danni, DEBOLE!, PARATA!, CURA...) | uguali |
| VITTORIA / SCONFITTA coi tasti | uguale |

In più rispetto a oggi: "ha già agito", contatore di tutti, "tieni INVIO: più veloce" durante le scene.

## Review Focus

1. Cambiare mostro o voce in fretta mentre il ventaglio si sta aprendo: il cursore e la voce lanciata devono essere quelli scritti.
2. Nomi e note più lunghi del gioco (18 lettere; note con quattro pezzi): dentro la carta, leggibili.
3. Molti stati e molte cose in attesa insieme: nessuna tolta di nascosto, nessuna sopra il ventaglio o gli occhi.
4. Ricominciare (R) a metà mossa: bande e pezzi nascosti non restano com'erano.
5. Duello senza scena (nessuna àncora mai arrivata): il ventaglio sta comunque in un posto leggibile.

---

### Task 1: Targa del boss, squadra, misure

**Files:** create `scripts/resources/duel_hud_config.gd`, `data/config/duel_hud.tres`, `scripts/ui/duel_hud_state.gd`, `duel_hud_part.gd`, `duel_boss_plate.gd`, `duel_squad_strip.gd`, `duel_meters.gd`, `duel_hud_test.gd`, `scenes/tests/test_duel_hud.tscn`; modify `scripts/ui/duel_hud.gd`.

**Interfaces — Produces:**
- `DuelHudPart.setup(state: DuelHudState, config: DuelHudConfig)`, `refresh()`, `shown_texts() -> Array[Dictionary]` (`{text, rect}` in pixel dello schermo; vuoto se nascosto), `area() -> Rect2`.
- `DuelHud.shown_texts() -> PackedStringArray`, `DuelHud.part_rects() -> Dictionary[String, Rect2]` (`boss`, `chips`, `squad`, `meters`, `fan`, `name`), `DuelHud.state: DuelHudState`.

- [ ] Prova rossa `_check_bars`: coi segnali veri di un duello e con valori forzati, ogni riga dell'elenco che riguarda boss, squadra, domatore, Focus, All-Out e tasti si trova in `shown_texts()`; con 2, 3 e 4 mostri le caselle stanno nello schermo e non si toccano; con segno, 6 stati e 5 cose in attesa ci sono tutti e restano sopra `fan_top`.
- [ ] Costruire i pezzi finché è verde. Commit.

### Task 2: Il ventaglio e il nome ai piedi

**Files:** create `scripts/ui/duel_fan.gd`; modify `duel_hud.gd`, `duel_stage.gd` (segnale `front_anchor_changed(at: Vector2)`, 0-1, a ogni fotogramma in cui cambia), `scenes/boss_duel.tscn`, `data/config/duel_stage.tres` (inquadratura della scelta).

**Interfaces — Produces:** `DuelHudState.sign_of(row: int) -> String`; `DuelHud.on_front_anchor_changed(at: Vector2)`; `DuelFan.row_rect(row: int) -> Rect2`.

- [ ] Prova rossa `_check_fan`: per ogni voce numero, nome, danno, costo; spostando il cursore su ognuna si leggono elemento, ruolo, reazione, nota intera e tutti i segni; ordine dei segni; 6 voci dentro lo schermo, sopra la striscia, sotto gli occhi del boss, senza coprire il centro della punta; tutte le 90 mosse: nota non più piccola di 15; "su chi?"; tasti 1-6 lanciano la voce col suo numero anche a ventaglio in apertura.
- [ ] Costruire. Rivedere l'inquadratura della scelta. Commit.

### Task 3: I momenti

**Files:** modify `duel_hud.gd` e i pezzi; `duel_hud_test.gd`, `duel_sizes_test.gd`, `boss_duel_test.gd`.

- [ ] Prova rossa `_check_moments`: durante la mossa si leggono solo vita del boss e squadra; bande con CHIUDE!, All-Out e contrattacco e non con un colpo qualunque; tornano via; R a metà mossa rimette tutto; nel turno del boss nome dell'attacco e tasti.
- [ ] Costruire. Aggiornare le due prove che leggono i pezzi vecchi, senza togliere controlli (nella scelta: ventaglio, nome e targa contro figure e occhi, con 2, 3 e 4 mostri). Commit.

### Task 4: Controllo e documenti

- [ ] Schermate con 2, 3, 4 mostri, 6 voci, "su chi?", turno del boss, colpo forte; guardarle e correggere. Video di un duello intero. Tutte le prove del duello; bilanciamento uguale; nessun SHADER ERROR.
- [ ] `CLAUDE.md` (paragrafo Regia del duello), diario, tabella dei passi, PR. Commit.
