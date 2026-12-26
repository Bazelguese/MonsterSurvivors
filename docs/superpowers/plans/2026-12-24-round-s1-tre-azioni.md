# Il round a tre azioni (S1) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nel duello col boss il domatore ha 3 azioni a round: far agire un mostro o dare un ordine ne costa una, l'All-Out niente, e il round si chiude quando si vuole.

**Architecture:** il conto delle azioni sta in `DuelSystem` (`_actions_left`), che lo annuncia con un segnale; `DuelOrders` lo consulta per dire quali ordini si possono dare e perché no. La schermata riceve tutto dai segnali. Vale solo con gli ordini accesi e `actions_per_round` sopra zero: con uno dei due spento il duello è quello di oggi, quindi le prove che spengono gli ordini non cambiano.

**Tech Stack:** Godot 4.7, GDScript tipizzato, scene di prova in `scenes/tests/`.

**Spec:** `docs/PIANO_CLASSI.md` (sezioni 2, 4, 6 e 8), approvato da Davide il 2026-12-24.

## Global Constraints

- 3 azioni per tutte le classi e con qualsiasi numero di mostri; ogni mostro al massimo una volta a round; al massimo un ordine a round.
- L'All-Out non costa azioni, non usa l'ordine del round, non chiude il round, non segna nessun mostro come "ha agito".
- Le azioni avanzate si perdono. Il round passa da solo solo se non c'è più niente da fare; con l'All-Out pronto aspetta.
- Mosse, effetti degli ordini, interventi, tasto a tempo e numeri del boss non cambiano (l'equilibrio è S3).
- I numeri stanno in `data/`, mai negli script. GDScript tipizzato, nomi in inglese, commenti brevi in italiano. Sistemi e schermata si parlano solo a segnali.
- Un'informazione nuova del duello va aggiunta a `test_duel_hud`; niente copre gli occhi del boss.
- Commit in italiano, uno per compito, sul ramo `claude/cool-bardeen-3h7jel`. Nessun nome di modello nei file.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`. La prima volta serve `tools/godot.sh --headless --path . --import`. `test_boss_duel` vuole anche `--check`.

## Review Focus

1. **Soccorri dato con l'ultima azione:** il mostro si rialza ma non può agire; la carta deve dirlo prima. (Task 1)
2. **Azioni finite e All-Out appena diventato pronto** (la terza mossa lo riempie): il gioco aspetta, l'All-Out si può lanciare, si può passare, e non si resta mai bloccati. (Task 1)
3. **Un ordine che aspetta una mossa dato come ultima azione** (Punta il debole, Stesso elemento): non servirebbe a niente, quindi non si può dare e dice perché. (Task 1)
4. **Azioni rimaste ma nessuno che possa agire** (KO, o il Cacciatore coi suoi due mostri): tocca al domatore se un ordine serve, altrimenti si passa da soli. (Task 1)
5. **L'All-Out batte il boss a metà round:** il duello finisce, non torna nessuna scelta. (Task 1)

---

### Task 1: Le regole delle azioni

**Files:**
- Modify: `scripts/resources/duel_config.gd`, `data/config/duel.tres`, `scripts/resources/duel_order_data.gd`, `data/duel_orders/*.tres`
- Modify: `scripts/systems/duel.gd`, `scripts/systems/duel_orders.gd`
- Test: `scripts/ui/duel_orders_test.gd` (scena `test_duel_orders.tscn`); `scripts/ui/duel_relics_test.gd` la eredita

**Interfaces:**
- Consumes: niente di nuovo.
- Produces:
  - `DuelConfig.actions_per_round: int` (0 = come prima) e `DuelConfig.counts_actions() -> bool` (vero se `orders and actions_per_round > 0`)
  - `DuelSystem.actions_changed(left: int, total: int)` segnale (total 0 = non si contano); `DuelSystem._actions_left: int`; `DuelSystem.spend_action() -> void`
  - in `who_can_act_changed` il valore **2** = "non ha agito, ma le azioni sono finite" (costante `DuelSystem.NO_ACTIONS: int = 2`); la voce del domatore vale sempre 1 quando si contano le azioni
  - `DuelOrderData.needs_everyone: bool` (vero solo in `strategist.tres`)
  - `DuelOrders.can_speak() -> bool`: il domatore si può scegliere

- [ ] **Step 1: Adattare la prova.** In `duel_orders_test.gd` aggiungere `var _actions: int = 3`, che `_new_duel` scrive in `config.actions_per_round` prima di `tweak`. I gruppi "Insieme" (l'ordine che nel gioco si spegne) e "Spento" girano con `_actions = 0` e poi lo rimettono a 3. In "Dati" le voci attese diventano `["All-Out", <ordine di classe>, "Concentrati", "Soccorri", "Passa al boss"]`, senza l'ordine di classe per lo Stratega; la squadra senza classe non ha più `LAST_BOOST`. In "Giro" e "All-Out" i controlli che dicono "l'ordine è in più", "l'All-Out chiude il turno" e "l'All-Out aspetta l'ordine" si sostituiscono con quelli dello step 2.

- [ ] **Step 2: Scrivere i controlli nuovi**, gruppo `"Azioni"` → `_check_actions()`, con le funzioni che la prova ha già (`_act`, `_order`, `_row`, `_last`, `_turn`, `_next_round`, `_kill`):

```gdscript
# 4 mostri: tre agiscono, il quarto resta fuori; carica vuota e Focus pieno = passa da solo
_same(_last("actions_changed"), [3, 3], "si parte con tre azioni")
# dopo _act(0,0), _act(1,0):
_same(_last("actions_changed"), [1, 3], "ne resta una")
# dopo _act(2,0):
_same(_turn(), DuelSystem.Side.BOSS, "azioni finite: tocca al boss anche se il quarto non ha agito")
# dopo _next_round():
_same(_last("actions_changed"), [3, 3], "il round dopo tornano tre")
# 3 mostri, Concentrati, poi due mostri:
_same(_turn(), DuelSystem.Side.BOSS, "un ordine e due mostri: il terzo resta fuori")
# secondo ordine nello stesso round
_same(_row(Kind.FOCUS).reason, "un ordine a round", "un solo ordine a round")
# chiudere prima, con 3 azioni: il domatore ha sempre "Passa al boss"
_same(_rows()[-1].text, "Restano 3 azioni: si perdono.", "passare dice cosa si perde")
# All-Out a carica piena, dopo _act(0,0)
_same(_last("actions_changed"), [2, 3], "l'All-Out non costa azioni")
_check(_duel._can_act(1) and _duel._can_act(2) and not _duel._can_act(0), "e non toglie il turno a nessuno")
_check(not _duel._orders.given and _row(Kind.FOCUS).usable, "né l'ordine")
_check(_duel._state == State.CHOOSING and _turn() == DuelSystem.Side.PLAYER, "si continua a scegliere")
# Review Focus 2: carica a cui manca la terza mossa, tre mosse
_check(_duel._state == State.ORDERING and _row(Kind.ALL_OUT).usable, "azioni finite e All-Out pronto: si aspetta")
_same(_row(Kind.FOCUS).reason, "azioni finite", "gli ordini no")
_same((_last("who_can_act_changed")[0] as PackedByteArray)[3], DuelSystem.NO_ACTIONS, "il quarto mostro è fermo, non ha agito")
# lanciandolo: danno, poi tocca al boss da solo; passando: tocca al boss e la carica resta
# Review Focus 1: due mostri hanno agito, il terzo KO, resta un'azione
_check(_row(Kind.RESCUE).effect.ends_with("ma in questo round non agisce"), "Soccorri con l'ultima azione lo dice")
# Review Focus 3: con un'azione sola
_same(_row(Kind.WEAK_NOTCHES).reason, "serve un'azione anche per la mossa", "un ordine da solo non serve")
# Review Focus 4: 2 mostri che hanno agito, un'azione, Focus non pieno / Focus pieno
_check(_duel._state == State.ORDERING, "tocca al domatore")
_same(_turn(), DuelSystem.Side.BOSS, "nessun ordine utile: si passa da soli")
# Review Focus 5: boss con 1 di vita, All-Out
_check(_duel.is_over() and _count("choices_offered") == offers, "vinto con l'All-Out: nessuna scelta dopo")
# ultima azione
_check(_duel.is_last_action(1), "con un'azione sola la mossa è l'ultima, anche se altri potrebbero agire")
```

- [ ] **Step 3: Lanciarla e vederla fallire.** `test_duel_orders` → errore di script o righe `[NO]` nel gruppo Azioni.

- [ ] **Step 4: Dati.** `actions_per_round = 3` in `duel.tres` (nello script vale 0, gruppo "Ordini del domatore"). `needs_everyone = true` in `strategist.tres`: `DuelOrders._init` non mette in elenco un ordine così quando si contano le azioni. Testi delle carte: All-Out "Attacca tutta la squadra insieme. Non costa azioni. Serve la carica piena."; a Concentrati, Punta il debole, Soccorri e Stesso elemento si aggiunge in fondo " Costa 1 azione." Aggiornare i commenti di `DuelOrderData` e di `DuelOrders` che dicono "in più rispetto alle azioni dei mostri".

- [ ] **Step 5: `duel.gd`.**
  - `_begin_player_turn`: `_actions_left = config.actions_per_round` se si contano, e `actions_changed`; il segnale parte anche in `start` (0, 0 se non si contano).
  - `spend_action()`: toglie 1 (mai sotto 0) ed emette; non fa niente se non si contano. La chiamano `_next_in_action` insieme a `_acted[_actor] = 1`, e `DuelOrders.spend` per un ordine vero.
  - `_can_act`: vuole anche `_actions_left > 0` quando si contano. `is_last_action`: vero anche con `_actions_left <= 1`.
  - `_emit_who_can_act`: 1 / 0 / `NO_ACTIONS`; per il domatore `_orders.can_speak()`. `on_fighter_selected` e `_can_pick` usano `can_speak()`.
  - **All-Out:** contando le azioni non guarda `_orders.given`, non chiama `_orders.spend(null)`, `_land_all_out` non riempie `_acted`, e un segno `_striking_all: bool` dice a `_next_in_action` di non segnare il mostro scelto e di andare a `_offer_or_pass(true)`.
  - `rescue_fighter` resta com'è: chi si rialza può agire se resta un'azione.

- [ ] **Step 6: `duel_orders.gd`.**
  - `can_speak()`: sempre vero se si contano le azioni e l'elenco non è vuoto; altrimenti `can_order()`.
  - `has_usable()` e `_row_of` contando le azioni: per tutti tranne l'All-Out, "un ordine a round" se `given`, poi "azioni finite" se `_actions_left == 0`, poi per gli ordini che aspettano una mossa (`WEAK_NOTCHES`, `SAME_ELEMENT`) "serve un'azione anche per la mossa" se `_actions_left == 1`; solo dopo i motivi di oggi. `has_usable` non si ferma su `given`, perché l'All-Out può servire ancora.
  - `rows()`: "Passa al boss" c'è sempre contando le azioni; testo "Nessuna azione rimasta." / "Resta 1 azione: si perde." / "Restano N azioni: si perdono."
  - Soccorri con `_actions_left == 1`: all'effetto si aggiunge ", ma in questo round non agisce".

- [ ] **Step 7: Lanciare** `test_duel_orders`, `test_duel_relics`, `test_duel_moves`, `test_boss_duel -- --check`. Atteso: "tutto come previsto" in tutte e quattro. Se una prova dei cimeli conta mosse oltre la terza, si dà `_actions = 0` in quel punto e si annota nel diario quale cimelio non può più scattare.

- [ ] **Step 8: Commit** "Duello: tre azioni a round, ordini che costano e All-Out gratis".

### Task 2: La schermata

**Files:**
- Modify: `scripts/ui/duel_hud_state.gd`, `duel_hud.gd`, `duel_squad_strip.gd`, `duel_roster.gd`, `scenes/boss_duel.tscn`
- Test: `scripts/ui/duel_hud_test.gd` (gruppo `orders`)

**Interfaces:**
- Consumes: `actions_changed(left, total)`, il valore `NO_ACTIONS`, `rows()` di Task 1.
- Produces: `DuelHudState.actions_left: int`, `DuelHudState.actions_total: int`; `DuelHud.on_actions_changed(left: int, total: int) -> void`.

- [ ] **Step 1: Controlli nuovi** in `_check_orders` (2, 3 e 4 mostri) e `_check_order_flow`:

```gdscript
_reads("%s: le azioni vicino al domatore" % who, "azioni", "squad")
_reads("%s: quante azioni" % who, "3 azioni, un ordine a round", "roster")
_check("%s: tre segni accesi" % who, _hud.state.actions_left == 3 and _hud.state.actions_total == 3)
# dopo l'ordine e un mostro
_reads("l'ultima azione", "1 azione", "roster")
_check("dopo un ordine Q resta promesso", _seen("Q: LANCIA"))
# 4 mostri, tre hanno agito, All-Out pronto
_reads("il quarto non ha agito", "azioni finite", "roster")
_check("e non è segnato come se avesse agito", not _hud.state.has_acted(3))
_reads("si può passare", "Passa al boss", "fan")
```

  I controlli di "Tutti insieme" e di "al prossimo giro" si tolgono da `_check_order_flow` (l'ordine attivo si prova con "Stesso elemento" dello Specialista). Restano `_all_inside`, `_apart`, `_check_places` dopo ogni momento.

- [ ] **Step 2: Vederli fallire** (`test_duel_hud -- --only=orders`).

- [ ] **Step 3: Implementare.** Collegare `actions_changed` a `Ui/DuelHud` in `boss_duel.tscn`. Nella casella del domatore, nel turno del giocatore e con `actions_total > 0`: riga bassa "azioni" con tre rombi (`_notches`, raggio 6, oro), al posto della barriera, che in quel turno diventa un cartellino. Nel roster la riga del domatore dice "N azioni, un ordine a round" (o "N azione, …"; con l'ordine già dato "N azioni, ordine dato"). `idle_reason`: `NO_ACTIONS` → "azioni finite". Senza azioni contate i testi restano quelli di oggi.

- [ ] **Step 4: Lanciare** `test_duel_hud`, `test_duel_live`, `test_duel_help`. Atteso: tutto come previsto. Poi due foto con `xvfb-run` (`--moment=owide3` e `owide4 --shot=<file>`) e **guardarle**: rombi leggibili, niente che si tocca.

- [ ] **Step 5: Commit** "Duello: le tre azioni si vedono".

### Task 3: Scena dell'All-Out e bot

**Files:**
- Modify: `scripts/ui/duel_moments_test.gd`, `scripts/ui/duel_moments.gd` (solo se il controllo nuovo fallisce), `scripts/ui/duel_autoplay_bot.gd`, `scripts/ui/duel_balance_test.gd`

**Interfaces:**
- Consumes: `counts_actions()`, `_actions_left`, `rows()` di Task 1.

- [ ] **Step 1: Controllo nuovo in `_check_all_out`** con gli ordini accesi, 3 e 4 mostri, dopo un mostro che ha agito: lanciato l'All-Out si aspetta `choices_offered` invece di `turn_changed`; `_settled()` vero entro 0,8 s; durata fra 2 e 4 s; la talpa sottoterra torna sotto; poi un mostro agisce e la sua scena parte normalmente (`action_resolved` arriva). Gli ordini si rispengono subito dopo aver aperto il duello successivo, come fa `_give`.

- [ ] **Step 2: Lanciarlo.** Se le figure non tornano al posto senza il cambio di turno, si rimandano a casa in coda a `all_out_landed` con `stage.later(config.all_out_seconds, ...)`.

- [ ] **Step 3: Il bot dell'equilibrio.** In `_choose` l'All-Out parte appena è pieno se si contano le azioni (oggi aspetta `not given`). Funzione nuova `_spare() -> bool`: vero se non si contano le azioni o se le azioni rimaste sono più dei mostri che possono agire. L'ordine di classe si dà solo se `_spare()`; Concentrati se `_spare()` o se il Focus è sotto 25; Soccorri sempre. In `_order` l'All-Out passa da `_give` come oggi.

- [ ] **Step 4: Il bot della partita automatica.** "Passa al boss" si sceglie solo se nessun mostro può agire; altrimenti si torna ai mostri con D. L'ordine di classe si dà solo se le azioni sono più dei mostri che possono agire (il bot ascolta `actions_changed`). Q appena la carica è piena.

- [ ] **Step 5: Misurare** con 2, 3 e 4 mostri, in parallelo: `test_duel_balance -- --way=2 --duels=40 --squad=N`. Prima di S1 era: 2 mostri 88% in 8,1 giri; 3 mostri 100% in 6,5; 4 mostri 100% in 4,8. Non ci sono soglie da passare: i numeri nuovi vanno nel diario, si correggono a S3. Nessun "Duello fermo".

- [ ] **Step 6: Commit** "Duello: scena dell'All-Out a metà round e bot che contano le azioni".

### Task 4: Prova generale e documenti

**Files:**
- Modify: `docs/DESIGN.md` (Il boss: duello a turni), `docs/DIARIO.md`, `docs/PIANO_CLASSI.md` (S1 fatto), `CLAUDE.md`

- [ ] **Step 1: Tutte le prove del duello**, quattro alla volta (19 scene; le lunghe sono `duel_acts` e `duel_help_scenes`), più `test_zones_checks -- --only=trip` e `--only=lair`. Atteso: "tutto come previsto" e zero `SCRIPT ERROR` in ogni log.
- [ ] **Step 2: Un duello vero coi tasti**, 4 mostri: `test_autoplay -- --duel --class=specialista --boss-at=20 --seconds=400 --quit-at-end`. Atteso: "DUELLO FINITO", nessun `SCRIPT ERROR`, round con al massimo 3 azioni.
- [ ] **Step 3: Documenti.** In `DESIGN.md` la tabella degli ordini, "Focus e All-Out" e il punto 1 dello scheletro diventano le regole di adesso; S1 segnato fatto in `PIANO_CLASSI.md`; diario con le misure e cosa resta; in `CLAUDE.md` le regole per chi tocca il duello (`actions_per_round`, `counts_actions`, `NO_ACTIONS`).
- [ ] **Step 4: Commit, push, un revisore nuovo su tutto il ramo**, correzioni. Poi a Davide: come provarlo (schermata della squadra, tasto B) e cosa guardare.
