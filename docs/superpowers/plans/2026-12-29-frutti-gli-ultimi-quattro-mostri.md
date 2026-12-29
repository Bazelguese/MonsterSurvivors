# I frutti dell'attacco base: montone, scorpione, pipistrello e axolotl — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** i 45 frutti funzionano anche sugli ultimi quattro mostri del gioco, ognuno col suo modo di attaccare, nell'orda e nel duello. Dopo, tutti e venti possono mangiare.

**Architecture:** nessun sistema nuovo. Quattro schede (`BaseShotData`) coi loro disegni. Scorpione e axolotl passano già da `_repeat_hit`, quindi da `SquadFruits`; montone e pipistrello attaccano correndo addosso al nemico (`SquadCharges.butt`), e lì il colpo coi frutti parte **quando il corpo arriva**. Il risucchio dell'axolotl diventa una cosa che il suo colpo si porta dietro ovunque vada.

**Tech Stack:** Godot 4.7, GDScript tipizzato, dati scritti da `tools/fruits.py`, disegni di `tools/vfx_fruits_four.py` e `tools/vfx_duel_base_four.py` (nuovi, come quelli degli otto).

**Spec:** `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md`. Modello: `2026-12-29-frutti-gli-otto-mostri-nuovi.md` con le sue scelte.

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-29 ("Sì"), insieme all'altro piano della stessa data.**

**Cosa potrai fare.** Quello che fai con gli altri sedici: **F5** in partita o nel duello di prova, **Q** la pagina, **1-9** il frutto, **E** il mostro dopo, **X** svuota.

**Cosa vedrai**

| | Oggi | Se il colpo vola (Boomerancia, Orbitangerino e simili) | Raggio (Susinferno) |
| --- | --- | --- | --- |
| **Montone** | corre addosso a chi ti è più vicino, dà la zuccata e torna | corre lo stesso, e all'urto dalla fronte si stacca una testata di brace, con le corna a ricciolo, che travolge la fila | smette di correre: dalla fronte escono riccioli di fuoco, uno dietro l'altro |
| **Scorpione** | la coda cala su chi ha vicino | il pungiglione di pietra si stacca e rotola, largo e lento | una coda di sassi lunghissima che spazza |
| **Pipistrello** | una picchiata veloce, poi risale | scende lo stesso, e all'arrivo partono due falci incrociate che girano | artigliate che scattano in fila, velocissime |
| **Axolotl** | apre la bocca e tira a sé un nemico | una bocca d'acqua scura che vola e **trascina verso di lui** chi tocca | un risucchio continuo: gli anelli corrono all'indietro, verso la sua bocca |

Gli altri frutti fanno quello che fanno già. Nel duello ognuno ha il suo colpo disegnato addosso al boss.

**Scelte mie, da correggere se non ti tornano:**

- **Montone e pipistrello continuano a buttarsi addosso ai nemici** anche coi frutti: è il loro carattere. Solo col raggio stanno al loro posto. Con Dattilografo la corsa si accorcia, se no perderebbero metà dei colpi.
- **L'axolotl tira solo col colpo vero,** non con le copie, se no con cinque frutti ti porterebbe addosso mezza orda. Con Coccolpo, che spinge via, li risucchia e poi li sputa.
- **La rabbia del montone** cresce come oggi, contando solo le zuccate vere, quindi non si arrabbia cinque volte più in fretta. La carica che fa da solo quando è furioso non è un attacco base, e i frutti non la cambiano.
- **Il pipistrello rapisce come oggi.** I colpi dei frutti non toccano chi ha in mano.
- **La zavorra dello scorpione** rende più forte anche il colpo coi frutti, perché rende più forte il suo attacco. Lo stesso per le branchie dell'axolotl.

**Non c'è:** i modelli dei frutti (l'altro piano), gli alberi (F5), il bilanciamento (F6).

## Global Constraints

- **Senza frutti niente cambia**, cifra per cifra: `tools/horde_fingerprint.gd` uguale al ramo principale, e `test_ram`, `test_scorpion`, `test_bat`, `test_axolotl` coi loro duelli.
- Mai un `if` sul nome di un mostro o di un frutto: le differenze sono dati (`SHOTS`, `SHEETS` di `tools/fruits.py`) o il genere dell'attacco (`BaseAttack`).
- Nessuna funzione di domanda nuova all'orda.
- Rabbia e risucchio solo dal colpo originale. Le copie sugli élite fanno `copy_elite_share`.
- La portata di un colpo che vola non è mai più corta di quanto il mostro vede oggi.
- Tutto col tempo del gioco; niente nodi per colpo; non pesa più del caso peggiore di oggi.
- Prove: `tools/godot.sh --headless --fixed-fps 60 --path . res://scenes/tests/<scena>.tscn -- --quit-at-end`.

