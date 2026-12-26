# Brughiera, prova 1: piano dei passi B1 e B2

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** una partita di prova sulla brughiera grande in cui si va in sella fra tre roccaforti e se ne consuma l'esercito, per rispondere a: *consumare un esercito è divertente?*

**Architecture:** la scena `scenes/tests/test_zones_spike.tscn` eredita `main.tscn` e cambia dati. I sistemi nuovi stanno in `scripts/zones_spike/` e parlano per segnali: `ZonesWar` tiene i conti degli eserciti, `ZonesHorde` (estende `HordeLinks`) fa nascere, guida e toglie i nemici di una banda, `ZonesRide` la sella, `ZonesMoor` disegna, `ZonesHud` scrive. Nel codice del gioco entrano solo aggiunte che da spente non cambiano niente.

**Tech Stack:** Godot 4.7, GDScript tipizzato, renderer Compatibility, Python solo per scrivere le colline e le piante.

**Spec:** `docs/PIANO_ZONE.md` (sezioni 2, 5, 7), `docs/PIANO_STRADA.md`, `docs/PIANO_BRUGHIERA.md` (solo Ferro).

## Global Constraints

- Il gioco vero (`scenes/main.tscn`) resta identico: ogni aggiunta ai suoi script è spenta finché nessuno la collega.
- Numeri in `data/config/zones_spike.tres`, mai negli script. Niente `Engine.time_scale`. Niente nodo per nemico.
- Mappa 480 × 480. Raggio roccaforte 29. Cerchio (-123, -91), Quercia (131, -83), Fonte (-144, 101), tana (0, -179).
- Eserciti 600, 700, 800; vivi attorno 120, 190, 260, mai più di 300; 70% dell'elemento del luogo.
- Colonna di 150 ogni 240 s; pattuglie da 24, tolte dall'esercito del luogo.
- Sella: 1-4, mezzo secondo per salire, da 8 a 12 in 3 s, domatore a piedi 6; mai salto né volo.
- Un nemico tolto perché lontano non è battuto: niente esperienza, il numero non scende.
- Dopo ogni modifica a uno shader: lancio con `xvfb-run` e nessun "SHADER ERROR".

## Review Focus

- Focus, level-up o schermata aperti mentre si è in sella o si preme 1-4: il tasto deve andare solo alla schermata.
- Il mostro cavalcato va a terra, in riserva o evolve: si scende, senza restare appesi.
- Si entra e si esce dal bordo in continuazione: il numero non cambia se non si batte nessuno.
- Si batte gente di una pattuglia o colonna fuori dalle roccaforti: scala dal conto giusto.
- L'orda è piena (`capacity`) o i nemici chiesti non nascono tutti: il conto in campo resta uguale a quello vero.

## Task 1: la terra (B1)

**Files:** create `tools/moor_data.py`, `data/terrain/moor.tres`, `data/config/moor_arena.tres`, `scripts/zones_spike/zones_config.gd`, `scripts/zones_spike/stronghold_data.gd`, `data/config/zones_spike.tres`, `data/zones_spike/*.tres`, `scripts/zones_spike/zones_moor.gd`, `shaders/moor*.gdshader*`, `art/moor/plants.png`, `scenes/tests/test_zones_spike.tscn`, `scripts/zones_spike/zones_checks.gd`, `scenes/tests/test_zones_checks.tscn`; modify `squad_select.gd`, `project.godot`, `squad_screen_test.gd`.

**Interfaces — Produces:** `StrongholdData{display_name, center, radius, army, element, landmark}`; `ZonesConfig{strongholds, lair, roads(), ...}`; `ZonesMoor.on_stronghold_freed(index: int)`, `ZonesMoor.freed_reach(index) -> float`.

- [x] Prova `terra`: `terrain.rect()` copre l'arena da ogni lato; pendenza massima campionata ≤ 30°; dentro ogni roccaforte dislivello ≤ 1,5; tutti i nodi con `terrain` hanno la brughiera e tutti quelli con `arena` la sua arena.
- [x] Le colline, gli shader (dalla prova video, con le zone libere in un elenco) e la vista a riquadri; piante e massi in pochi riquadri ripetuti.
- [x] Comando "Prova la brughiera" (tasto V, `open_moor_game`, campo `moor_game_scene`).
- [x] Lancio con `xvfb-run`, foto dei tre luoghi e della tana, guardate. Commit.

## Task 2: la sella (B1)

**Files:** create `scripts/zones_spike/zones_ride.gd`; modify `tamer.gd` (`on_pace_changed(multiplier: float)`, `on_seat_changed(height: float)`), `squad.gd` (`on_ridden_changed(monster: int)`, `saddle_changed(height)`), `camera_rig.gd` (`on_ride_share_changed(share: float)`).

