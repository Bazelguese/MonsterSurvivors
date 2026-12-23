# La brughiera, pezzo 4 (B4): premi, crescita, sorteggio

**Obiettivo:** liberare una roccaforte serve a qualcosa di diverso ogni volta, e la squadra cresce con le roccaforti liberate, non coi minuti.
**Regole:** `docs/PIANO_ZONE.md` (sezioni 3 e 7) e `docs/PIANO_CRESCITA.md`, approvate. Approvato da Davide il 2026-12-23 ("Comincia il pezzo 4").

1. **Il sorteggio** (`zones_draw.gd`, `ZonesDraw`). Scelta la squadra, dal codice della partita (6 lettere e numeri) escono elemento, guardiano e premio di ogni roccaforte. Un generatore suo. Tre elementi diversi; uno dei due luoghi più vicini ha un elemento che la squadra batte. Il risultato è una copia di `ZonesConfig`, mandata a tutti (`run_drawn`). Codice sulla mappa (M); per rifare la stessa partita `--code=` o il campo `code`. Vale a parità di squadra.
2. **I premi** (`zones_prizes.gd`, `ZonesPrizes`; dati in `data/zones_spike/prize_*.tres`). Deciso il patto, in mezzo al luogo si accende una luce: **E** per prendere il premio, quando si vuole, una volta sola. Il simbolo si vede dal primo secondo su cartello, barra e mappa.
   - **Cura:** domatore e mostri, riserva compresa; rialza chi è a terra. Se stanno tutti bene resta accesa.
   - **Evoluzione:** un mostro in campo sale di stadio subito. Tutti allo stadio 3: +2 livelli a uno.
   - **Mosse scordate:** un mostro in campo impara una mossa rifiutata, lasciata, o non ancora arrivata. Se poi si rifiuta, il premio resta.
3. **La schermata** (`zones_prize_screen.gd`): poster, titolo e fasce, come le altre. Esc: ci penso dopo.
4. **La crescita:** le quattro regole in `MonsterLevels` ed `EvolutionSystem`, accese solo da `data/config/zones_monster_levels.tres`.
5. **Prove:** gruppi `draw` e `prize` in `test_zones_checks`, foto 8 e 9, `test_monster_levels` e `test_evolution` come prima, partite automatiche con tre squadre: livelli a ogni roccaforte contro la tabella del progetto.

Scelte di Claude: la luce che aspetta (si può inseguire prima i fuggiaschi, o tenere la Cura per dopo), chi è in riserva non si può scegliere, un premio non si perde mai per sbaglio.
