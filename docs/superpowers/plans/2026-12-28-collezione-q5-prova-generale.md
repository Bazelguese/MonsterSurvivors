# Partire da soli, la prova generale (Q5): piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** una partita della prova del tasto O, cominciata con un mostro solo, regge fino in fondo: roccaforti, tana e duello, con tutte e tre le classi.

**Architecture:** nessun sistema nuovo. `ZonesFirst` dice quando gli élite vaganti possono partire; il duello impara a stare con un mostro (posto suo, numeri suoi, prove anche con 1); la partita automatica gioca le partite intere e scrive i tempi.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati `.tres`.

**Spec:** `docs/superpowers/specs/2026-12-27-collezione-e-domande-design.md`, sezione 3 (regole del mostro solo e del duello), fine della sezione 4 (la prima roccaforte), passo Q5.

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-28** ("Approvo, sfida dura ma possibile"): contro un mostro solo vale la strada **A**. Questo passo tocca la parte che aveva fermato ("limitati al solo ottenimento, da lì in poi basta"): roccaforti e duello.

Prima di scriverlo ho fatto giocare la partita automatica, per proporti solo quello che serve davvero.

**Quello che va già bene, e non tocco:**

| La prima roccaforte | Da soli, col compagno appena preso | Partita di sempre |
| --- | --- | --- |
| Cacciatore, Scintillo | 69 s | 93 s |
| Specialista, Gocciolo | 53 s | 82 s |
| Stratega, Ciottolo | 56 s | 103 s |

Rifiutando ogni patto, un mostro solo la libera in 116 secondi. Il progetto diceva di darle meno nemici: **non serve più**. La squadra poi si riempie: con attività ed eventi 8-9 patti in un quarto d'ora. *(Una partita per casella: è un'indicazione, la conferma è nel passo 4. Il finto giocatore si cura da solo sotto metà vita.)*

**Quello che non va:**

1. **Un élite può rovinarti la prima cattura.** Gli élite vaganti camminano da subito. Su 200 partite sorteggiate, a circa una creatura su otto ne passa uno accanto nei primi 90 secondi: ha 300 di vita, la creatura 100, e tu sei da solo.
   → **Propongo:** gli élite vaganti stanno fermi al loro posto finché la prima creatura non è presa, rifiutata o scappata. Poi camminano come sempre.
2. **Il duello con un mostro solo non è mai stato preparato.** Funziona fino in fondo, ma il mostro sta di lato, al posto di uno dei due, e nessuna prova lo guarda.
   → **Propongo:** un posto suo, al centro, e tutte le prove del duello anche con uno.
3. **E lì si perde sempre.** Ci si arriva solo rifiutando tutti i patti. Con la squadra vera della partita da soli: 0 duelli vinti su 20 scegliendo bene.
   → **Qui devi scegliere tu** (sotto).

**La scelta: chi arriva al boss con un mostro solo?**

- **A. Una sfida dura ma possibile (consigliata).** Contro un mostro solo il boss ha meno vita e colpisce molto più piano. Provato al volo: con metà della vita e colpi a circa un terzo della forza di oggi si vince 10 volte su 16 scegliendo bene; coi soli colpi più deboli 4 su 16. Punterei a vincere circa metà delle volte. Cambiano due numeri, che valgono solo con un mostro. Chi vuole fare l'eroe solitario ha un motivo per provarci.
- **B. Si perde, e te lo dico prima.** Il boss resta com'è. Più semplice, ma chi rifiuta i patti scopre dopo venti minuti che non poteva vincere.

In tutti e due i casi la tana avverte prima di entrare: *"Hai un mostro solo: nel duello, se va a terra è finita."*

**Alla fine ti porto:** una tabella con le partite intere delle tre classi fino al duello, un video del duello con un mostro solo, e la domanda: *"da soli, la partita regge fino in fondo?"*

**La partita di sempre non cambia.** **Non c'è:** creature sulla mappa (M), suoni nuovi, passaggio della prova a partita vera (lo decidi tu dopo averla giocata).

## Global Constraints

