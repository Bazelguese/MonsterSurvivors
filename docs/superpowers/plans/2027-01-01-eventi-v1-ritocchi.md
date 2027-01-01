# Eventi della brughiera, passo V1: orari e sei ritocchi

**Spec:** `docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md` (approvato da Davide il 2027-01-01, "Approvo, comincia dai ritocchi"). **Obiettivo:** gli eventi di prima si giocano meglio, senza disegni nuovi. Esecuzione: in questa sessione, una prova per ogni ritocco.

**Vincoli:** dati in `.tres` scritti dai forni (`tools/moor_data.py`, `tools/moor_scene.py`, poi `wood_data.py` e `wood_scene.py`); sistemi che parlano solo a segnali; stesso codice della partita = stessi luoghi, attività e ordine degli eventi di prima.

| | File | Cosa | Prova (`test_zones_checks -- --only=...`) |
|---|---|---|---|
| 1 | `zones_draw.gd`, `zones_config.gd` (`event_sway`) | ogni atto fra un minuto prima e uno dopo, con un caso suo | `events`: 60 codici, sempre entro il minuto, stesso codice stesso orario, mazzi uguali |
| 2 | `zones_events.gd` (`_aim_storm`), `storm_grab`, `storm_settle` | le nuvole seguono il domatore; vicino a una roccaforte si fermano lì, se no su di lui | `events_storm` |
| 3 | `zones_events.gd` (`_raise_gusher`), `gusher_*` | 10 caduti insieme = il filone risale, con un massimo | `events_gusher` |
| 4 | `zones_horde.gd` (`_strike_one`), `hunt_place_harm` | i colpi dei luoghi fanno il triplo al guardiano a caccia | `events_hunt` |
| 5 | `zones_horde.gd` (`on_elite_attack_landed`), `colossus_crush` | il pestone schiaccia i nemici comuni attorno | `events_colossus` |
| 6 | `zones_events.gd`, `moon_*`, segnale `elite_wanted` | tre premi a 100, 200 e 300; la luna dura di più; élite dopo i 200 | `events_moon` |
| 7 | `zones_events.gd`, `zones_war.gd`, `zones_guard.gd`, `zones_horde.gd` | si sceglie chi perde; `war_worn` diventa per parte, `war_picked`, `band_helped` | `events_war` |

**Da tenere d'occhio:** la roccaforte scelta che si libera mentre le nuvole arrivano; un colpo largo che prende tutte e due le parti della guerra; il filone che risale all'infinito con un attacco continuo; la luna che finisce mentre si dà un premio; il Colosso chiuso in una roccaforte, che pesta anche lì.

Alla fine: partite automatiche intere in brughiera e Bosco, `CLAUDE.md`, `PIANO_EVENTI.md`, diario.
