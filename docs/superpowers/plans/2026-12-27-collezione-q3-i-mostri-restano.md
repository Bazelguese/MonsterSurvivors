# I mostri presi restano (Q3), nella prova del tasto O: piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** nella prova "parti da un mostro solo" ogni linea presa col patto resta per sempre, e la partita dopo si comincia con una di quelle.

**Architecture:** un sistema nuovo, `CollectionSystem`, tiene il file salvato e parla solo a segnali. `ZonesSquadSelect` da quei segnali sa se fare le domande e chi si può scegliere; la prima schermata disegna in nero chi manca; il racconto di fine partita ha una riga in più. Tutto si collega in `scenes/moor_solo.tscn`.

**Tech Stack:** Godot 4.7, GDScript tipizzato, `ConfigFile`, scene di prova in `scenes/tests/`.

**Spec:** `docs/superpowers/specs/2026-12-27-collezione-e-domande-design.md`, sezioni 5 e 6.

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-28** ("Approvo, costruisci"), scelte di Claude comprese. **Costruito il 2026-12-28 e approvato da Davide lo stesso giorno.** Diverso dal piano: il file è `user://collezione.json` (un `.cfg` rovinato farebbe scrivere un errore al motore); chi è nuovo va in luce da solo la prima volta, poi resta segnato ma in luce c'è l'ultimo usato.

1. **La prima volta** che premi O ci sono le domande sul lago, come adesso. Il mostro che scegli alla fine è il primo della tua collezione. Gli altri due che ti venivano incontro no: quelli vanno presi.
2. **Fai un patto con una linea nuova:** compare "Voltino è con te per sempre", e si salva in quel momento. Resta anche se perdi, se lo lasci per un altro o se chiudi il gioco.
3. **Finita la partita** una riga te lo ricorda, sia se perdi nella brughiera sia dopo il duello.
4. **"Cambia squadra" (C)** ti riporta alla fila al tramonto, con in luce l'ultimo che hai preso e la scritta "nuovo". Chi non hai è una sagoma nera, con "???" e il suo elemento: si guarda, non si sceglie. Sotto il titolo, "3 di 8 sono con te".
5. **Dalla seconda volta** che premi O le domande non ci sono più: arrivi subito alla fila, con la tua sciarpa.
6. **Due comandi per provare**, nell'elenco che si apre con P: **K** "rifai le domande" (cancella mostri presi e sciarpa, e prima chiede conferma) e **U** "tutti i mostri" (li fa scegliere tutti finché il gioco è aperto, senza toccare la collezione).

**La partita di sempre non cambia:** squadra offerta, tutti e otto i mostri, nessun salvataggio.

**Scelte mie, da correggere se non ti tornano:**

- La creatura vicino alla partenza è di una linea **che non hai ancora**, finché ne mancano: così ogni partita ha subito un mostro nuovo a portata. Oggi conta solo che ti aiuti contro le debolezze del primo; quello resta, ma viene dopo.
- Ogni partita ricomincia dallo stadio 1, livello 1: resta il mostro, non la forza (già nel progetto).
- Le altre risposte alle domande non si salvano, perché niente le usa. Il progetto diceva di salvarle.

**Non c'è:** il colore della sciarpa nei menu, le tre tracce (Q2), sblocchi con imprese.

**Limite che si sa** (già nel progetto): le linee sono 8 e in una partita si incontrano quasi tutte, quindi la collezione si riempie in fretta.

**La domanda per te, alla fine:** hai voglia di ricominciare col mostro nuovo?

## Global Constraints

