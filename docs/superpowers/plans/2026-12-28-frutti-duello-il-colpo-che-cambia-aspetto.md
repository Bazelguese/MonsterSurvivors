# I frutti nel duello: il colpo che cambia aspetto — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** nel duello l'attacco base ha un disegno suo per ogni mostro, i frutti lo cambiano come nell'orda, e quello che i frutti lasciano sul campo si vede finché c'è.

**Architecture:** solo scena: nessun conto del duello cambia. L'attacco base diventa un colpo disegnato come le mosse (`hit_sheet`), preso da campi nuovi di `BaseShotData`. Quanti, quanto grandi e di che colore lo dice `FruitRecipe`, lo stesso conto dell'orda. Le cose che restano (acini, chiodi, pozza, spine, colpo che torna) le disegna un pezzo nuovo del regista, `DuelFruitView`, da due segnali nuovi di `DuelSystem`.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati scritti da `tools/fruits.py`, disegni dal forno (`tools/vfx_duel_base.py`, nuovo).

**Spec:** `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md`, "Come si vedono" ("Nel duello il colpo cambia aspetto allo stesso modo"). Regole dei colpi nel duello: `docs/PIANO_ANIMAZIONI_DUELLO.md`.

## In parole semplici (per Davide)

**Stato: da approvare.**

**Da dove si parte.** Nel duello, oggi, l'attacco base non ha un disegno: qualunque mostro corre dal boss, il boss lampeggia di bianco, esce il numero (foto: `docs/bozze/frutti_duello/oggi.jpg`). Quindi prima serve un colpo, poi i frutti possono cambiarlo.

**1. Ogni mostro ha il suo colpo**, più piccolo e corto di quello delle mosse:

| Mostro | Il suo attacco base sul boss |
| --- | --- |
| Furetto | una stoccata di fuoco |
| Medusa | un'onda che gli si chiude addosso |
| Colibrì | tre aghi di vento |
| Talpa | uno spuntone che esce da terra |
| Lumaca | una frustata di rovi |
| Lemure | una scintilla che gli corre addosso |
| Tartaruga | un morso di ferro |
| Tasso | graffi a mezzaluna |

**2. I frutti lo cambiano:**

| Frutto | Cosa vedi quando colpisce | Cosa resta, e quando scatta |
| --- | --- | --- |
| **Doppianana** | due colpi affiancati (maturo: quattro) | |
| **Cocomerone** | il colpo è enorme, ma solo se il mostro è a vita piena, cioè quando vale davvero | |
| **Pomodorosso** | il colpo è di fuoco | se la bruciatura riesce, il boss prende fuoco |
| **Boomerancia** | il colpo passa oltre il boss e sparisce | all'inizio del giro dopo torna e lo colpisce da dietro |
| **Orbitangerino** | | piccoli colpi girano attorno al mostro; se il boss lo tocca, gli saltano addosso |
| **Uvalanga** | | tre acini restano attaccati al boss; ne scoppia uno a ogni colpo di un compagno |
| **Fichiodi** | | i chiodi restano davanti al boss; ci mette la mano al suo primo attacco |
| **Susinferno** | il colpo è un raggio continuo | una pozza sotto il boss, che ribolle a ogni suo turno |

Con tre frutti si vedono tutti e tre insieme, come nell'orda: per esempio due colpi enormi e di fuoco.

**Cosa ci guadagni oltre alla bellezza:** oggi acini, chiodi e pozza ci sono ma non si vedono, e fanno solo un lampo e un numero. Così guardando il campo sai cosa hai preparato.

**Scelte mie, da correggere se non ti tornano:**

- **Tutti continuano a correre dal boss**, anche chi nell'orda tira da lontano (medusa, colibrì, lemure). Così l'attacco base resta corto come adesso e la camera che ti è piaciuta non si tocca.
- **La durata non cambia:** i colpi in più della Doppianana arrivano mentre il mostro torna indietro.
- **I numeri non cambiano.** È solo quello che si vede.

**L'unica cosa che ti chiedo di decidere:** il colpo disegnato si vede anche **senza frutti**? Io dico di sì. Se no il primo frutto non "cambia" un colpo, lo fa comparire dal nulla, e i mostri a digiuno restano tutti uguali. Il progetto però dice "senza frutti il duello è identico a oggi", quindi non lo decido io: cambierebbe l'aspetto del duello normale (i conti no).

**Non c'è:** gli altri 37 frutti (F3), i modelli, gli alberi.

**La domanda per te, alla fine:** guardando il campo capisci che frutti ha mangiato chi attacca?

## Global Constraints