**Interfaces — Produces:** `ZonesRide` segnali `mounted_changed(monster: int)`, `pace_changed(multiplier: float)`, `momentum_changed(share: float)`, `trample_requested(center: Vector2, way: Vector2, radius: float, damage: float, source: int)`, `charge_requested(center: Vector2, way: Vector2, radius: float, source: int)`, `refused(reason: String)`; riceve `on_hostile_ground_changed(inside: bool)` e `on_stronghold_entered(index: int)`.

- [x] Prova `sella`: dopo mezzo secondo si è su; dopo 3 s la velocità misurata è 12 ± 0,3; fermi si torna a 8; a piedi 6; il mostro cavalcato non emette `base_attack_fired` né aree; gli altri sì.
- [x] Prova `sella e schermate`: in Focus e con una schermata aperta 1-3 non fa salire; KO e cambio con la riserva fanno scendere; in terra nemica non si sale.
- [x] Costruzione, prove verdi, commit.

## Task 3: gli eserciti (B2)

**Files:** create `scripts/zones_spike/zones_war.gd`, `scripts/zones_spike/zones_horde.gd`; modify `horde.gd` (guida per nemico: `_guided`, `_guides`).

**Interfaces — Produces:** `ZonesWar` segnali `band_wanted(band: int, amount: int, center: Vector2, radius: float, element: TypeData, share: float, stage_two_share: float, spots: PackedVector2Array)`, `band_ordered(band: int, chases: bool, center: Vector2)`, `band_dismissed(band: int)`, `armies_changed(armies: PackedInt32Array)`, `hostile_ground_changed`, `stronghold_entered`, `stronghold_left`, `stronghold_freed`, `column_departed(target: int, size: int)`, `bands_moved(centers, sizes)`; `ZonesHorde` segnali `band_born(band, amount)`, `band_lost(band, amount)` (battuti), `band_returned(band, amount)` (tolti), `trampled(count: int, blocked: bool)`.

- [x] Prova `esercito`: si entra, in campo arrivano 120; ucciderne 50 porta il numero da 600 a 550 e i vivi tornano 120; con l'esercito a 60 ne restano 60; a zero parte `stronghold_freed` una volta sola.
- [x] Prova `uscita`: fuori dal bordo l'orda si ferma poco oltre, chi resta lontano sparisce, il numero è lo stesso di prima e nessuno dà esperienza.
- [x] Prova `conti`: in ogni momento, per ogni banda, i vivi contati nell'orda sono quelli che crede la guerra, anche dopo 200 uccisioni a caso (l'ultimo degli array prende il posto di chi esce).
- [x] Prova `colonna e pattuglie`: la colonna arriva e somma; colpita per strada somma solo i rimasti; una pattuglia battuta scala dal suo luogo.
- [x] Costruzione, prove verdi, commit.

## Task 4: leggerla e misurarla (B1-B2)

**Files:** create `scripts/zones_spike/zones_hud.gd`, `scripts/zones_spike/zones_autoplay.gd`, `scenes/tests/test_zones_autoplay.tscn`; modify `DIARIO.md`, `CLAUDE.md`.

- [x] Nome e numero quando si è vicini; sul radar i luoghi, la tana, la colonna (sul bordo se lontani); mappa grande col tasto M; frasi corte per liberata e colonna.
- [x] Bot che va in sella da un luogo all'altro e combatte: scrive battuti al secondo per roccaforte, tempo per liberarla, livelli.
- [x] Prova del gioco vero: `test_autoplay` 60 s su `main.tscn` senza errori. Diario, `CLAUDE.md`, PR. **Qui si ferma e gioca Davide.**

## Dopo il giudizio di Davide

B3 (guardiano, allarme, fuggiaschi), B4 (premi, crescita, sorteggio), B5 (tana, boss che cresce): ognuno avrà il suo piano. In B1-B2 un esercito a zero libera subito la roccaforte, e l'unico pezzo di crescita già acceso è l'esperienza dei mostri più cara (17 per livello invece di 8), perché con tanti nemici in più i livelli arriverebbero a raffica.

## Com'è andata (2026-12-23)

I quattro task sono fatti. Differenze dal piano: i segnali veri sono quelli scritti in testa a `zones_war.gd`, `zones_horde.gd`, `zones_ride.gd` e `zones_hud.gd` (nomi e parametri cambiati lavorando: `band_wanted` porta i posti già scelti, `band_moved` sostituisce `bands_moved`, la carica è `charge_shown` più `trample_requested`); la scena la scrive `tools/moor_scene.py`; le prove sono `test_zones_checks.tscn -- --only=ground|ride|war|shots`.
