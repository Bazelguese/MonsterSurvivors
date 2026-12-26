# I1, lo schermo di gioco: piano di costruzione

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** in partita ogni zona dello schermo ha un solo compito, come nei bozzetti 1 e 2.

**Architecture:** i cartelli della brughiera non disegnano più pannelli: mandano un `HudMessage` con un segnale solo, `message_told(zone, source, message)`, all'`Hud`, che lo passa a uno dei suoi quattro pezzi (centro, avvisi, tasto, condizioni). Il pezzo decide cosa si vede e quando. I pezzi stanno dentro `_play` di `Hud`, quindi Focus e raffica li nascondono già; valgono anche per l'arena. I segni sopra le cose nel mondo (cartelli, frecce, simboli) restano dove sono.

**Tech Stack:** Godot 4.7, GDScript tipizzato, `ElectricUi`.

**Spec:** `docs/superpowers/specs/2026-12-26-interfaccia-brughiera-design.md`, sezione "In partita".

## Global Constraints

- Nessuna regola del gioco cambia; nessuna informazione di oggi va persa.
- In alto al centro **una cosa sola**: gigante, evento in cui sei, élite o guardiano, roccaforte, attività, tana, in quest'ordine.
- Avvisi: **al massimo due insieme**, circa 4 secondi; quelli a conto alla rovescia finché serve; un pericolo salta la fila; la fila aspetta in Focus, raffica, schermate di scelta e mappa grande.
- Un tasto alla volta sopra la striscia. Comandi della telecamera solo all'inizio. Nome della classe via dallo schermo.
- Non si toccano: caselle dei mostri, spicchi, radar, lista del Focus, schermate di scelta, duello.
- Restano per le prove: `news()`, `hint()`, `lines()`, `line()`, `aim_line()`, `tag_line()`, `army_text()`, `gait_line()`, `task_line()`, `prompt_line()`, `more_line()`, `back_line()`, `shown()`, `elite_announcement()`, `elite_warning()`, `notice()`.
- `scenes/moor.tscn` si cambia solo da `tools/moor_scene.py`. Larghezze del testo con `ElectricUi.text_width`/`fit`.

## Review Focus

1. Dieci annunci nello stesso momento: mai più di due a schermo, e si leggono tutti (compito 1).
2. Due conti alla rovescia aperti e arriva un annuncio: si vede lo stesso (compito 1).
3. Annunci arrivati durante Focus, raffica, scelta o mappa: il loro tempo non passa finché non si vedono (compiti 1 e 4).
4. Finisce la cosa in alto (evento, guardiano, roccaforte liberata, discesa nella tana, run finita): torna quella sotto, nessun cartello fantasma (compiti 1 e 4).
5. I testi più lunghi dei dati (eventi, premi, attività, otto luoghi, squadra di quattro): dentro le lastre, senza toccare radar, orologio, All-Out e striscia (compito 4).

## File

| File | Compito |
| --- | --- |
| `scripts/ui/hud_message.gd` (nuovo) | `HudMessage`: cosa dire a una zona |
| `scripts/ui/hud_center.gd` (nuovo) | `HudCenter`: la cosa più urgente, in alto al centro |
| `scripts/ui/hud_notices.gd` (nuovo) | `HudNotices`: la fila degli avvisi |
| `scripts/ui/hud_prompt.gd` (nuovo) | `HudPrompt`: il tasto sopra la striscia |
| `scripts/ui/hud_conditions.gd` (nuovo) | `HudConditions`: le targhette sotto il radar |
| `scripts/ui/all_out_badge.gd` (nuovo) | `AllOutBadge` |
| `scripts/ui/foe_headline.gd` (nuovo) | `FoeHeadline`: l'élite vicino, per il centro |
| `scripts/resources/hud_zones_config.gd`, `data/config/hud_zones.tres` (nuovi) | i tempi |
| `scripts/ui/hud.gd`, `camera_hint.gd`, `scripts/zones_spike/zones_*hud.gd` | mandano messaggi invece di disegnare pannelli |
| `scenes/main.tscn`, `tools/moor_scene.py` | collegamenti |
| `scripts/ui/hud_zones_test.gd`, `scenes/tests/test_hud_zones.tscn` (nuovi) | la prova |

