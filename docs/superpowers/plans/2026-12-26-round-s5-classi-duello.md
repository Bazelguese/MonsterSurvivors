# Round S5: le classi nel duello — piano di lavoro

> **Per chi lo esegue:** superpowers:executing-plans, un compito alla volta, ogni controllo visto fallire prima.

**Obiettivo:** le tre classi si giocano in tre modi diversi anche contro il boss: Cacciatore +50% col boss a terra, Specialista +40% a chi rientra, Stratega +120% a una chiusura per ogni compagno in più che ha preparato.

**Come:** un pezzo del duello, `DuelClass` (`scripts/systems/duel_class.gd`, come `DuelOrders` e `DuelBossRule`), tiene chi si è riposato e dice quanto vale la classe; previsione e colpo chiedono a lui, quindi la carta e il danno non possono dire cose diverse. I numeri stanno in `ClassData`, gruppo "Duello col boss", e nessuna regola guarda il nome della classe.

**Progetto:** `docs/PIANO_CLASSI.md`, sezioni 3, 4, 6 e 8.

## Regole
- **A terra** (`duel_downed_bonus` 0.5): moltiplica a parte dal tetto (`open_bonus_cap`). Vale per attacco base, mosse e quello che le mosse lasciano, quando colpisce. Non per l'All-Out, la bruciatura, le scariche, i cimeli e le mosse che tolgono una parte fissa di vita.
- **Rientra** (`duel_return_bonus` 0.4): chi a inizio round era in piedi, è arrivato alla fine senza agire e non è andato KO prima del round dopo. Lo prende il primo di loro che agisce, uno per round, per tutta la sua azione (anche una mossa doppia, l'attacco gratis, quello che la mossa lascia in campo). Agire senza fare danno (Scava, uno scudo) lo consuma. Non si accumula. Uno scoppio in ritardo tiene quello del lancio. Non vale per gli interventi.
- **Preparazioni in più** (`duel_partner_bonus` 1.2): a una chiusura aperta si sommano al +60% tutti gli altri compagni che hanno preparato oltre al primo, con qualsiasi stato. Uno scoppio in ritardo tiene quello del lancio.
- Interruttori: `class_rules` in `duel.tres`, e i numeri a zero.
- All-Out uguale per tutte. "Tutti insieme" resta spento.

## Dove guardare in rilettura
- Un KO nel turno del boss dopo essersi riposati, e un rialzo subito dopo.
- Overclock: la seconda volta della mossa doppia, e la chiusura di chi ha preparato due volte.
- Uno scoppio in ritardo il cui padrone nel frattempo è rientrato, o col boss caduto o rialzato.
- Il boss già a terra al primo giro (la tana della brughiera) e un duello ricominciato con R.
- Una squadra col numero sbagliato di mostri per la sua classe (brughiera: Cacciatore con 4).

### Compito 1: le regole
**File:** `class_data.gd` (i tre campi e `duel_text`), `data/classes/*.tres`, `duel_config.gd` (`class_rules`), `duel_class.gd` (`begin_turn()`, `end_turn()`, `action_done(fighter)`, `fell(fighter)`, `return_bonus(fighter) -> float`, `returning() -> PackedFloat32Array`, `downed_multiplier() -> float`, `extra_preparations(fighter) -> int`, `partner_bonus(fighter) -> float`), `duel.gd`, `duel_moves.gd` (`Placed.returning`, `Placed.partners`). Segnale `returning_changed(bonuses: PackedFloat32Array)`, uno per mostro. **Prova:** `test_duel_classes.tscn` (estende la prova delle mosse).
- [ ] Controlli: Cacciatore (attacco base 1,5 volte, mossa fuori dal tetto, All-Out fermo, bruciatura ferma, scoppio in ritardo guarda quando colpisce); Specialista (primo round niente, riposato +40%, solo il primo di due, non si accumula, Scava lo consuma, KO no, rialzato no, scoppio in ritardo sì); Stratega (20 → 32 → 56, stato sbagliato in più conta, da sole due sbagliate no, stesso mostro due volte conta una); spento; carta = colpo.
- [ ] Vederli fallire, scrivere, vederli passare, commit.

### Compito 2: cosa si legge
**File:** `duel_moves.gd` (note: "+180%: 2 preparazioni", "+60%: è spiazzato, +180% se prepara un altro", "rinforza Flèche"), `duel.gd` ("a terra: +50%", "rientra: +40%" in fondo alla nota), `duel_orders.gd` ("Passa al boss"), `duel_hud_state.gd`, `duel_hud.gd`, `boss_duel.tscn`, `duel_squad_strip.gd` e `duel_name_tag.gd` e `duel_roster.gd` ("RIENTRA +40%"), `duel_boss_plate.gd` ("A TERRA +50%"), `squad_select.gd` (quarta riga, `duel_text`; `bonus_text` comincia con "Nell'orda"). **Prova:** `test_duel_hud.tscn -- --only=classes`, `test_squad_screen`.
- [ ] Controlli con 2, 3 e 4 mostri e i quattro boss, foto guardate, commit.

### Compito 3: provarle, e i bot
**File:** `prova_famiglie.tres` o una squadra nuova da 4, `boss_duel_test.gd` (il tasto B porta tanti mostri quanti ne vuole la classe), `duel_balance_test.gd` (`--no-class`, `--road=1|2`), `duel_autoplay_bot.gd`.
- [ ] Il duello di prova con ogni classe ha 2, 3 e 4 mostri che si aprono le chiusure.

### Compito 4: le misure
- [ ] Tabella 2/3/4 mostri x 4 boss con `monster_hit_by_squad`; Stratega strada 1 contro strada 2; Specialista "un ordine e due" contro "tutti e tre" contro misto; regole accese contro spente. Si ritoccano i numeri del boss, non le regole.

### Compito 5: il resto
- [ ] Prove del duello coi quattro boss; `DESIGN.md`, `PIANO_CLASSI.md`, `CLAUDE.md`, `DIARIO.md`; una rilettura a parte; PR.