- `scenes/main.tscn` e `scenes/moor.tscn` non cambiano. Ogni campo nuovo è spento o vuoto di base.
- File: `user://collezione.cfg`, accanto a `user://opzioni.cfg`. Mancante o rovinato: si ricomincia dalle domande, senza errori.
- Le prove automatiche non leggono e non scrivono mai la collezione vera.
- Conta il patto stretto, qualunque sia lo stadio della creatura. Si salva la linea.
- "???" solo nella schermata al tramonto; guardiani, élite, eventi e creatura vicina dicono il loro nome.
- Sistemi solo a segnali; numeri e misure in `data/`; nomi in inglese, commenti brevi in italiano; nessuna scritta sotto i 16 punti; nessun genere dato a chi gioca.
- `docs/DESIGN.md` non si tocca.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`. Si legge l'ultima riga.

## Review Focus

1. **Il disco non si può scrivere:** la collezione vale finché il gioco è aperto, anche ricaricando la scena; un avviso, mai un errore. (Task 1)
2. **Il gioco si chiude mentre salva:** il file di prima resta buono. (Task 1)
3. **Nel file c'è un mostro che non esiste più:** si salta; se non ne resta nessuno, domande. (Task 1)
4. **Si arriva da "la brughiera con la squadra" con in memoria un mostro che qui non si ha:** in luce c'è uno che si ha, e Invio non parte mai con chi manca. (Task 3)
5. **Tasto diretto 1-8, clic, Invio, Q E R F o Z X C guardando una sagoma nera:** suono di rifiuto, non si passa avanti e non si parte. (Task 3)

---

### Task 1: Il salvataggio

**Files:**
- Create: `scripts/systems/collection.gd`, `scripts/ui/collection_test.gd`, `scenes/tests/test_collection.tscn`

**Interfaces:**
- Produces: `class_name CollectionSystem extends Node`
  - `static var file: String = "user://collezione.cfg"`; `static func forget() -> void` (butta la memoria, non il file: per le prove)
  - `@export var roster: RosterData`, `@export var questions: QuestionsConfig`
  - `signal collection_told(kept: Array[MonsterData], newest: MonsterData, scarf: Texture2D)`: all'avvio (in ritardo di un fotogramma) e a ogni cambio; `kept` nell'ordine del roster; `scarf` null = domande da fare
  - `signal line_kept(monster: MonsterData)`: solo per una linea nuova
  - `on_questions_answered(first: MonsterData, scarf: Texture2D)`, `on_pact_accepted(elite_id: int, kind: EnemyData, offer: PactOfferData, slot: int)`, `on_squad_chosen(monsters: Array[MonsterData])` (chi parte non è più "nuovo"), `on_start_over_wanted()`

Nel file: linee e sciarpa col nome del loro file (`resource_path.get_file().get_basename()`), e `newest`. Si scrive in `<file>.nuovo` e poi si rinomina. Lo stato sta in una variabile statica, letta dal disco una volta sola.

- [x] **Step 1: Scrivere la prova**, con `CollectionSystem.file = "user://collezione_prova.cfg"`:

```gdscript
_check(told.scarf == null and told.kept.is_empty(), "senza file: domande da fare")
# on_questions_answered(FURETTO, OCRA)
_check(_reopened().kept == [FURETTO] and _reopened().scarf == OCRA, "riaperto il gioco: primo mostro e sciarpa")
# patto con una creatura allo stadio 3
_check(kept_signals == [LUMACA] and _reopened().newest == LUMACA, "linea nuova: annunciata una volta, salvata subito")
# secondo patto con la stessa linea: nessun line_kept, il file non cambia
# on_squad_chosen([LUMACA]): newest null; on_squad_chosen([FURETTO]): resta LUMACA
# on_start_over_wanted(): kept vuoto, scarf null, anche riaprendo
# file con dentro "ciao": come senza file, nessun errore del motore
# file con linee ["mostro_che_non_esiste", "lumaca"]: kept == [LUMACA]; solo la prima: domande
# file = "user://cartella_che_non_c_e/x.cfg": un nodo nuovo nella stessa apertura vede ancora la lumaca
# rimasto un "<file>.nuovo" a metà: vale il file buono
```

- [x] **Step 2: Lanciarla.** Atteso: errore, `CollectionSystem` non esiste.
- [x] **Step 3: Scrivere `collection.gd`.**
- [x] **Step 4: Rilanciare.** Atteso: 0 sbagliati.
- [x] **Step 5: Commit** "Collezione: il salvataggio".

### Task 2: Le sagome nere nella prima schermata

**Files:**
- Modify: `scripts/ui/first_state.gd`, `scripts/ui/first_page.gd`, `scripts/ui/sunset_stage.gd`, `shaders/dusk_figure.gdshader`, `scripts/ui/first_screen_config.gd`, `data/config/first_screen.tres`
- Test: `scripts/ui/squad_screen_test.gd`

**Interfaces:**
- Produces in `FirstState`: `missing_lines: PackedInt32Array` (indici del roster; vuoto = tutti, come oggi), `newest: int = -1`, `func is_missing(index: int) -> bool`, `sure: String = ""` (la domanda di conferma; vuota = niente).

- [x] **Step 1: Aggiungere i controlli**, dando alla pagina uno stato fatto a mano:
  - chi manca: sotto la fila e davanti "???"; nella colonna solo il suo elemento e "Non è ancora con te." / "Fai un patto con una creatura così, nella brughiera."; `told()` non contiene mai il suo nome, il ruolo, le mosse o la nota degli ostacoli, in nessuno dei casi, per tutti e 8;
  - "3 di 8 sono con te" sotto il titolo; con `missing_lines` vuoto non c'è, e la pagina è quella di prima;
  - `newest`: "nuovo" accanto al nome, davanti e nella fila;
  - `sure`: al posto dei comandi in basso si legge la domanda con "INVIO sì" e "ESC no";
  - niente si copre (`_apart()`), con 1, 3 e 7 linee.
- [x] **Step 2: Lanciarla.** Atteso: falliscono i nuovi.
- [x] **Step 3: Costruire.** Nello shader `uniform float hidden`: colore `hidden_color` (quasi nero) e filo di luce tenue `hidden_rim`, uguali in ombra e davanti, perché si legga la forma e basta. Chi manca respira ma non esulta.
- [x] **Step 4: Rilanciare**, poi foto con `xvfb-run` (una linea su otto, quattro, sette; sagoma davanti) e guardarle: la sagoma si deve distinguere dai mostri in ombra che si hanno. Atteso: 0 sbagliati.
- [x] **Step 5: Commit** "Collezione: le sagome nere al tramonto".

### Task 3: Domande una volta sola, scelta e comandi di prova

**Files:**
- Modify: `scripts/zones_spike/zones_squad_select.gd`, `scripts/ui/squad_select.gd`, `scenes/moor_solo.tscn`, `project.godot`, `scripts/zones_spike/zones_solo_checks.gd`, `scripts/zones_spike/zones_autoplay.gd`, `scripts/ui/questions_test.gd`, `scripts/ui/start_scene_test.gd`
- Test: `scripts/ui/collection_test.gd`

**Interfaces:**
- Consumes: Task 1 e 2.
- Produces:
  - `SquadSelect._may_pick(index: int) -> bool` (vero di base), chiesta da `_go`, `_pick`, `_to_step`, `_pick_class`, `can_start`; voci di `TRIALS` `["start_over", "K", "rifai le domande"]` e `["all_monsters", "U", "tutti i mostri"]`, presenti solo se `_own_trials()` le chiede (vuota di base).
  - `ZonesSquadSelect`: `on_collection_told(kept, newest, scarf)`, `signal start_over_wanted`; `static var _sees_all: bool`. `questions_first` accende anche la collezione; spento = tutti i mostri, come nelle prove di oggi. `_is_answered` sparisce: lo dice la collezione.

- [x] **Step 1: Scrivere i controlli**, con la scena `moor_solo` vera e i tasti veri:
  - file vuoto: domande; risposto e scelto, si arriva alla classe; Esc due volte: 1 di 8;
  - ricaricata la scena: niente domande, la fila, il suo mostro in luce, la sua sciarpa addosso (`_look.own_scarf`);
  - punti 4 e 5 della Review Focus, uno per uno;
  - `newest` in luce all'apertura; R riparte con lo stesso mostro di prima;
  - U: tutti e 8 si scelgono e si parte con uno che non si ha; ricaricato, il file è identico; di nuovo U: tornano le sagome;
  - K: chiede conferma; Esc non cambia niente; Invio svuota e riporta alle domande; il secondo clic di un doppio clic non conferma;
  - V, B, M, N e ritorno alla partita di sempre: sciarpa della classe, 8 mostri, nessuna voce K o U;
  - **nessuna prova tocca la collezione vera:** ogni script che apre `moor_solo.tscn` (cercato in `scenes/tests/` e `scripts/`) assegna `CollectionSystem.file` prima che la scena sia pronta.
- [x] **Step 2: Lanciarla.** Atteso: falliscono i nuovi.
- [x] **Step 3: Costruire.** Nodo `Collection` in `moor_solo.tscn`, coi collegamenti da `Questions.answered`, `PactSystem.pact_accepted`, `SquadSelect.squad_chosen`, `SquadSelect.start_over_wanted` e verso `SquadSelect.on_collection_told`. Finché la collezione non ha parlato la schermata resta nascosta.
- [x] **Step 4: Rilanciare**, più `test_questions`, `test_squad_screen`, `test_start_scene`, `test_zones_solo`, `test_wardrobe_screen`. Atteso: 0 sbagliati.
- [x] **Step 5: Commit** "Collezione: si comincia con chi si ha".

### Task 4: L'annuncio e la fine della partita

**Files:**
- Modify: `scripts/zones_spike/zones_first_hud.gd`, `scripts/systems/story_keeper.gd`, `scripts/resources/run_story.gd`, `scripts/ui/end_page.gd`, `scripts/ui/end_screen_config.gd`, `data/config/end_screen.tres`, `scenes/moor_solo.tscn`
- Test: `scripts/zones_spike/zones_solo_checks.gd`, `scripts/ui/end_screen_test.gd`

**Interfaces:**
- Consumes: `line_kept(monster)`.
- Produces: `RunStory.kept: Array[MonsterData]`, `RunStory.kept_line() -> String` (vuota se nessuno); `StoryKeeper.on_line_kept(monster)`; `ZonesFirstHud.on_line_kept(monster)`; `EndScreenConfig.kept_y: float`, `kept_size: int`.

- [x] **Step 1: Scrivere i controlli:**
  - patto con una linea nuova: avviso in fila "Voltino è con te per sempre" / "Da adesso puoi cominciare anche così", col colore dell'elemento, dopo la chiusura della schermata del patto; con una linea che si ha già, niente;
  - `kept_line()`: "Voltino è con te per sempre." · "Voltino e Gocciolo sono con te per sempre." · con otto, sta su una riga o si stringe fino a 16 punti;
  - si legge sia perdendo nella brughiera sia dopo il duello (`StoryKeeper.pending`), anche se quel mostro è stato lasciato per un altro; non copre frase e numeri; senza linee nuove la pagina è quella di prima.
- [x] **Step 2: Lanciarle.** Atteso: falliscono i nuovi.
- [x] **Step 3: Costruire.**
- [x] **Step 4: Rilanciare** `test_zones_solo`, `test_end_screen`, `test_hud_zones`, e guardare le foto della fine persa e vinta. Atteso: 0 sbagliati.
- [x] **Step 5: Commit** "Collezione: l'annuncio e la riga alla fine".

### Task 5: La creatura vicina è una che manca

**Files:**
- Modify: `scripts/zones_spike/zones_draw.gd`, `scenes/moor_solo.tscn`
- Test: `scripts/zones_spike/zones_solo_checks.gd`, gruppo del sorteggio

**Interfaces:**
- Produces: `ZonesDraw.on_collection_told(kept, newest, scarf)`; vuoto = il sorteggio di oggi.

Ordine dei filtri in `_first`: mai una linea che resiste ai colpi del primo; poi una che manca; poi una che copre le sue debolezze. Un filtro che non lascia nessuno si salta, come oggi.

- [x] **Step 1: Scrivere i controlli**, 8 primi mostri per 30 codici: con 1, 4 e 7 linee prese la creatura manca sempre, se ce n'è una che manca e non resiste; con 8 linee e con la collezione vuota il sorteggio è identico a quello di oggi.
- [x] **Step 2: Lanciarla.** Atteso: falliscono i nuovi.
- [x] **Step 3: Costruire.** **Step 4: Rilanciare**, più `test_zones_checks -- --only=draw`. Atteso: 0 sbagliati.
- [x] **Step 5: Misurare** con `test_zones_solo_autoplay -- --pact --only-first` le coppie nuove che prima non uscivano: a terra in meno di 100 secondi, come le più lente di Q1. Se no si riferisce a Davide, non si cambiano i numeri di nascosto.
- [x] **Step 6: Commit** "Collezione: la creatura vicina è una che manca".

### Task 6: Chiusura e consegna

**Files:**
- Modify: `CLAUDE.md`, `docs/DIARIO.md`, la spec (stato di Q3), questo piano

- [x] **Step 1:** La partita di sempre non se ne accorge: `git diff origin/main -- scenes/main.tscn scenes/moor.tscn` vuoto; `test_zones_squad`, `test_pause_menu`, `test_shader_warmup`, `test_zones_checks` nei gruppi `draw`, `errands`, `guard`, `lair`. Atteso: 0 sbagliati.
- [x] **Step 2:** Il giro intero coi tasti: domande, partita, patto, sconfitta, C, nuova partita col mostro preso, chiusura e riapertura del gioco. Filmarlo e guardarlo.
- [x] **Step 3:** Revisione di un lettore nuovo su tutto il ramo, col piano, la spec e la Review Focus; sistemare quello che trova.
- [x] **Step 4:** Documenti, commit, push, PR in bozza, video a Davide con come provarla. **Q2 non comincia senza il suo sì.**
