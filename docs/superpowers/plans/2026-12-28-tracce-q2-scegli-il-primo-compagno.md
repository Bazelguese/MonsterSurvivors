# Le tre tracce (Q2), nella prova del tasto O: piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** partendo da soli, vicino alla partenza ci sono tre creature invece di una: se ne segue una, e le altre due scappano.

**Architecture:** `ZonesDraw` sorteggia tre creature e tre posti; `ZonesFirst` ne tiene lo stato, una per una, e decide quando la scelta è fatta; l'orda sa averne in campo più d'una. Le impronte le disegna un nodo nuovo, `ZonesTracksView`; cartellini e frecce restano di `ZonesFirstHud`. Tutto si collega in `scenes/moor_solo.tscn`.

**Tech Stack:** Godot 4.7, GDScript tipizzato, `MultiMesh`, un foglio di impronte fatto da uno script Python.

**Spec:** `docs/superpowers/specs/2026-12-27-collezione-e-domande-design.md`, sezione 4 (regole 1-8).

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-28** ("Approvo, costruisci"), scelte di Claude comprese.

1. **Appena parti**, dai tuoi piedi partono tre file di impronte, in tre direzioni ben diverse. Ognuna ha il colore del suo elemento, e una luce ci corre sopra verso la creatura. La strada è breve: da 50 a 70 unità, una decina di secondi a piedi.
2. **Su ogni fila c'è un cartellino.** Se quel mostro ce l'hai già dice il nome; se no la sagoma nera, "???" e l'elemento.
3. **Ne segui una.** Finché sei lontano puoi cambiare idea. Quando arrivi vicino alla creatura (o la colpisci da lontano) hai scelto: si legge chi è, le altre due scappano e le loro impronte si spengono.
4. **Da lì è come adesso:** la butti a terra, ti aspetta, premi E e fai il patto. Se rifiuti, non ne arriva un'altra.
5. **Se non ne segui nessuna** restano lì finché cade la prima roccaforte.
6. **Succede a ogni partita** della prova, non solo alla prima.

**La partita di sempre non cambia.**

**Scelte mie, da correggere se non ti tornano:**

- **Chi sono le tre.** Almeno una ti manca, finché ce n'è una adatta; almeno una aiuta contro una debolezza del tuo primo mostro; la terza è a caso. Quindi a volte una può essere un mostro che hai già: scegli fra "nuovo" e "utile". L'alternativa è metterne sempre il più possibile di nuove, ma la scelta sarebbe quasi solo sull'elemento.
- **Le impronte sono diverse per ogni linea:** la zampina del furetto, le unghie della talpa, la bava lucida della lumaca, le gocce della medusa. Così col tempo riconosci chi c'è in fondo anche dove leggi "???".
- **Nessuna delle tre resiste ai colpi del tuo primo mostro**, come adesso: da soli ci vorrebbero minuti.

**Non c'è:** la prima roccaforte da ritarare e il duello con un mostro solo (avevi detto "limitati al solo ottenimento"); le creature segnate sulla mappa (M); suoni nuovi.

**Controllato prima di scrivere:** per ognuno degli 8 primi mostri ci sono sempre 5 creature adatte; su 120 partite sorteggiate c'è sempre posto per tre direzioni distanti almeno 100 gradi; tutte le 40 coppie possibili sono state misurate con la partita automatica: si va da 7 a 80 secondi (la più lunga è Germolo contro Gocciolo). Le più lente sono quasi tutte con Gocciolo, Germolo e Scintillo come primo mostro.

**La domanda per te, alla fine:** la prima cattura è un bel momento?

## Global Constraints

