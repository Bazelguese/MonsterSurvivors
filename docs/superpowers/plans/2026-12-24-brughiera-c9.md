# Brughiera C9: gli altri cinque eventi (prova 2b)

Autorizzato da Davide il 2026-12-24 ("Unisci e continua"). Progetto: `docs/PIANO_EVENTI.md`, sezione 3 e 7. Eventi: **Il viandante**, **Filone aperto** (atto primo), **I ladri**, **Assalto** (atto secondo), **Luna rossa** (atto terzo). Le vene che mancano vengono subito dopo, in un pezzo a parte.

## Decisioni di Davide

Quelle del progetto: cosa succede, premio e prezzo di ognuno. Un evento che non ha senso non esce.

## Scelte di Claude (da dire a Davide)

- Il mazzo: per ogni atto gli eventi si mescolano dal codice; esce il primo che ha senso in quel momento. Quindi la grande carica non c'è in tutte le partite: una su due arriva la Luna rossa.
- Viandante: sta su un sentiero, e ci si può andare già durante la chiamata. Si preme E, si sceglie quale cimelio dare (Esc = ci ripenso), poi uno fra tre. Senza cimeli: tutti sani, come il premio Cura.
- Filone: parte da 3 livelli a tutta la squadra e scende a zero in 40 secondi. Ne vanno battuti 50 su 60: si prende quello che resta. Si apre quando ci si arriva, o finita la chiamata.
- Ladri: 24, veloci. Toccano il domatore, prendono un cimelio a caso e corrono alla tana, un po' più in fretta di chi va a piedi. Non fanno male. Battuti 16, il cimelio torna e se ne sceglie un altro. Se si battono prima del furto vale lo stesso.
- Assalto: esce metà dell'esercito in piedi più vicino. Battuti 200 in 75 secondi (prima 120: troppo facile, misurato) gli altri si disperdono. Se scade il tempo, o ci si allontana di 70 passi, rientrano: di quell'esercito resta al massimo tre quarti.
- Luna rossa: chi è in campo diventa stadio 2. Battuti 200 nel minuto (prima 100: troppo facile, misurato), il duello comincia con l'All-Out pieno. L'esperienza doppia vale comunque.
- F10 fa arrivare gli otto eventi uno dopo l'altro, e se uno non può uscire dice perché.

## Pezzi

| File | Cosa fa |
| --- | --- |
| `zones_event_data.gd`, `tools/moor_data.py` | Cinque generi nuovi, simboli, numeri |
| `zones_draw.gd` | Il mazzo mescolato di ogni atto |
| `zones_events.gd` | Le regole dei cinque eventi, `why_not` |
| `zones_war.gd` | Ladri in marcia, metà esercito che esce, tutti stadio 2 |
| `zones_horde.gd` | Chi corre a un passo suo, chi cresce di stadio |
| `zones_relics.gd`, `zones_relic_screen.gd` | Dare, perdere e ritrovare un cimelio |
| `zones_event_view.gd`, `zones_event_hud.gd`, `zones_hud.gd` | Il viandante, la colonna che cala, la luce rossa, le scritte, il cimelio spento sulla mappa |
| Agganci spenti nel gioco | `on_levels_shared` e `on_xp_scaled` di `MonsterLevels`, `on_xp_scaled` di `ProgressionSystem`, `on_charge_scaled` dell'All-Out, `on_all_out_gifted` di `DuelGate` |

Prove: gruppi `events_trader`, `events_gusher`, `events_thieves`, `events_assault`, `events_moon` di `zones_checks.gd`, foto 56-60, `--events` nella partita automatica.
