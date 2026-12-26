# Round S4: le classi nella partita — piano di lavoro

> **Per chi lo esegue:** superpowers:executing-plans, un compito alla volta, ogni controllo visto fallire prima.

**Obiettivo:** nell'orda le tre classi si giocano in tre modi: Cacciatore 2 mostri e più danno a chi è a terra, Specialista 3 mostri e più danno a chi rientra, Stratega 4 mostri e un ultimo colpo che cresce coi compagni.

**Come:** i conti della raffica (chi ha lanciato, chi ha riposato, quanto vale ogni posto della coda) stanno in una classe a parte, `ClassBurst`, usata dal combattimento sia per colpire sia per dire alla schermata quanto varrà ogni posto: previsione e colpo escono dallo stesso conto. Il danno a terra lo mette l'orda, nel punto unico dove toglie vita. Numeri in `data/classes/`.

**Progetto:** `docs/PIANO_CLASSI.md`, sezioni 3, 4, 6 e 8.

## Regole
- **Cacciatore:** +50% (`downed_damage_bonus`) dai colpi dei mostri (attacchi base e mosse, élite compresi), non dall'All-Out né da fulmini, terreni e altri colpi senza autore. Restano 3,5 s a terra.
- **Specialista:** +40% (`return_damage_bonus`) alla prima mossa di un mostro che ha saltato la raffica prima. Conta come saltata solo una raffica con almeno 2 mosse (`return_min_moves`). Un premio per raffica, al primo che lancia. Non si accumula. Chi era a terra no. Chi entra dalla riserva sì.
- **Stratega:** ultima mossa della raffica +15% (`burst_partner_bonus`) per ogni **altro** mostro che ha lanciato prima.
- **Carica:** Stratega +10 se cambia mostro, +15 se lanciano tre mostri diversi (`different_monsters_for_bonus`) entro 2 s. Specialista: la regola base, +10 a mossa, All-Out normale. Cacciatore come oggi. La serie dello stesso elemento sparisce (codice e dati).
- **Numeri di mostri** scambiati nello stesso commit delle regole: Specialista 3, Stratega 4.
- Le frasi della classe parlano dell'orda. La frase del duello arriva a S5 insieme alla regola: prima sarebbe falsa.
- Interruttore: i bonus a 0.

## Dove guardare in rilettura
- Il Focus riaperto a raffica in corso: chi è ancora in coda non ha "saltato" niente.
- Una mossa persa (mostro caduto) o tolta dalla coda: la raffica finisce senza ultimo colpo.
- La mossa gratis di un cimelio: è una raffica sua, non l'ultimo colpo di quella prima.
- Lo stesso mostro due volte nella raffica, e quattro posti con Quarta corda.
- Il mostro sostituito col patto, il KO di chi stava per rientrare, il cambio con la riserva a Focus aperto.

### Compito 1: i conti della raffica
**File:** `scripts/systems/class_burst.gd` (`ClassBurst`, RefCounted), `class_data.gd`. **Prova:** `scenes/tests/test_class_rules.tscn` (`scripts/ui/class_rules_test.gd`).
**Offre:** `choose(ClassData)`, `queue(owners: PackedInt32Array)`, `open()`, `launch(monster) -> float` (moltiplicatore), `field(field, reserve)`, `knocked_out(monster)`, `replaced(monster)`, `returning() -> PackedInt32Array`, `forecast(owners) -> PackedFloat32Array`.
- [ ] Controlli coi casi qui sopra, previsione = colpo per 2000 code a caso; vederli fallire, scrivere, passare, commit.

### Compito 2: le regole nel gioco e i numeri scambiati
**File:** `combat.gd` (usa `ClassBurst`; segnali `class_forecast_changed(multipliers)` e `returning_changed(monsters, bonus)`), `horde.gd` (`_apply_damage`), `all_out.gd`, `data/classes/*.tres`, `scenes/main.tscn` (coda, KO, sostituzioni verso `CombatSystem`). **Prova:** la stessa, sulla partita vera, una classe per volta.
- [ ] Danno misurato sui nemici per le tre regole, All-Out escluso, carica dell'All-Out; le prove che danno per scontato 3 mostri con lo Stratega passano allo Specialista.

### Compito 3: cosa si vede
**File:** `class_data.gd`/`.tres` (frasi), `all_out.gd` (riga della classe), `hud.gd` + `hud_strip.gd` ("rientra" nella casella), `technique_wheel.gd` (scheda "rientra: +40%", percentuale sul posto della coda), `focus_cut_in.gd` (danno già giusto).
- [ ] Controlli sulle scritte, che stiano nei loro spazi con 2, 3, 4 mostri; foto guardate.

### Compito 4: la misura fra classi
**File:** `autoplay_test.gd` (`--play=class`: il bot fa riposare a turno con lo Specialista e tiene per ultimo il colpo più forte con lo Stratega).
- [ ] Nemici battuti al minuto con più squadre per classe, arena intera. Se il Cacciatore resta molto indietro si alza la sua regola, non il danno dei mostri.

### Compito 5: il resto
- [ ] Prove di partita, squadra, riserva, brughiera (`test_zones_squad` nelle tre classi), duello; `DESIGN.md`, `PIANO_CLASSI.md`, `PIANO_ZONE.md`, `PIANO_RISERVA.md`, `DIARIO.md`, `CLAUDE.md`; una rilettura a parte; PR.
