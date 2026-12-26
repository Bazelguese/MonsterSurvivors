# Brughiera C8: gli ostacoli (Rovi e Rupe)

**Obiettivo:** ogni roccaforte ha dentro un ostacolo della corruzione; rotto dal mostro dell'elemento giusto cambia l'arena e toglie il 25% di vita ai nemici normali di quella roccaforte.
**Progetto:** `docs/PIANO_OSTACOLI.md` (sezioni 2, 3, 5, 8). Palude, Pietra e i passaggi restano alla prova 3.

## Deciso da Davide
- L'ostacolo sta dentro l'arena e, rotto, la cambia e indebolisce l'orda ("Sì, così reggono"). Niente ingressi laterali.
- Si comincia adesso, in questa prova: "Unisci e continua" dopo la domanda "comincio gli ostacoli?".

## Scelte di Claude (da dirgli)
- Coi soli due tipi, su cinque roccaforti ne escono tre di uno e due dell'altro (lo dice il codice). Se la squadra di partenza ne sa rompere uno, è in una delle due roccaforti più vicine. La regola "in almeno una no" vale solo quando la squadra ne sa rompere un tipo solo: torna piena con quattro tipi.
- Rotto l'ostacolo, per 8 secondi di gioco un mostro dell'altro elemento può colpirlo ancora: scatta la reazione della coppia (raggio 14).
- Chi è a terra non rompe niente, nemmeno dalla riserva.
- Il terreno nuovo usa gli stati che ci sono già: braci = scottato entrando; rovi sani = rallentati e punti; macerie = sbilanciati entrando e lenti; schegge = si taglia chi si muove. Danni piccoli: la vita tolta è la stessa per tutti.
- Liberata la roccaforte con l'ostacolo in piedi, l'ostacolo si secca e sparisce.

## Pezzi
1. **Dati:** `ZonesObstacleData` (`obstacle_*.tres`), `ZonesGroundData` (`ground_*.tres`), due posti per luogo (`obstacle_spots`), tutto da `tools/moor_data.py`.
2. **Sorteggio:** `ZonesDraw._obstacles` con un caso suo (`codice + " ostacoli"`), `with_obstacles`, `keys_drawn`.
3. **Regole:** `ZonesObstacles` (solo segnali): colpo, tasto E, coppia, conti di cosa resta.
4. **Orda:** `ZonesHorde.on_ground_changed`, `_tread`; vita per banda.
5. **Da vedere:** `ZonesObstacleView` (+ `moor_obstacle.gdshader`), terreno in `moor_ground.gdshader`, `ZonesObstacleHud`, mappa grande in `ZonesHud`.
6. **Schermate:** primo mostro, offerte, patto: "Rompe la Rupe: 2 sulla mappa".
7. **Prove:** gruppo `obstacles` di `test_zones_checks`, foto, partita automatica con `--break=all` per misurare quanto si accorcia la battaglia.