## Review Focus

1. **Il montone in sella, in coda nel Focus o piantato a fare da muro**: oggi colpisce solo chi ha a due passi; con un colpo che vola deve tirare fin dove il colpo arriva, senza muoversi. (Task 2)
2. **Il bersaglio muore mentre il montone corre**: oggi la zuccata va a vuoto; un colpo che vola parte lo stesso nel verso in cui correva, e l'attacco non resta a metà (carica, fila e bocconi contati una volta). (Task 2)
3. **Rapimento e Salta su! durante un attacco coi frutti**: la discesa per prendere una preda non lancia mai il colpo, e il raggio acceso lo segue senza saltare. (Task 2)
4. **L'axolotl col risucchio continuo su un élite o un nemico inchiodato**: non lo sposta oltre quanto fa oggi un boccone, e non lo tira attraverso l'acqua o la pietra del canyon. (Task 3)
5. **Camamelonte fra uno che corre e uno che non corre**: il furetto con la forma del montone resta dov'è, il montone con quella del furetto corre e stocca. (Task 2)

## I file

| File | Cosa cambia |
| --- | --- |
| `tools/fruits.py`, `data/base_shots/{agnello,scorpione,pipistrello,axolotl}.tres`, `data/monsters/*.tres` | quattro schede |
| `scripts/systems/squad_charges.gd` | `butt` e `_strike` chiedono a `SquadFruits`; tempi della corsa |
| `scripts/systems/squad_fruits.gd` | il risucchio nel colpo vero; un raggio conta una zuccata per scatto-attacco |
| `scripts/systems/fruit_shots.gd`, `fruit_beams.gd` | il tiro verso il mostro, tolto alle copie e diviso fra gli scatti del raggio |
| `tools/vfx_fruits_four.py`, `tools/vfx_duel_base_four.py` | otto disegni per l'orda, otto per il duello |
| `scripts/ui/fruit_four_test.gd`, `scenes/tests/test_fruit_four.tscn` | le prove, un gruppo per mostro |
| `scripts/ui/roster_lines.gd` | `NO_FRUITS_YET` si svuota |

---

### Task 1: Le schede e i disegni dell'orda

| Scheda | radius | speed | reach | orbit | copy_gap | raggio: lungo, largo, gradi/s | altro |
| --- | --- | --- | --- | --- | --- | --- | --- |
| agnello | 0.6 | 9 | 7 | 2.0 | 1.2 | 3.5, 1.0, 180 | at_target |
| scorpione | 0.75 | 6 | 6 | 2.4 | 1.5 | 4.5, 0.9, 140 | at_target |
| pipistrello | 0.45 | 14 | 7 | 1.8 | 0.8 | 4, 0.5, 360 | at_target |
| axolotl | 0.55 | 8 | 6.5 | 2.0 | 1.1 | 4, 1.1, 160 | at_target, one_only |