- Nessun conto del duello cambia: `test_duel_fruits`, `test_duel_moves`, `test_duel_stats` danno gli stessi numeri; stesso seme, stesso duello.
- Mai un `if` sul nome di un mostro o di un frutto: `Duel` di `FruitData`, campi di `BaseShotData`.
- La scena dell'attacco base resta entro `BASE_MAX` (1,4 s, `duel_acts_test.gd`); gli effetti da soli entro `LONE_MAX` (0,6 s).
- Regole dei colpi del duello: niente lampo bianco, stella o cerchi sopra un colpo disegnato; niente sfere di luce; disegni in piedi, in scala col boss; quelli a terra non più larghi del boss.
- Le cose che restano non coprono gli occhi del boss, i mostri, il domatore né il menu; durante l'allarme e con l'anello da premere non si muovono sopra di loro.
- Niente nodi creati a ogni colpo: gruppo pronto, come `DuelSparks`.
- Valgono con 1, 2, 3 e 4 mostri, con tutti i boss (`--boss=rampasso|lombrico|squalo|sfinge|padrone`) e i due corpi del Padrone (`--boss-torn`).
- Shader nuovi: controllati con `xvfb-run` (nessuno "SHADER ERROR") e aggiunti a `data/config/shader_warmup.tres` se la partita li usa.
- `docs/DESIGN.md` non si tocca senza il sì di Davide.

## Review Focus

1. **Chi ha lasciato la cosa esce di campo, va a terra o torna polipo:** acini, chiodi e pozza restano (sono suoi, `Left.author`), le spine attorno a lui spariscono con lui e non girano attorno a chi entra al suo posto. (Task 3)
2. **Il frutto rinnova la stessa cosa** (stesso mostro, stesso frutto): i disegni si rimpiazzano, non si sommano. (Task 3)
3. **Il duello non aspetta la scena** (`waits_for_scene` spento) o finisce a metà di uno scoppio: niente resta appeso, nessun errore. (Task 3)
4. **Il boss è a terra, piantato, o si è fatto avanti per attaccare:** acini e pozza lo seguono, il colpo che torna arriva dov'è. (Task 3)
5. **Attacco base regalato** (mossa doppia, passiva) e **contrattacco**: il primo ha il colpo coi frutti, il secondo resta com'è. (Task 2)

## I file

| File | Cosa cambia |
| --- | --- |
| `tools/vfx_duel_base.py` (nuovo) | gli otto colpi e gli otto raggi per il duello, elenco `BASE_HITS` |
| `scripts/resources/base_shot_data.gd`, `tools/fruits.py`, `data/base_shots/*.tres` | gruppo "Nel duello": `duel_sheet`, `duel_beam`, `duel_reaction`, `duel_beats`, `duel_lead` |
| `scripts/systems/duel_fruits.gd` | `look(i) -> FruitRecipe`, elenco di ciò che resta |
| `scripts/systems/duel.gd` | segnali `fruits_left_changed`, `fruit_incoming` |
| `scripts/ui/duel_acts.gd`, `duel_stage.gd` | il colpo base disegnato |
| `scripts/ui/duel_fruit_view.gd` (nuovo) | le cose che restano |
| `scripts/resources/duel_stage_config.gd`, `data/config/duel_stage.tres` | gruppo "Frutti": distanze, misure, tempi |
| `scripts/ui/duel_fruit_look_test.gd`, `scenes/tests/test_duel_fruit_look.tscn` (nuovi) | prove, foto e giro da filmare |

### Task 1: Gli otto colpi, senza frutti

**Files:** `tools/vfx_duel_base.py`, `tools/vfx_bake.py` (elenco dei fogli), `tools/fruits.py`, `base_shot_data.gd`, `duel_acts.gd`, `duel_stage.gd`, `boss_duel.tscn`; prova `test_duel_fruit_look`.

