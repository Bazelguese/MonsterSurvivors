# Round S3: la guardia e l'equilibrio — piano di lavoro

> **Per chi lo esegue:** superpowers:executing-plans, un compito alla volta, ogni controllo visto fallire prima.

**Obiettivo:** nel turno del boss chi nel giro è rimasto fermo interviene a forza piena, chi ha agito a metà; poi i numeri del boss si rimisurano con 2, 3 e 4 mostri contro i quattro boss.

**Come:** un moltiplicatore solo dentro `DuelInterventions.plan_of` (`Plan.factor`, che c'è già per "il prossimo intervento vale una volta e mezza"), così previsione ed esecuzione non possono dire cose diverse. L'equilibrio tocca solo i numeri del boss.

**Progetto:** `docs/PIANO_CLASSI.md`, sezioni 2 ("La guardia"), 6 e 8.

## Regole
- Metà dei numeri: danno tolto, danno fatto, cura, scudo. Restano interi: KO evitato, colpi persi, stati, spinta, Focus, tacche, prezzi, spine, "il prossimo vale di più".
- L'All-Out non toglie la guardia. "Scava" è un'azione. Chi è rialzato con Soccorri e non agisce è fermo.
- Interruttore: `acted_help_share` in `duel.tres` (1 = spenta). Non vale se le azioni non si contano (`counts_actions()`).
- Obiettivi: scegliendo bene si vince circa 9 volte su 10, in 5-9 giri. Si ritoccano vita e colpi del boss, non le regole.

## Dove guardare in rilettura
- "Prende anche gli attacchi che restano", "a ogni attacco che resta" e "il prossimo attacco": tengono la forza di chi li ha fatti.
- Overclock e la guardia insieme (1,5 x 0,5).
- Una squadra da 2, che agisce sempre tutta: aiuta sempre a metà.
- La medusa che si salva, un mostro rialzato, uno sottoterra.
- Frasi con numeri fissi ("−25%") su una carta che vale la metà.
- Quattro mostri: cartellini nelle caselle strette.

### Compito 1: la regola
**File:** `duel_config.gd` (`acted_help_share: float = 1.0`, `guard_on() -> bool`), `duel.tres` (0.5), `duel.gd` (`help_factor(fighter) -> float`, segnale `help_strength_changed(factors: PackedFloat32Array)`, uno per mostro, prima di `interventions_offered`), `duel_interventions.gd` (`Plan.factor` moltiplicato; `Row.halved: bool`). **Prova:** `test_duel_guard.tscn` (estende la prova degli interventi).
- [ ] Controlli: chi ha agito CUT 0,25→0,125, danno 18→9, cura e scudo a metà, colpo perso e stato interi, prezzo intero; chi è fermo pieno; l'All-Out non toglie la guardia; Scava sì; previsione = esecuzione per tutte le 90 mosse a metà; giro nuovo = si riparte; spento o senza conto = come prima.
- [ ] Vederli fallire, scrivere la regola, vederli passare, commit.

### Compito 2: la schermata
**File:** `duel_hud_state.gd` (`help_factors`, `helps_fully(i)`, `helps_half(i)`), `duel_hud.gd`, `boss_duel.tscn`, `duel_name_tag.gd` ("interviene a forza piena" / "interviene a metà: ha già agito"), `duel_fan.gd` ("A metà: " davanti alla frase), `duel_squad_strip.gd` (cartellino "forza piena"), `duel_orders.gd` (frase di "Passa al boss"). **Prova:** `test_duel_help.tscn -- --only=guard`.
- [ ] Controlli con 2, 3 e 4 mostri, scritte intere e senza coprirsi; foto guardate; commit.

### Compito 3: le misure
**File:** `duel_balance_test.gd` (`--rest=N`: N mostri fermi apposta a ogni giro; duelli arrivati a un mostro solo e quanti vinti), `duel.tres` (`monster_hit_by_squad`, e se serve la vita del boss in `tools/boss_data.py`).
- [ ] Tabella 2/3/4 mostri x 4 boss; fermo contro attivo; un mostro solo in piedi; brughiera (`boss_life`) con una squadra salvata.

### Compito 4: il resto
- [ ] Tutte le prove del duello coi quattro boss; `DESIGN.md`, `PIANO_CLASSI.md`, `DIARIO.md`, `CLAUDE.md`; una rilettura a parte; PR.