- `scenes/main.tscn` e `scenes/moor.tscn` non cambiano; senza `solo` il sorteggio è identico a oggi.
- Le tre linee vengono dal codice della partita (e dalla collezione), mai quella del primo mostro, mai due uguali.
- Vita, danni e misure della creatura non cambiano (`data/config/zones_solo.tres`); numeri nuovi solo lì.
- Il nome di una linea che non si ha non compare da nessuna parte prima della scelta: cartellino, avvisi, barra dell'élite in alto, radar.
- Sistemi solo a segnali; niente nodo per impronta; tempo del gioco, mai `TIME`; commenti brevi in italiano; nessuna scritta sotto i 16 punti; nessun genere dato a chi gioca.
- Uno shader nuovo va in `data/config/shader_warmup.tres`. `docs/DESIGN.md` non si tocca.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`.

## Review Focus

1. **Due creature in campo insieme** (si cammina in mezzo): ognuna tiene la sua vita, e una sola scelta. (Task 2)
2. **La barra in alto dice "Voltino" quando la creatura è in campo ma non scelta:** il nome non deve sfuggire. (Task 4)
3. **Un colpo da lontano, o una mossa ad area, ne tocca due nello stesso fotogramma:** se ne sceglie una sola, la più vicina al domatore. (Task 2)
4. **Orda piena quando la creatura deve comparire:** si riprova, e la traccia non sparisce. (Task 2)
5. **Collezione piena, o senza collezione** (domande spente): tre creature lo stesso, coi nomi. (Task 1, 4)

---

### Task 1: Il sorteggio di tre

**Files:** Modify `scripts/zones_spike/zones_config.gd`, `zones_draw.gd`, `zones_solo_config.gd`, `data/config/zones_solo.tres`; Test `scripts/zones_spike/zones_solo_checks.gd`

**Interfaces:**
- Produces: in `ZonesConfig`, `first_kinds: Array[EnemyData]` e `first_spots: PackedVector2Array` (al posto di `first_kind`, `first_at`; vuoti senza `solo`); in `ZonesSoloConfig`, `tracks: int = 3`, `tracks_apart: float = 100.0` (gradi).

- [x] **Step 1: Controlli** in `_draw_checks` e `_collection_checks`, sugli 8 primi mostri e 30 codici, con 0, 1, 4, 7 e 8 linee prese:
  - tre linee diverse, mai quella del primo, nessuna che resiste (`chart.is_resisted`);
  - almeno una con `ZonesOffers.covers`; almeno una fuori da `_kept` se ne esiste una adatta;
  - fra due direzioni qualunque almeno 100 gradi; distanza e spazio come oggi (`creature_far`, `creature_clear`);
  - stesso codice e stessa collezione: stesse tre negli stessi posti; il resto della partita identico (`_told`).
- [x] **Step 2: Lanciarla.** Atteso: falliscono i nuovi.
- [x] **Step 3: `_first(drawn, first)`** pesca nell'ordine: una che manca, una che copre (se la prima non copre già), poi a caso fra quelle che non resistono; infine le mescola, così la nuova non sta sempre nella stessa direzione. I posti: si prova a girare la terna di direzioni finché tutte e tre hanno `creature_clear`.
- [x] **Step 4: Rilanciare.** Atteso: 0 sbagliati.
- [x] **Step 5: Commit** "Tracce: il sorteggio di tre".

### Task 2: Le regole della scelta

**Files:** Modify `scripts/zones_spike/zones_first.gd`, `zones_horde.gd`, `scenes/moor_solo.tscn`; Test `zones_solo_checks.gd`

**Interfaces:**
- Consumes: Task 1.
- Produces: `ZonesFirst.Track` (`kind: EnemyData`, `at: Vector2`, `share: float`, `state: State`, `elite: int`, `is_known: bool`); `signal tracks_changed(tracks: Array[Track], chosen: int)` (-1 = non ancora), al posto di `first_changed`; `func tracks() -> Array[Track]`, `func chosen() -> int`; `on_collection_told(kept, newest, scarf)`. I segnali fra `ZonesFirst` e orda portano per primo il numero della traccia; nell'orda `_first` diventa un elenco per traccia.

- [x] **Step 1: Controlli** nella scena vera:
  - camminando fra due, sono in campo tutte e due; ferita una e allontanandosi, tornando ha la vita di prima e l'altra è intera;
  - entro `creature_near` da una: `chosen` è lei, le altre due `GONE`; chi era in campo scappa e dopo `creature_leaves` non c'è più;
  - colpita da lontano: scelta; colpite due insieme: scelta la più vicina;
  - lontano da tutte, `chosen` resta -1; caduta la prima roccaforte senza scelta, tutte `GONE`; scesi nella tana, idem;
  - orda piena: resta `WAITING` e ricompare quando c'è posto;
  - patto accettato, rifiutato e attesa a terra come oggi, su ognuna delle tre; ripartendo con R tutto da capo.
- [x] **Step 2: Lanciarla.** Atteso: falliscono.
- [x] **Step 3: Costruire.** Si scende di sella solo per la scelta (`first_reached`).
- [x] **Step 4: Rilanciare**, più `test_zones_checks -- --only=guard` ed `errands` (gli altri élite dell'orda). Atteso: 0 sbagliati.
- [x] **Step 5: Commit** "Tracce: se ne sceglie una".

### Task 3: Le impronte

**Files:** Create `tools/track_prints.py`, `art/moor/prints.png`, `shaders/moor_prints.gdshader`, `scripts/zones_spike/zones_tracks_view.gd`; Modify `scenes/moor_solo.tscn`, `data/config/shader_warmup.tres`, `zones_solo_config.gd` / `.tres`; Test `zones_solo_checks.gd`

**Interfaces:**
- Consumes: `tracks_changed`.
- Produces: `class_name ZonesTracksView extends Node3D`: un `MultiMesh` per traccia; numeri `print_step` (1,6), `print_size`, `print_from` (4), `print_to` (8 prima della creatura), `print_fade` (1,5 secondi).

- [x] **Step 1: Controlli:** ogni fila parte a `print_from` dalla partenza e finisce a `print_to` dalla creatura; le impronte stanno sul terreno (`TerrainData.ground`) e guardano avanti; il disegno è quello della sua linea; scelta una, le altre due si spengono in `print_fade` e la sua resta fino al patto; nella partita di sempre il nodo non c'è.
- [x] **Step 2: Lanciarla.** Atteso: falliscono.
- [x] **Step 3: Disegnare e costruire.** Otto impronte in pixel, una per linea, riconoscibili a 32 pixel; la strada fa una curva dolce, non una riga dritta; la luce che corre va col tempo del gioco e non lampeggia.
- [x] **Step 4: Rilanciare**, più `test_shader_warmup`; foto con `xvfb-run` alla partenza, a 20, 45 e 70 gradi, di giorno e di notte (`--hour=2`), e guardarle: le tre file si devono distinguere dall'erba e fra loro, e non sembrare un colpo in arrivo. Atteso: 0 sbagliati, nessuno "SHADER ERROR".
- [x] **Step 5: Commit** "Tracce: le impronte".

### Task 4: Cartellini, avvisi, radar

**Files:** Modify `scripts/zones_spike/zones_first_hud.gd`, `zones_hud.gd`, chi scrive la barra dell'élite in alto, `scenes/moor_solo.tscn`; Test `zones_solo_checks.gd`

**Interfaces:**
- Consumes: `tracks_changed`, `Track.is_known`, `boards_changed` dell'HUD (`HudPiece.below`).

- [x] **Step 1: Controlli:**
  - prima della scelta: avviso "Tre tracce qui vicino" / "Seguine una: le altre due scappano"; un cartellino per traccia (nome, o sagoma, "???" ed elemento); tre punti sul radar; tre frecce ai piedi;
  - il nome di una linea che manca non compare in nessun testo a schermo prima della scelta, con la creatura in campo compresa;
  - dopo la scelta: avviso col nome / "Le altre sono scappate. Mandala a terra e fai il patto"; una freccia e un punto soli;
  - i cartellini non si coprono fra loro, non finiscono sotto un cartello dell'HUD e spariscono nel Focus e nella raffica.
- [x] **Step 2: Lanciarla.** Atteso: falliscono.
- [x] **Step 3: Costruire.**
- [x] **Step 4: Rilanciare**, più `test_hud_zones`, `test_focus_clean`, `test_minimap`; foto della partenza e della scelta. Atteso: 0 sbagliati.
- [x] **Step 5: Commit** "Tracce: cartellini e avvisi".

### Task 5: Il giro intero

**Files:** Modify `scripts/zones_spike/zones_autoplay.gd`, `scripts/ui/collection_tour.gd`, `CLAUDE.md`, `docs/DIARIO.md`, la spec (stato di Q2)

- [x] **Step 1:** la partita automatica segue la traccia più vicina, o quella di `--creature=<mostro>`; `test_collection_tour` sceglie una delle tre coi tasti veri.
- [x] **Step 2:** `test_zones_solo_autoplay -- --pact --only-first` su 8 primi mostri: a terra in meno di 100 secondi, patto fatto. Se una coppia supera il limite si riferisce a Davide, senza cambiare numeri di nascosto.
- [x] **Step 3:** `git diff origin/main -- scenes/main.tscn scenes/moor.tscn` vuoto; `test_collection`, `test_collection_tour`, `test_questions`, `test_start_scene`, `test_zones_squad`, `test_zones_checks` (draw, errands, guard, lair), `test_end_screen`.
- [x] **Step 4:** video della partenza (tre tracce, una seguita, le altre che scappano, patto), guardato fotogramma per fotogramma; un lettore nuovo rilegge tutto il ramo.
- [x] **Step 5:** documenti, commit "Tracce: il giro intero", PR in bozza, video a Davide.
