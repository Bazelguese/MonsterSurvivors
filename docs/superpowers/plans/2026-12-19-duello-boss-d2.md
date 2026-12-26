# Duello col boss, passo D2 (regole degli elementi) — piano di lavoro

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nel duello di prova valgono le regole degli elementi: Squilibrio e boss a terra, segni e reazioni, contrattacco, All-Out, Focus dal boss a terra.

**Architecture:** tutto dentro `DuelSystem` (`scripts/systems/duel.gd`), che resta l'unico a decidere; le viste ascoltano i segnali nuovi. I numeri nuovi in `data/config/duel.tres`, quelli dell'All-Out riusati da `data/config/all_out.tres`.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati `.tres`.

**Spec:** `docs/PIANO_BOSS.md`, sezione 5 (Debolezze, Squilibrio, a terra; Segni e reazioni; Il Focus nel duello; All-Out) e sezione 10, passo D2.

## Global Constraints

- Regole di `CLAUDE.md` (dati fuori dal codice, segnali, GDScript tipizzato, mai `Engine.time_scale`, niente pannelli fissi ai lati dell'HUD).
- Fuori da D2: famiglie delle mosse (D3), regia e disegni delle mosse (D4), collegamento alla partita (D5), `docs/DESIGN.md` (D6), regole di carica delle classi.
- Prova: `tools/godot.sh --headless --path . res://scenes/tests/test_boss_duel.tscn -- --check --quit-at-end` → "Duello col boss: tutto come previsto (N controlli)."

## Regole fissate (valgono per tutti i compiti)

- **Danno** = `roundi(base * potenza * debolezza_o_resistenza * a_terra * vulnerabile)`; `a_terra` = `downed_damage_multiplier` (1.5) se il boss è a terra, `vulnerabile` = `vulnerable_multiplier` (1.3) se lo è.
- **Squilibrio:** barra da `BossData.stagger_hits` (5). +1 per ogni *mossa* sulla debolezza e per ogni contrattacco, mai mentre è a terra. Piena → a terra: Focus + `focus_per_knockdown` (25).
- **A terra.** Caduto nel turno del giocatore: salta il suo turno (dura `attack_gap_seconds`), si rialza all'inizio del turno del giocatore dopo. Caduto nel proprio turno (contrattacco): gli attacchi e i colpi che restano saltano, resta a terra per tutto il turno del giocatore dopo, si rialza all'inizio del suo turno e attacca. Quando si rialza: barra vuota e più lunga di `stagger_growth` (1).
- **Segno:** ogni colpo (attacco base, mossa, contrattacco) lascia il segno del suo elemento, uno solo; dura fino alla fine del turno del giocatore del giro dopo (`giro + 1`).
- **Reazione:** una *mossa* di elemento diverso dal segno fa scattare la reazione di quella coppia (`chart.reactions`): danno `reaction_damage` (20, con a terra e vulnerabile), il segno si consuma e la mossa non ne lascia uno nuovo. Effetto in più dalla tabella `reaction_rules` di `duel.tres` (`DuelReactionRule`: reazione → `NONE`, `VULNERABLE`, `BURN`, `DAZED`):
  - `VULNERABLE`: danno ×1.3 fino alla fine del giro dopo;
  - `BURN`: `burn_damage` (8) all'inizio dei prossimi `burn_turns` (2) turni del boss, anche se li salta;
  - `DAZED`: nel prossimo turno in cui attacca, anelli e finestre × `dazed_multiplier` (1.5).
- **Contrattacco:** parati *tutti* i colpi di un attacco, colpisce da solo il primo mostro il cui elemento prende la debolezza del boss (altrimenti il primo): danno base × `counter_damage_multiplier` (2), lascia il segno, non fa reazioni, +1 Squilibrio.
- **All-Out:** carica iniziale `DuelSetup.all_out_charge`, + `charge_per_technique` (10) a ogni mossa, massimo `charge_max` (100). Piena, nel turno del giocatore: danno = somma degli attacchi base dei mostri (base × potenza) × `damage_multiplier` (3), × `downed_multiplier` (2) se il boss è a terra (al posto dell'1.5), × vulnerabile; carica a zero; il turno del giocatore finisce. Non riempie lo Squilibrio e non lascia segni.

## Review Focus

1. Il boss cade per l'ultima azione del terzo mostro: salta il turno e non resta a terra due turni.
2. Contrattacco che manda a terra il boss a metà del suo turno: nessun colpo dopo, nessun anello che resta a schermo.
3. Colpo che uccide per la reazione, per la bruciatura o per il contrattacco: vittoria subito, niente altro dopo.
4. Mossa dello stesso elemento del segno: niente reazione, il segno si rinnova.
5. All-Out premuto quando non è carico, o nel turno del boss: ignorato.
6. Boss a terra che viene colpito sulla debolezza: la barra non si muove.

## Compiti

### Task 1: Squilibrio e a terra
**Files:** `scripts/resources/boss_data.gd`, `duel_config.gd`, `data/bosses/rampasso.tres`, `data/config/duel.tres`, `scripts/systems/duel.gd`, `scripts/ui/boss_duel_test.gd`
**Produces:** `signal stagger_changed(hits: int, maximum: int)`, `signal boss_downed(down: bool)`.
- [ ] Controlli (falliscono): barra 0/5 all'avvio; mossa sulla debolezza +1, attacco base e mossa neutra no; alla quinta `boss_downed(true)`, Focus +25, danni ×1.5 nelle offerte e nei colpi; a terra la barra non sale (RF 6); il turno del boss è saltato (nessun `boss_attack_started`) e al giro dopo `boss_downed(false)` con barra 0/6; caduta col terzo mostro (RF 1).
- [ ] Codice, prova verde, commit.

### Task 2: Segni e reazioni
**Files:** `scripts/resources/duel_reaction_rule.gd` (nuovo), `duel_config.gd`, `duel.tres`, `duel.gd`, prova.
**Produces:** `signal mark_changed(element: TypeData)`, `signal reaction_triggered(reaction: ReactionData, damage: int, effect: int)`, `signal boss_status_changed(vulnerable: bool, burn_turns: int, dazed: bool)`, `signal burn_ticked(damage: int)`; `choices_offered` prende un ottavo argomento `reactions: PackedStringArray` (nome della reazione che la voce farebbe scattare, o vuoto).
- [ ] Controlli (falliscono): segno dopo attacco base e dopo mossa; scadenza a fine turno del giro dopo; Acqua poi Fuoco = Vapore, 20 danni, segno consumato, boss frastornato (anello di Zampata 1,35 s, parata riuscita a 0,17 s); Acqua poi Metallo = Ruggine, vulnerabile (danni ×1.3 fino a fine giro dopo); Fuoco poi Natura = Incendio, 8 danni all'inizio di due turni del boss; stesso elemento: niente reazione (RF 4); attacco base su segno diverso: niente reazione; reazione che uccide (RF 3); anteprima nelle offerte.
- [ ] Codice, tabella delle 28 reazioni, prova verde, commit.

### Task 3: Contrattacco
**Produces:** `signal counter_resolved(fighter: int, element: TypeData, damage: int, matchup: int)`.
- [ ] Controlli (falliscono): Zampata parata → contrattacco della medusa (Acqua, 31 = 10×1.02×2×1.5), segno d'Acqua, barra +1; schivata o un colpo preso: niente; con la barra a 4/5 il contrattacco su Zampata manda a terra, Morsi non parte, il boss resta a terra nel turno del giocatore e si rialza e attacca al suo (RF 2); contrattacco che uccide (RF 3).
- [ ] Codice, prova verde, commit.

### Task 4: All-Out
**Files:** `scripts/resources/duel_setup.gd`, `data/duel/prova_squadra.tres` (carica 60), `duel.gd` (export `all_out: AllOutConfig`), `scenes/boss_duel.tscn`, prova.
**Produces:** `signal all_out_changed(charge: float, maximum: float)`, `signal all_out_resolved(damage: int)`, `func on_all_out_chosen() -> void`.
- [ ] Controlli (falliscono): carica 60 all'avvio, +10 a mossa, non oltre 100; non carico o nel turno del boss: ignorato (RF 5); carico: 117 danni (39×3), 234 col boss a terra, carica a zero, gli altri mostri non agiscono, tocca al boss.
- [ ] Codice, prova verde, commit.

### Task 5: Viste, suoni, partite intere, chiusura
**Files:** `duel_hud.gd`, `duel_stage.gd`, `sounds.gd`, `scenes/boss_duel.tscn`, `project.godot` (niente tasti nuovi: l'All-Out usa `all_out`, Q), prova, `docs/DIARIO.md`, `CLAUDE.md`.
- [ ] Hud: barra dello Squilibrio e segno nel riquadro del boss; stati del boss; barra dell'All-Out e "Q: ALL-OUT" quando è carico; nelle righe il foglietto della reazione; scritte "A TERRA!", "REAZIONE: nome", "CONTRATTACCO!", "ALL-OUT". Stage: boss sdraiato a terra, scatto di chi contrattacca e di tutta la squadra nell'All-Out. Suoni riusati.
- [ ] Bot: usa l'All-Out appena è carico. Partite intere: chi para vince, chi schiva vince in non più di 10 giri e in più giri di chi para, chi non preme perde.
- [ ] Tutte le scene partono; fotogrammi guardati; video; diario; commit, push, pull request in bozza.
