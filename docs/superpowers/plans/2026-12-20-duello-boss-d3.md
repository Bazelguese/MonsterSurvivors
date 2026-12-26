# Duello col boss, passo D3 (famiglie delle mosse) — piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nel duello ogni mossa prende comportamento e danno dalla sua famiglia (Colpo, Raffica, Resta, Controllo, Difesa, Potenziamento), ricavata dal gesto che ha già nei dati.

**Architecture:** la tabella gesto → famiglia (ed effetto → famiglia per le firme, più le correzioni per singola mossa) sta in `DuelConfig`, che sa dire la famiglia di una mossa (`family_of`). `DuelSystem` applica le regole; le viste ascoltano i segnali nuovi.

**Spec:** `docs/PIANO_BOSS.md`, sezione 6.

## Global Constraints

- Regole di `CLAUDE.md`. Fuori da D3: regia e disegni delle mosse (D4), collegamento alla partita (D5), `docs/DESIGN.md` (D6).
- Prova: `tools/godot.sh --headless --path . res://scenes/tests/test_boss_duel.tscn -- --check --quit-at-end`.

## Regole fissate

- **Famiglia.** Dal gesto: colpo su un punto, salto, scatto, linea lunga, cono, onda, colpo singolo → Colpo; pioggia, catena → Raffica; area che resta, trappola, evocazione → Resta; risucchio, esca → Controllo; protezione del domatore, barriera → Difesa; potenziamento → Potenziamento. Le firme (senza gesto) dall'effetto. `move_overrides` corregge una singola mossa.
- **Colpo:** `strike_damage` (30). **Raffica:** lo stesso danno diviso in N colpi (`hits` della mossa, o salti della catena + 1, o `flurry_default_hits` 3; al massimo `flurry_max_hits` 5); conta una volta sola per segno, reazione e Squilibrio. **Resta:** `linger_damage` (15) al lancio, poi `linger_tick_damage` (10) all'inizio dei prossimi `linger_turns` (2) turni del boss, anche se li salta; più mosse si sommano. **Controllo:** `control_damage` (10) e boss frastornato. **Difesa:** nessun colpo; cura `defense_heal_fraction` (0.2) della vita massima se la mossa cura (`heal_fraction` > 0 o effetto REWIND), altrimenti uno scudo che annulla il prossimo colpo che andrebbe a segno. **Potenziamento:** nessun colpo; i colpi della squadra × `boost_multiplier` (1.3) fino alla fine del giro dopo.
- Difesa e Potenziamento costano Focus e caricano l'All-Out come le altre mosse, ma non lasciano segni, non fanno reazioni e non riempiono lo Squilibrio.
- Su tutti i danni contano, come prima, Potenza, debolezza o resistenza, a terra, vulnerabile; in più il potenziamento.

## Review Focus

1. Scudo attivo e colpo parato o schivato: lo scudo resta. Due scudi di fila: non si sommano.
2. Cura a vita piena: non supera il massimo.
3. Mossa che resta lanciata su un boss che poi muore prima dello scatto: niente dopo la vittoria.
4. Mossa di Difesa o Potenziamento con un segno sul boss: il segno resta e non scatta niente.
5. Mossa senza gesto e con un effetto mai visto, o gesto fuori tabella: vale Colpo, senza errori.

## Compiti

### Task 1: famiglie e regole nel sistema
- [ ] Controlli (falliscono): tabella (mosse d'esempio e correzione a mano); offerte con danni e note; Raffica, Resta, Controllo, Difesa (scudo e cura), Potenziamento; i cinque punti del Review Focus.
- [ ] `DuelConfig` (`Family`, tabelle, `family_of`), `DuelMoveOverride`, `duel.tres`, `duel.gd`; prova verde; commit.

### Task 2: viste, squadra giocabile, chiusura
- [ ] Hud: nota della famiglia nelle righe, scritte ("×3", "SCUDO", "CURA", "resta"), scudo e potenziamento accanto alle barre, "resta" fra gli stati del boss. Stage: anello dello scudo, saltello di chi usa una mossa senza colpo. Suoni riusati.
- [ ] Squadra giocabile nuova con tutte e sei le famiglie (`data/duel/prova_famiglie.tres`); quella dei controlli resta di soli Colpi.
- [ ] Tutte le scene partono; fotogrammi; video; diario e `CLAUDE.md`; commit, push, pull request in bozza.
