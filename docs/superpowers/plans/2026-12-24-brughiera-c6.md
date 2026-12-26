# Brughiera C6: gli eventi a sorpresa (prova 2a)

Autorizzato da Davide il 2026-12-24 ("Comincia gli eventi"). Progetto: `docs/PIANO_EVENTI.md`. Un evento per atto: **Raduno** (5:00), **La caccia** (10:00), **La grande carica** (15:00). Le vene ci sono già (C4). Il resto degli eventi (prova 2b e 3) non è compreso.

## Decisioni di Davide (2026-12-24)

- Caccia: battuto il guardiano, la roccaforte resta **60 secondi senza guardiano**. Dentro c'è metà esercito, ed è libera appena scende al 20%. Passati i 60 secondi il guardiano torna.
- Grande carica: in un minuto se ne **travolgono 300** (180 senza branchi salvati), col numero grande a schermo.
- Premio della carica: gli eserciti rimasti si dimezzano; se non ce ne sono più, **il gigante parte ferito**, con 3 tacche su 10 già fatte.

## Scelte di Claude (da dire a Davide)

- Raduno: un corrotto conta una volta sola, steso o battuto. Chi viene stretto col patto evolve subito allo stadio 2 (si sceglie la passiva come sempre). Se si lascia stare, chi resta marcia verso l'esercito più vicino come una colonna: si può ancora fermare.
- Caccia: se il guardiano che insegue cade, patto e cimelio subito; uno solo per roccaforte. Il tempo della caccia si ferma mentre si è dentro casa sua. I 60 secondi partono quando il patto è deciso.
- Caccia non vinta: in quella roccaforte escono due guardiani; ognuno offre il patto.
- Carica: 75 secondi per arrivare. Durante la carica non si può uscire dal campo, i premi del livello aspettano la fine, le altre bande non si vedono.
- Il raduno è di una linea che la squadra non ha: un doppione non sarebbe un premio.
- Carica: il 30% è già schierato, il resto arriva in nove ondate, una ogni cinque secondi, dal lato opposto al domatore. Tutti insieme si finivano in venti secondi.
- Travolgere a cavallo non conta per il raduno finché non li stende o li batte: al galoppo vengono solo lanciati in aria.
- Senza roccaforti in piedi la caccia non esce.
- F10 (prova) fa arrivare subito il prossimo evento.

## Pezzi

| File | Cosa fa |
| --- | --- |
| `zones_event_data.gd`, `event_*.tres` | Un evento: atto, durata, frasi, numeri |
| `zones_events.gd` | Il regista: orologi, chiamate, vinto o perso. Solo segnali |
| `zones_event_hud.gd`, `zones_event_view.gd` | Scritte; colonna di luce e bordo del campo |
| `zones_draw.gd` | Un evento per atto, `with_events` per spegnerli nelle prove |
| `zones_war.gd` | La banda dell'evento, eserciti che si dimezzano o crescono |
| `zones_guard.gd` | Il guardiano che caccia, la roccaforte senza guardiano, i due guardiani |
| `zones_horde.gd` | Chi conta per l'evento, chi cade al primo colpo, il prigioniero del raduno |
| `zones_ride.gd`, `zones_pack.gd` | La carica: slancio sempre pieno, branco a cuneo |
| Agganci spenti nel gioco | `TimeSystem.on_scene_held`, `EvolutionSystem.on_stage_ensured`, `SoundSystem.on_rush_changed` |

Prove: gruppi `events`, `events_hunt`, `events_charge` di `zones_checks.gd` (`rush` è una misura), foto 46-49, `--events` nella partita automatica.