---

### Task 1: i quattro pezzi e l'All-Out

**Interfaces (Produces):**

```gdscript
class_name HudMessage extends RefCounted
enum Zone { CENTER, NOTICE, PROMPT, CONDITION }
enum Rank { LAIR, ERRAND, PLACE, FOE, EVENT, GIANT, MAP }  # centro: vince il più alto
var rank: int; var title: String; var line: String; var more: String
var color: Color; var line_color: Color
var value: String; var label: String      # "612", "nemici"
var share: float = -1.0; var mark: float = -1.0   # barra (-1 = niente) e la sua tacca
var notches: int; var lit: int; var half: int = -1   # tacche (0 = niente), accese, segno di metà
var seconds: float = -1.0   # conto alla rovescia scritto; -1 = niente
var danger: bool; var urgent: bool        # pericolo; risposta a un tasto (prima nella fila)
var key: String; var good: bool = true    # il tasto; se si può
var draw_symbol: Callable                 # (canvas, dove, grandezza)
static func say(title: String, line: String, color: Color) -> HudMessage
```

- `HudCenter.put(source: StringName, message: HudMessage)`, `shown() -> HudMessage` (null = niente).
- `HudNotices.put(source, message)`: `source` vuoto = in fila; con un nome = resta finché arriva `null`. `shown() -> Array[HudMessage]`, `waiting() -> int`, `run(delta)`.
- `HudPrompt.put(source, message)`, `shown()`. Vince chi ha `key` "E", poi l'ultimo arrivato.
- `HudConditions.put(source, message)`, `shown() -> Array[HudMessage]`, in ordine d'arrivo.
- `AllOutBadge.set_charge(charge: float, maximum: float, next: float)`, `is_ready() -> bool`.
- Ogni pezzo: `frame() -> Rect2`, il riquadro che occupa adesso.
- `Hud.on_message_told(zone: HudMessage.Zone, source: StringName, message: HudMessage)`, `on_choosing_changed(active: bool)`, `on_map_toggled(is_open: bool)`.
- `HudZonesConfig`: `notice_seconds = 4.0`, `busy_seconds = 2.6` (se altri aspettano), `event_open_seconds = 10.0`, `foe_near = 26.0`, `event_near = 45.0`, `hint_times = 2`, `hint_seconds = 6.0`.

**Regola dei due posti:** prima i pericoli; poi, se qualcuno è in fila, un annuncio e un conto alla rovescia; se la fila è vuota, i due conti alla rovescia più recenti.