- [ ] **Step 1:** prove `test_fruit_four -- --only=schede`: `RosterLines.eaters()` è tutto il roster; ogni scheda ha `sheet` e `beam_sheet`; `reach` ≥ `base_attack_range`; `python3 tools/fruits.py --check` dice 0. Falliscono.
- [ ] **Step 2:** tabelle e schede. In volo `fruit_brow` (fronte di brace, rotola), `fruit_stinger` (rotola), `fruit_scythes`, `fruit_maw`; raggi `fruit_ray_curls`, `fruit_ray_tail`, `fruit_ray_claws`, `fruit_ray_gulp` (gli anelli corrono all'indietro). Regole di sempre: colore dalla riga dell'elemento, niente bagliori, cose che corrono e mai strisce, `drawn_radius` uguale a `radius` salvo dove il disegno sporge.
- [ ] **Step 3:** anteprime guardate, import, prove verdi, `test_shader_warmup`; commit.

### Task 2: Montone e pipistrello

**Interfaces — Produces** (in `SquadCharges`, usate solo coi frutti):

```gdscript
# Quanto più svelta è la corsa di m: 1 senza frutti; mai così lenta da non stare nell'attesa.
func _hurry(m: int) -> float
# Il colpo di m arrivato in at: coi frutti parte da dove sta lui, verso toward.
func _strike(m: int, at: Vector2, toward: Vector2) -> void
```

- [ ] **Step 1:** prove `--only=montone|pipistrello`, che falliscono:
  - senza frutti `base_area_attack_fired` negli stessi istanti e posti di prima;
  - Doppianana: due zuccate all'urto, **un** terzo di rabbia; Pomodorosso brucia chi prende;
  - Boomerancia: il corpo si ferma dove si fermerebbe oggi, il colpo nasce lì e torna a lui;
  - Orbitangerino: gira attorno al mostro anche mentre corre, senza scatti;
  - Susinferno: niente corse, il raggio parte da lui, la rabbia cresce al passo di una zuccata per intervallo;
  - Dattilografo maturo sul pipistrello: colpi partiti in 10 secondi ≥ 90% di quelli che l'attesa promette;
  - Melontano: non corre da nessuna parte, cade sul gruppo più fitto;
  - Review Focus 1, 2, 3 e 5.
- [ ] **Step 2:** `butt` cerca con `_fruits.aim` (per BUTT l'origine è il domatore, per SWOOP il mostro); il corpo non corre oltre `base_attack_range`, il resto lo fa il colpo. `_strike` passa da `_fruits.fire_area`; se il colpo vola parte anche se lì non c'è più nessuno. Chi cade dal cielo, gira o fa la guardia non ha bisogno di correre: parte subito.
- [ ] **Step 3:** la rabbia sale in `_strike` e, col raggio, a ogni scatto che vale un attacco (`hold_beam`, dove si carica già la batteria).
- [ ] **Step 4:** prove verdi, `test_ram`, `test_bat`; commit.

### Task 3: Scorpione e axolotl

- [ ] **Step 1:** prove `--only=scorpione|axolotl`, che falliscono:
  - scorpione: con 12 pezzi addosso il colpo in volo fa 1,48 volte; Cocomerone non cambia quanti pezzi raccoglie; col peso il raggio lo segue;
  - axolotl: senza frutti un boccone, uno solo tirato di 1,3; Trapera: chi è toccato finisce più vicino a **lui**, non al colpo; Doppianana: tira uno, non due; Kumquattro maturo: spostati in tutto al più quanto dal colpo vero; Susinferno: in un intervallo tira quanto un boccone; Coccolpo: li spinge via e basta; Trapianto presta la corruzione anche al colpo coi frutti;
  - Review Focus 4, nel canyon.
- [ ] **Step 2:** `_own_attack` mette `knockback` e `tugs_to` per GULP; `as_copy` li toglie; il raggio li divide per gli scatti di un intervallo; la spinta di un frutto li sostituisce.
- [ ] **Step 3:** prove verdi, `test_scorpion`, `test_axolotl`, `horde_fingerprint` uguale; commit.

### Task 4: Il duello

- [ ] **Step 1:** `test_duel_fruits` e `test_duel_fruit_look` prendono i quattro da soli svuotando `NO_FRUITS_YET`: falliscono.
- [ ] **Step 2:** in `BASE_HITS`, colpo e raggio (reazione del boss): montone fronte rovente che sbatte sul petto (PUSH); scorpione pungiglione dall'alto (PRESS); pipistrello due artigliate incrociate che strappano scintille (TWIST); axolotl bocca scura che si chiude e tira (PULL). Poi `vfx_bake`, `link_duel_hits.py`, `fruits.py`, import.
- [ ] **Step 3:** una prova: con Doppianana e Ventananas rabbia e schegge salgono di una tacca sola per attacco, le branchie non si spendono.
- [ ] **Step 4:** foto col boss normale e col Padrone; `colpo`, `frutti`, `resta`, `test_duel_hud -- --only=fruits`, `test_duel_ram|scorpion|bat|axolotl`; commit.

### Task 5: Prova generale

- [ ] Combinazioni: due squadre in più in `CREWS` (`agnello,scorpione,pipistrello` e `axolotl,agnello,pipistrello`), tutte le coppie e un sesto delle terne; duello `--only=tutte` per i quattro.
- [ ] Peso (`--only=peso --crew=7|8`); classifica dei 45 su montone, pipistrello e axolotl: nessun frutto sotto il minimo di oggi.
- [ ] Partite automatiche con e senza frutti nella tabella della spec.
- [ ] Revisione indipendente, correzioni con la prova prima; filmati per Davide, documenti, PR.
