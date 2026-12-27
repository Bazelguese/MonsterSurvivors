# Il boss in 3D, passo B4: attacca

Progetto: `docs/superpowers/specs/2026-12-26-boss-3d-design.md`. B3 approvato da Davide il 2026-12-26 ("Duello ok, fai B4").

**Cosa si vede:** ogni attacco ha il suo gesto, e la mano arriva nell'istante in cui arriva il colpo.
**Vincoli:** nessun numero del duello cambia (danni, tempi, vita, Squilibrio); col corpo spento il duello è identico a prima; mai un `if` sul corpo in `DuelStage`.

| Pezzo | Dove | Cosa fa |
|---|---|---|
| Il gesto di un attacco | `BossAttackData.gesture`: SLAM, SWEEP, SNAP, CAST | un dato per attacco, scritto da `tools/boss_data.py` |
| Colpi a tempo | `BossModel.strike(kind, target, seconds, side)`, `cast_at(target, seconds)` | il movimento carica più piano o più svelto (o parte già caricato) e il colpo cade dopo `seconds`; l'ultimo tratto è sempre alla sua velocità |
| Mano fermata | `BossModel.rebound()` | la mano rimbalza indietro se qualcuno ferma il colpo |
| Resta piantato | movimento nuovo `stuck` nel forno, `BossModel.pin(on)` | la mano destra è incastrata a terra e lui tira; colpisce con le altre e ci ritorna |
| Massa carica | `BossModel.ember` | resta accesa: attacco speciale in arrivo, "Si carica" pieno |
| Il regista | `DuelBoss.attack`, `blow_moves`, `throws_from`, `blow_stopped`, `plant`, `charge`, `alarm_moves`, `recover_seconds` | la creatura fa quello di sempre, il corpo i movimenti |
| Colpo in volo | `DuelSparks.pull(id, from)` | la luce parte dalla mano che cala, o dalla gabbia, e finisce sulla strada di prima |
| Allarme | `DuelAlarm` avvisa a ogni fase | corre sulle quattro mani, resta sospeso, torna correndo |
| Nomi | `boss_data.py`, `zampata.tres` | Manata, Risacca, Manrovescio |

**Raffiche:** mani alternate; il gesto dopo parte appena l'altra mano ha toccato.
**Da lontano:** il momento forte è quando il colpo scatta (a metà del suo volo), non quando arriva.
**Colpo su tutti:** è sempre una spazzata.

**Da guardare in particolare:** due colpi a 0,35 s; il bersaglio che cambia a metà (qualcuno si mette in mezzo); il boss che va a terra o il duello che finisce durante un attacco; il boss confuso che si colpisce da solo; l'allarme spento; da piantato.

**Prove:** scena nuova `test_duel_boss_attacks` (la mano batte entro 0,05 s dal colpo in tutti gli attacchi e i bersagli, con 2, 3 e 4 mostri) e in `test_boss_model`; le prove del duello col corpo spento (uguali) e acceso; `test_duel_help_scenes -- --only=views` e `test_duel_alarm -- --only=rush` con `--body` a zero; `test_duel_balance` uguale a prima.

## Seconda versione (chiesta da Davide il 2026-12-26)

| Pezzo | Dove |
|---|---|
| I colpi da vicino senza disegni: mano addosso, vittima schiacciata, spazzata, stretta | `DuelBoss.hits_by_hand`, `hand_lands`; `victims` di `BossBodyData`; `DuelStage._blow_spot` |
| Schegge in 3D | `DuelRubble`, `shaders/duel_rubble.gdshader` |
| Due mani insieme | `slamB`, `snapB` nel forno; `both_hands` di `BossAttackData` |
| La presa | `grabL`, `grabR` nel forno; `Gesture.GRAB`, `presa.tres`; `DuelGrab`; `BossModel.gripped` |
| Gli attacchi del corpo oltre a quelli della creatura | `BossBodyData.attacks`, `BossData.attack_list()` |

Prove in più: `test_duel_boss_attacks -- --only=hand` e `--only=grab`.

## Terza versione (chiesta da Davide il 2026-12-26)

Parole sue: "la presa è bella ma vorrei che fosse più coerente, se la vedi non vengono presi bene e spesso clippano"; "vorrei che l'attacco tipo sweep minacciasse tutti, mostri e domatore"; "un'altra che batte i pugni forte 4 volte in maniera casuale contro il terreno prendendo bersagli casuali".

Decisioni sue: contro la spazzata chi interviene protegge tutti; i bersagli dei pugni si vedono prima; contro i pugni chi interviene ferma solo quelli su uno.

| Pezzo | Dove |
|---|---|
| Presa: mano di piatto dietro al bersaglio, dita attorno ai fianchi, tutti e due un pezzo solo | `clasp`, `fists`, `grab` in `tools/boss_moves.py`; `BossModel.fit_grip`, `grip`; `DuelFigure.held`, `grip_width`; `DuelGrab` |
| Pugno a terra | `poundL`, `poundR` nel forno; `Gesture.POUND`; `data/bosses/attacks/pugni.tres` |
| Chi prende ogni colpo | `DuelBlows`; segnali `blows_told`, `hit_turned`; `THREAT_ALL` |
| Aiuti quando prende tutti | `DuelInterventions` (`helped`, `guarded_hits`, `share_of(piano, chi)`); `spread_help` di `duel.tres` |
| Quanto fa la spazzata a testa | `sweep_shares` di `BossBodyData` |
| La scena | `pass_over`, `scatter` di `DuelBoss`; `_marks` di `DuelStage` |
| La schermata | `attack_line`, `help_reach`, `is_aimed`, `is_threatened` di `DuelHudState` |

Prove in più: `test_duel_blows`; `test_duel_boss_attacks -- --only=all` e `--only=pounds`.

## Quarta versione (chiesta da Davide il 2026-12-26)

- L'attesa mostra il colpo vero: `ready_*` nel forno, `BossModel.poise`, `DuelBoss.choose` chiamato da `DuelStage.on_boss_preparing`; il braccio scelto lì resta quello fino al colpo.
- Braccia: pollici all'interno, `ELBOW_FREE` al posto della torsione libera, mani lontane dalla spalla; controlli nuovi nel forno.
- La mano che minaccia si accende (`menace_*`).
- Prova nuova: `--only=wait`.
