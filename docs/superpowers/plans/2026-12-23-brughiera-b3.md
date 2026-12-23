# La brughiera, pezzo 3 (B3): guardiano, allarme, fuggiaschi

**Obiettivo:** una roccaforte finisce con un duello e un inseguimento, non con un contatore a zero.
**Regole:** `docs/PIANO_ZONE.md` (sezione 2) e `docs/PIANO_STRADA.md` (sezioni 5 e 10), approvate. Approvato da Davide il 2026-12-23 ("Comincia il pezzo 3"). I cimeli sono della prova 2: qui il guardiano dà solo il patto.

1. **Il guardiano** (`scripts/zones_spike/zones_guard.gd`, `ZonesGuard`). Quando dell'esercito resta il 20% e il domatore è dentro, annuncio e dopo 2,5 secondi l'élite dell'elemento del luogo, in mezzo. Vita ×1 / ×1,4 / ×1,8 secondo le roccaforti già libere (`on_guardian_wanted` di `ZonesHorde`). Se si esce, torna al centro e tiene la vita che ha.
2. **Gli ultimi 24 per ogni altra roccaforte** non scendono in campo: sono i superstiti. Così ce ne sono sempre.
3. **Caduto il guardiano** la roccaforte è libera, comunque stia il numero. I superstiti smettono di combattere e si radunano fuori, un gruppo per ogni roccaforte rimasta. Partono 3 secondi dopo il patto (fatto o rifiutato), o dopo che il corpo è sparito.
4. **I fuggiaschi** corrono a 9 (12 in sella, 6 a piedi). Travolti cadono al primo colpo. Presa metà del gruppo, gli altri si disperdono e l'allarme lì non arriva; se arrivano, quella roccaforte ha 150 nemici in più.
5. **Si legge:** annunci, numero sopra i gruppi (quanti ne mancano), frecce attorno al domatore, radar e mappa.
6. **Prove:** gruppo `guard` in `test_zones_checks`, foto 6 e 7, partita automatica con patti e inseguimenti. Da misurare: quanto dura un guardiano (obiettivo: circa 40 secondi) e quanti gruppi si prendono (di solito uno).

Scelte di Claude: il punto 2, la metà del gruppo, i fuggiaschi che cadono al primo colpo della sella, il raduno mentre si fa il patto.