**Interfaces:**
- Produces: `BaseShotData.duel_sheet: VfxSheet`, `duel_beam: VfxSheet`, `duel_reaction: DuelMoveData.Reaction`, `duel_beats: PackedFloat32Array`, `duel_lead: float`; `DuelStage.base_shot_of(fighter: int) -> BaseShotData` (null = come oggi); `DuelStageConfig.base_hits: bool` (spento = l'attacco base di oggi).

- [ ] **Step 1: prova che fallisce** (`--only=colpo`), per gli otto mostri: `area_shown` arriva una volta col `duel_sheet` di chi attacca e il suo colore; parte `duel_lead` secondi prima di `action_resolved` (±0,04); niente `hits_shown` né corpo bianco; la scena sta in `BASE_MAX`; con `base_hits` spento tutto è come oggi.
- [ ] **Step 2: lanciala.** Atteso: rossa, "nessun disegno".
- [ ] **Step 3: disegna** gli otto colpi (`Hit` di `vfx_duel.py`: `SECONDS` 0,45, `BITE` 0,1, alti al massimo metà del boss) e gli otto raggi; guarda le anteprime prima di importare.
- [ ] **Step 4: collega.** In `DuelActs.begin` e `land` il colpo base passa dalla stessa strada di `hit_sheet`; il boss incassa con `duel_reaction`.
- [ ] **Step 5: verde**, e foto degli otto a 1920x1080, guardate una per una. Anche `test_duel_acts -- --only=ways --part=1/4` … `4/4` e `--only=moves`.
- [ ] **Step 6: commit.**

### Task 2: I frutti cambiano il colpo

**Interfaces:**
- Consumes: Task 1.
- Produces: `DuelFruits.look(i: int) -> FruitRecipe` (null = nessun frutto sveglio); `DuelActs` legge `copies`, `size`, `tint`, `beam`, `roads`.

- [ ] **Step 1: prova che fallisce** (`--only=frutti`): Doppianana 2 disegni, matura 4, affiancati e a `fruit_copy_step` l'uno dall'altro; Cocomerone largo `FruitRecipe.size` a vita piena, 1,0 da ferito; Pomodorosso del colore del Fuoco; Susinferno col `duel_beam`; Boomerancia con la reazione di spalle all'andata; attacco regalato coi frutti; contrattacco senza; i frutti oltre i posti non contano.
- [ ] **Step 2: rossa. Step 3: costruisci** (`show_hit(sheet, color, scaling, aside)` fa già misura e posto). La grandezza si ferma a `fruit_size_max` (1,8), perché gli occhi del boss tornino a vedersi entro mezzo secondo.
- [ ] **Step 4: verde**, più tutte le coppie di frutti sui mostri furetto e talpa: nessun errore, dentro `BASE_MAX`.
- [ ] **Step 5: commit.**

### Task 3: Quello che resta sul campo

**Interfaces:**
- Produces in `DuelSystem`: `signal fruits_left_changed(left: Array[DuelFruits.Mark])` (dopo ogni cambio; `Mark`: `slot: int` (-1 = fuori), `fruit: FruitData`, `shot: BaseShotData`, `element: TypeData`, `uses: int`), `signal fruit_incoming(marks: Array[DuelFruits.Mark])` (sta per colpire da solo: il ritorno a inizio giro e la pozza a inizio turno del boss, prima dell'attesa della scena, come `strikes_incoming`).
- Produces: `DuelFruitView` (`on_fruits_left_changed`, `on_fruit_incoming`, `struck(kind: String)`, `clear()`), pezzo di `DuelStage`; il lampo piccolo di `_spark_on_boss` non parte per ciò che ha già il suo scoppio.

- [ ] **Step 1: prova delle regole** (`--only=segnali`, senza scena): ogni frutto che lascia qualcosa lo dice; gli usi calano; rinnovare non raddoppia; con cambio, KO e medusa `slot` è giusto; lo stesso seme dà gli stessi danni di prima.
- [ ] **Step 2: prova della scena** (`--only=resta`): tre acini attaccati al petto, uno in meno a ogni colpo di un compagno; chiodi a terra davanti al boss fino al suo primo attacco; pozza larga al più quanto il boss, due turni; piccoli colpi attorno al mostro fino a fine giro, e se è colpito vanno sul boss; il ritorno arriva col numero (±0,04) e da dietro; tutto segue il boss se si sposta o cade; niente sta sopra i suoi occhi o i riquadri (`eyes_boxes`, posti della HUD), con 1-4 mostri.
- [ ] **Step 3: rosse. Step 4: costruisci.** Le figurine sono i fogli piccoli dell'orda (`BaseShotData.sheet`, `fruit_nail`): stesso colpo, stesso colore. Un gruppo di quadrati pronti.
- [ ] **Step 5: verdi**, più i cinque punti del Review Focus.
- [ ] **Step 6: commit.**

### Task 4: Tutto insieme, video, chiusura

- [ ] **Step 1:** ogni coppia e venti terne a caso di frutti su tutti e otto, un giro intero col turno del boss: nessun errore, niente appeso, tempi giusti; in parti da lanciare insieme.
- [ ] **Step 2:** `test_duel_fruits`, `test_duel_hud -- --only=fruits,moments`, `test_duel_moments`, `test_duel_help_scenes`, `test_duel_boss_attacks` e `test_duel_alarm` a pezzi, anche con `--boss=padrone --boss-torn`; `test_shader_warmup`; `test_duel_balance` con lo stesso seme prima e dopo: righe uguali.
- [ ] **Step 3:** foto e filmato (circa 80 secondi: gli otto colpi, gli otto frutti con ciò che resta, tre combinazioni); si guardano e si corregge.
- [ ] **Step 4:** revisione indipendente, un giro di correzioni.
- [ ] **Step 5:** CLAUDE.md, diario, spec, documento delle scelte; push e descrizione della PR; video a Davide con la domanda.