- [ ] Scrivere in `hud_zones_test.gd` il gruppo "pezzi" (messaggi finti all'`Hud`): dieci annunci → `shown().size() <= 2` a ogni fotogramma e tutti e dieci visti; due conti alla rovescia più un annuncio → l'annuncio è in `shown()`; un pericolo → è il primo subito; con Focus aperto `run` non consuma tempo; al centro `PLACE`, poi `EVENT`, poi `EVENT` null → torna `PLACE`; due tasti insieme → uno solo; All-Out pieno → `is_ready()`.
- [ ] Lanciarla: `tools/godot.sh --headless --path . --fixed-fps 60 res://scenes/tests/test_hud_zones.tscn -- --quit-at-end`. Fallisce: le classi non ci sono.
- [ ] Scrivere i file. Misure (1920x1080), dai bozzetti: centro 680x84 a y 20, righe sotto alte 38 da y 112; orologio a destra, 46; avvisi 420x78 da y 92, passo 90, a 32 dal bordo destro; All-Out 258x50 a y 776; tasto a y 898; condizioni da y 306 sotto il radar, passo 48. Lastra `#0b0d16`, filo e spigolo del colore, titoli bianchi.
- [ ] La prova passa. Commit "I1: i pezzi dello schermo di gioco".

### Task 2: l'HUD comune (vale anche per l'arena)

**Interfaces (Consumes):** `on_message_told` e i pezzi del compito 1.

- [ ] In `hud.gd`: via barra e scritta dell'All-Out, fascia dell'élite, "Attenzione", avviso del level-up saltato, scritte delle ondate; al loro posto `AllOutBadge` e messaggi (`elite` conto alla rovescia, poi "Élite!" in fila; `attack` pericolo; ondata in arrivo conto alla rovescia, ondata in corso condizione). `_class_label` si vede solo nel Focus e nella raffica, col "x2". Il nome della reazione resta al centro, sotto le righe (y 196). Orologio "6:42" grande e "/ 20:00" piccolo.
- [ ] `FoeHeadline` (nodo in `main.tscn`): `on_elite_spawned`, `on_elites_changed`, `on_elite_defeated`, `on_elite_removed`, `on_tamer_position_changed`; manda al centro il più vicino entro `foe_near`: nome dello stadio, vita in percento, barra.
- [ ] `camera_hint.gd` in basso (sopra il tasto), non più a y 120.
- [ ] Collegamenti in `main.tscn`: `choosing_changed` del Tempo → `Hud`; i cinque di `FoeHeadline`.
- [ ] Prove: `test_hud_strip`, `test_elite`, `test_elite_attacks`, `test_waves`, `test_all_out`, `test_focus_clean`, `test_free_camera`. Commit.

### Task 3: i cartelli della brughiera

- [ ] `ZonesHud`: roccaforte → centro (`PLACE`; tacca del guardiano, simbolo del premio, riga: guardiano, terreno cambiato, esercito alla tana, o il suggerimento del luogo le prime `hint_times` volte per `hint_seconds`); tana → centro (`LAIR`); `_tell` → avviso (`on_refused` è `urgent`); all'ingresso niente avviso, lo dice il centro; andatura → avviso; premio, altare, campana, tana → tasto; "1-3 Sali su un mostro per correre" poi "M Mappa" → tasto all'inizio; temporale e quarto → condizioni. Via `news_changed`.
- [ ] `ZonesEventHud`: evento lontano → avviso `event` (coi secondi; i primi `event_open_seconds` anche premio e costo); in corso e nel posto entro `event_near`, o grande carica → centro (`EVENT`); mappa aperta → centro (`MAP`) con premio e costo; roccaforte senza guardiano → avviso `empty_<k>`; viandante → tasto.
- [ ] `ZonesErrandHud`: attività vicina → centro (`ERRAND`, tacche della vena, premio); branco → condizione. `ZonesPassageHud`: tasto, ritorno → condizione. `ZonesObstacleHud`: tasto. `ZonesGiantHud`: tacche → centro (`GIANT`); `line()` → avviso `giant` (pericolo mentre avverte), barra dell'apertura compresa.
- [ ] `tools/moor_scene.py`: `message_told` di ognuno → `Hud on_message_told`; `map_toggled` → `Hud`; via `news_changed`. Rigenerare la scena.
- [ ] Prove: `test_zones_checks` a gruppi, `test_zones_squad`, `test_focus_clean`. Commit.

### Task 4: la prova nella partita vera, le foto, i documenti

- [ ] In `hud_zones_test.gd`, gruppo "partita" (brughiera vera): vicino a una roccaforte il centro è lei col numero giusto; il suggerimento compare due volte e non la terza; evento lontano → avviso, vicino → centro, finito → di nuovo la roccaforte; mappa aperta → niente avvisi e il loro tempo è fermo; gigante sveglio → centro lui, avviso col colpo; discesi nella tana niente roccaforte.
- [ ] Gruppo "testi": per ogni evento, attività, luogo e premio dei dati la scritta sta nella sua lastra senza scendere sotto 16; `frame()` di centro, avvisi, tasto, condizioni, All-Out, radar, spicchi e striscia (3 e 4 caselle) non si toccano.
- [ ] `--shots=<cartella>`: roccaforte, evento lontano, evento vicino, gigante, attività, tutto acceso. Guardarle accanto ai bozzetti.
- [ ] Partita automatica fino a 5 minuti (`test_zones_autoplay -- --events --errands`): nessun errore, e la fila non supera sei avvisi.
- [ ] `CLAUDE.md` (regola: un evento nuovo manda un `HudMessage`, non sceglie un posto), `docs/DIARIO.md`, riga in testa al progetto con l'ok di Davide. Commit, push, revisione finale del ramo, giudizio di Davide.