- `scenes/main.tscn` e `scenes/moor.tscn` non cambiano; i collegamenti nuovi stanno in `scenes/moor_solo.tscn`.
- Con 2, 3 e 4 mostri il duello è identico a oggi: posti, inquadrature, numeri.
- Nessun numero di eserciti, guardiani o creature cambia. Se il passo 4 dice che servirebbe, si riferisce a Davide.
- Numeri in `data/`; sistemi solo a segnali; nessuna scritta sotto i 16 punti; nessun genere dato a chi gioca; `docs/DESIGN.md` non si tocca senza chiedere.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`, a gruppi, al massimo tre insieme.

## Review Focus

1. **Si parte senza seguire nessuna traccia e si va alla prima roccaforte:** gli élite devono ripartire quando cade, non restare fermi per sempre. (Task 1)
2. **Si perde e si ricomincia con R mentre erano fermi:** la partita nuova riparte pulita. (Task 1)
3. **Un mostro in campo e uno in riserva o via per un passaggio:** non è "da solo", niente avviso alla tana; ma nel duello, se chi è via non torna, in campo ce n'è uno. (Task 2, 3)
4. **Medusa da sola che si salva, talpa da sola sottoterra, attacco del boss su tutti con un bersaglio solo:** niente blocchi né scena vuota. (Task 2)
5. **Il mostro solo ha già agito e il boss attacca:** interviene a metà forza o si incassa, e la scelta si legge. (Task 2)

---

### Task 1: Gli élite aspettano la prima creatura

**Files:** Modify `scripts/zones_spike/zones_first.gd`, `scripts/zones_spike/zones_errands.gd`, `scenes/moor_solo.tscn`; Test `scripts/zones_spike/zones_solo_checks.gd`

**Interfaces:**
- Produces: `ZonesFirst.roamers_held(held: bool)`, vero finché una delle creature `is_there()`, emesso solo quando cambia; `ZonesErrands.on_roamers_held(held: bool)`.

- [ ] **Step 1: Controlli** nel gruppo `leave` (e `choice`): appena partiti gli élite vaganti dopo 20 secondi di gioco sono a `errand.at`; preso il patto camminano (dopo 5 secondi distano più di 5 unità dal posto); lo stesso dopo un rifiuto con la creatura sparita, e dopo la prima roccaforte senza nessuna scelta; a partita finita il blocco è tolto. Nella scena `moor.tscn` (gruppo `errands` di `test_zones_checks`) camminano da subito come oggi. Aggiornare `EXPECTED`.
- [ ] **Step 2:** lanciarli, devono fallire.
- [ ] **Step 3:** in `_tell()` di `ZonesFirst` emettere `roamers_held`; in `_walk_elites` di `ZonesErrands`, se trattenuti, non si cammina e non ci si azzuffa, ma chi è vicino al domatore entra in campo e combatte come oggi. Collegare in `moor_solo.tscn`.
- [ ] **Step 4:** `test_zones_solo` (sei gruppi), `test_zones_checks -- --only=errands`: 0 sbagliati.
- [ ] **Step 5:** commit "Partire da soli: gli élite vaganti aspettano la prima creatura".

### Task 2: Il duello con un mostro

**Files:** Modify `scripts/resources/duel_stage_config.gd`, `data/config/duel_stage.tres`, `scripts/ui/duel_scenery.gd` (`_find_views` anche con 1), e solo i pezzi che le prove trovano rotti; Test: `duel_sizes_test.gd`, `duel_hud_test.gd`, `duel_help_test.gd`, `duel_alarm_test.gd`, `duel_boss_attacks_test.gd`, `duel_moments_test.gd`, `duel_moods_test.gd`, `duel_orders_test.gd`

**Interfaces:**
- Produces: `places_one: PackedVector3Array` in `DuelStageConfig`; `places(1)` lo restituisce (vuoto = `places_two`, come oggi).

- [ ] **Step 1:** nelle prove elencate gli elenchi `[2, 3, 4]` che girano sulla squadra diventano `[1, 2, 3, 4]`, e `--moment=wide1|pick1|help1|order1` fotografa. Dove un controllo ha senso solo con un compagno (chi copre chi, cambio di mostro con A/D) si salta con 1, dicendolo in un commento. Lanciarle: annotare cosa fallisce.
- [ ] **Step 2:** `places_one`: un posto davanti al domatore, che non copre gli occhi del boss né lui. Correggere il resto un errore alla volta.
- [ ] **Step 3:** controlli nuovi in `duel_orders_test.gd`, con un mostro: dopo la sua mossa resta il domatore, e le azioni che avanzano si passano senza blocchi; KO = sconfitta; la medusa pronta si salva e il duello continua; la talpa sottoterra: il boss attacca il domatore; "Soccorri" non viene offerto se non serve a nessuno.
- [ ] **Step 4:** due duelli interi giocati dal bot coi tasti, con uno dei due boss in 3D e `--boss=padrone`: finiscono, senza errori di script.
- [ ] **Step 5:** con `xvfb-run` foto di generale, scelta, intervento, allarme, ordini e fine, guardate una per una; le stesse con 2, 3 e 4 identiche a prima.
- [ ] **Step 6:** commit "Duello: un posto e le prove anche con un mostro solo".

### Task 3: Quanto è duro, e l'avviso alla tana

**Files:** Modify `data/config/duel.tres` (solo se Davide sceglie A), `scripts/zones_spike/zones_lair_screen.gd`, `scenes/moor_solo.tscn`; Test `scripts/zones_spike/zones_solo_checks.gd`, `scripts/ui/duel_stats_test.gd`

**Interfaces:**
- Consumes: `ReserveSystem.places_changed` non basta: quanti mostri si hanno in tutto (campo, riserva, chi è via) si conta da `Squad` come fa `MonsterHealth` per `lone_gets_up`.
- Produces: `ZonesLairScreen.on_alone_changed(alone: bool)`, collegato solo in `moor_solo.tscn`.

- [ ] **Step 1: Controlli:** con un mostro in tutto la conferma della tana contiene *"Hai un mostro solo: nel duello, se va a terra è finita."*; con uno in campo e uno in riserva no; con uno via per un passaggio no. La frase ci sta e non copre niente.
- [ ] **Step 2 (solo A):** i numeri per un mostro sono il primo posto di `monster_hit_by_squad`, `stats_boss_life` e `stats_monster_hit` (oggi 2, 1,25 e 1,6; gli ultimi due hanno un valore solo per tutti: diventano `[nuovo, 1,25]` e `[nuovo, 1,6]`). Controllo: con 2, 3 e 4 mostri `_by_squad` e `monster_hit` danno i numeri di oggi.
- [ ] **Step 3 (solo A): misurare** con `test_duel_balance -- --floored --way=0|1|2 --duels=40` su squadre vere da un mostro salvate dalla partita automatica (Scintillo, Ciottolo, Gocciolo, contro i quattro boss). Obiettivo scegliendo bene: 40-60% in media, nessun primo mostro sotto il 20%.
- [ ] **Step 4:** `test_duel_stats`, `test_duel_swap`, `test_zones_checks -- --only=lair`, `test_solo_rules`: 0 sbagliati. Commit "Da soli davanti al boss: numeri e avviso".

### Task 4: Le partite intere

**Files:** Modify `scripts/zones_spike/zones_autoplay.gd`; `CLAUDE.md`, `docs/DIARIO.md`, spec e questo piano

- [ ] **Step 1: Il finto giocatore.** Finché c'è una prima creatura da seguire (`_followed() != null`) non va ad attività ed eventi e non risale in sella: oggi con `--errands` combatte in sella, dove il mostro non attacca, e ci mette 343 secondi invece di 73. Riprova: `--squad=gocciolo --code=QCINQ2 --errands --events --only-first` sotto i 100 secondi.
- [ ] **Step 2: Sei partite** fino al duello compreso (tre classi, due codici ognuna), `test_zones_solo_autoplay -- --pact --errands --events --duel --seconds=3200`, a `--fixed-fps 30`, tre alla volta in sottofondo; più tre da soli (`--lair-after=2`, senza `--pact`). Una con `--menus=120`. Segnare: prima creatura, primo e secondo patto, ogni roccaforte, livelli, cure automatiche, KO, duello. Accanto, le stesse con `test_zones_autoplay --offers`.
- [ ] **Step 3: Leggere.** Nessun `SCRIPT ERROR`; la prima roccaforte in meno di 3 minuti; nessun patto che si perde perché i posti sono pieni di vuoti. Quello che non torna si corregge se è un difetto, si riferisce se è un numero.
- [ ] **Step 4: Tutte le prove toccate**, più `test_collection`, `test_collection_tour`, `test_start_scene`, `test_end_screen`, `test_zones_squad`; `git diff origin/main -- scenes/main.tscn scenes/moor.tscn` vuoto.
- [ ] **Step 5:** video del duello con un mostro solo (scelta, intervento, fine), guardato prima di mandarlo; un lettore nuovo rilegge tutto il ramo.
- [ ] **Step 6:** documenti, commit "Partire da soli: la prova generale", PR in bozza, tabella e video a Davide.
