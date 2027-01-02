# I frutti dell'attacco base sugli altri 34 mostri

**Davide, 2027-01-02: "Sì, comincia dai frutti".** Gli avevo proposto: scheda dell'attacco base, prova di ogni frutto, disegni per il duello, a gruppi. Con questi i frutti li mangiano tutti e 54.

Modello: `2026-12-29-frutti-gli-ultimi-quattro-mostri.md`. Nessun sistema nuovo: una scheda (`BaseShotData`) e quattro disegni a testa, e l'aggancio nel punto da cui parte il suo attacco. Le schede e i disegni li scrive `tools/fruits.py`; i disegni stanno in `tools/vfx_fruits_giro_a.py` … `_d.py` (in volo e raggio) e `tools/vfx_duel_base_giro_a.py` … `_d.py` (nel duello).

| Giro | Mostri |
| --- | --- |
| A | cavalluccio, cervo, scoiattolo, clamidosauro, elefante, pesce palla, upupa, formica |
| B | cuculo, martin pescatore, istrice, lucciola, ghepardo, rana, gipeto, bruco |
| C | grillo, canocchia, casuario, diavolo spinoso, cactus, calamaro, rana pescatrice, chitone, vespa |
| D | planaria, fregata, ragno palombaro, megattera, granchio, ratto canguro, serpente, geco, stella canestro |

## Le scelte fatte da Claude

*Cosa, e perché. Si cambiano tutte.*

**Per tutti**
- **Quello che un mostro mette di suo nell'attacco lo porta solo il colpo vero**, mai le copie: la bolla della canocchia, la raschiata del chitone, il foro della vespa, il segno del geco, il filo del bruco, il Rincaro del cavalluccio. Se no con cinque frutti le sue meccaniche si riempirebbero cinque volte più in fretta (`drop_own` di `AttackInfo`).
- **Il corpo fa quello che faceva.** Vespa e fregata si tuffano lo stesso, fin dove si tuffano oggi, e il colpo parte quando arrivano; stanno ferme solo col raggio e coi colpi che cadono dal cielo, girano o fanno la guardia.
- **Una reazione per attacco:** con più copie sullo stesso nemico segnato scatta una volta.

**Uno per uno**
- **Cavalluccio, diavolo, stella canestro:** danno più colpi insieme (due occhi, tre spine, una per braccio libero). Coi frutti restano tanti, su nemici diversi, e contano come un attacco solo; il raggio è uno, e li vale tutti.
- **Scoiattolo:** la scintilla salta di nemico in nemico solo col pelo pieno, come oggi.
- **Lucciola:** prende tutto il gruppo solo con la luce accesa, come oggi.
- **Elefante, upupa, gipeto, granchio:** tirano in alto; coi frutti in aria vanno tante palle quanti sono i colpi, e cadono insieme.
- **Casuario:** coi frutti il sasso che ha al piede non si consuma. È il colpo dei frutti che vola come un sasso; quello a terra resta per le mosse. Senza un sasso al piede calcia solo da vicino.
- **Cactus:** il colpo è quello dei frutti, e con lui parte lo stesso un figlio, che si attacca e non ferisce due volte. A coda vuota il colpo è più debole, come oggi.
- **Calamaro:** taglia quando passa a metà strada. Col raggio attraversa ancora, acceso. Con Camamelonte lancia la forma del compagno mentre passa in mezzo: dal bordo non arriverebbe.
- **Rana pescatrice:** i frutti cambiano la scossa che parte da lei; i fili danno la loro, come oggi.
- **Ragno:** il retino pesca lo stesso, e il colpo dei frutti è più forte a campana piena.
- **Ratto canguro:** la pedata dei frutti arriva a ogni testa su cui salta, più forte a ogni rimbalzo. Coi frutti che lo fanno attaccare più in fretta salta al più due volte più svelto: il resto diventa danno.
- **Serpente:** il giro è attorno al domatore, e da lì parte anche la perla quando vola.
- **Stella canestro:** le braccia prendono e tengono lo stesso.

**Visto costruendo:** coi frutti che colpiscono tanti nemici insieme le imprese contate a colpi (le bolle della canocchia, per esempio) si compiono in fretta, quindi il mostro può evolvere prima. È una cosa da guardare nel bilanciamento (F6).

## Quanto rendono i frutti che cambiano la strada del colpo (per F6)

Danno in 20 secondi in mezzo a 150 nemici, rispetto allo stesso mostro senza frutti: acerbo / maturo. 1 = uguale a prima.

| Mostro | Boomerancia | Orbitangerino | Pesca grossa | Trottoliva | Carambolata | Ananascosto | Avvocado | Melontano | Susinferno |
|---|---|---|---|---|---|---|---|---|---|
| megattera | 1,6 / 2,0 | 2,3 / 2,4 | 0,9 / 1,1 | 2,5 / 2,8 | 0,9 / 1,1 | 0,4 / 1,0 | 1,3 / 1,8 | 1,3 / 1,8 | 0,6 / 1,1 |
| elefante | 1,9 / 3,5 | 4,8 / 5,8 | 1,1 / 1,5 | 2,5 / 4,3 | 1,2 / 1,0 | 0,6 / 0,7 | 1,2 / 2,5 | 1,4 / 3,5 | 0,9 / 1,6 |
| fregata | 19 / 34 | 42 / 55 | 12 / 14 | 26 / 52 | 10 / 15 | 3,5 / 6,5 | 11 / 23 | 11 / 23 | 12 / 22 |
| cavalluccio | 25 / 41 | 57 / 65 | 19 / 25 | 33 / 55 | 17 / 19 | 6,3 / 9,4 | 16 / 29 | 20 / 40 | 14 / 26 |
| cervo | 5,2 / 6,8 | 1,0 / 1,0 | 1,1 / 1,0 | 1,1 / 1,0 | 5,5 / 9,4 | 1,8 / 3,0 | 1,1 / 2,0 | 31 / 74 | 25 / 42 |
| scoiattolo | 1,0 / 2,0 | 1,0 / 1,0 | 1,0 / 1,0 | 1,0 / 1,0 | 4,9 / 9,2 | 1,6 / 3,0 | 1,0 / 2,0 | 14 / 32 | 11 / 22 |
| clamidosauro | 2,4 / 4,2 | 5,9 / 8,2 | 1,3 / 1,5 | 4,5 / 6,8 | 1,1 / 1,3 | 1,0 / 1,4 | 1,4 / 2,8 | 1,3 / 3,0 | 1,2 / 2,3 |
| pescepalla | 1,5 / 2,2 | 2,7 / 3,0 | 0,8 / 1,0 | 2,5 / 3,0 | 0,8 / 0,8 | 0,5 / 0,8 | 0,9 / 1,7 | 0,7 / 2,1 | 0,8 / 1,6 |
| upupa | 2,8 / 4,9 | 6,8 / 8,9 | 1,5 / 1,9 | 4,8 / 7,5 | 1,4 / 1,4 | 0,7 / 1,1 | 1,6 / 3,4 | 1,7 / 4,2 | 1,8 / 3,2 |
| formica | 28 / 47 | 68 / 108 | 17 / 22 | 68 / 98 | 18 / 22 | 13 / 20 | 15 / 29 | 9,5 / 34 | 12 / 30 |
| cuculo | 3,1 / 5,6 | 7,6 / 14 | 1,7 / 1,9 | 7,2 / 12 | 1,3 / 2,0 | 1,0 / 1,6 | 1,7 / 3,6 | 1,8 / 4,8 | 1,6 / 3,7 |
| martin | 2,4 / 3,9 | 6,0 / 9,0 | 1,1 / 1,3 | 1,8 / 3,9 | 1,2 / 1,4 | 0,5 / 0,6 | 0,9 / 2,1 | 1,2 / 3,1 | 0,9 / 1,5 |
| istrice | 1,0 / 2,1 | 1,1 / 1,0 | 1,1 / 1,0 | 1,0 / 1,1 | 5,3 / 9,5 | 1,8 / 3,0 | 1,1 / 2,2 | 19 / 44 | 12 / 24 |
| lucciola | 2,1 / 3,8 | 5,9 / 7,3 | 1,4 / 1,9 | 3,1 / 5,3 | 1,1 / 1,4 | 0,4 / 0,8 | 1,2 / 2,4 | 1,3 / 3,3 | 1,0 / 1,6 |
| ghepardo | 22 / 36 | 46 / 55 | 14 / 15 | 45 / 57 | 14 / 18 | 8,7 / 14 | 12 / 24 | 10 / 28 | 8,6 / 22 |
| stella canestro | 24 / 33 | 32 / 34 | 18 / 20 | 37 / 46 | 17 / 20 | 5,9 / 8,6 | 17 / 27 | 13 / 30 | 16 / 27 |
| tartaruga cyborg | 3,3 / 5,7 | 7,6 / 8,9 | 1,7 / 2,1 | 6,4 / 8,7 | 1,6 / 1,8 | 1,1 / 2,0 | 1,9 / 3,8 | 2,1 / 4,8 | 1,6 / 3,2 |
| leone | 42 / 74 | 121 / 199 | 26 / 36 | 44 / 88 | 19 / 20 | 10 / 19 | 25 / 52 | 33 / 85 | 26 / 52 |
| ratto canguro | 2,9 / 3,4 | 2,5 / 3,5 | 2,5 / 2,9 | 4,2 / 4,8 | 2,4 / 2,6 | 1,4 / 1,9 | 2,9 / 3,5 | 2,1 / 3,0 | 2,2 / 3,5 |
| serpente | 1,6 / 2,8 | 3,6 / 4,2 | 0,9 / 1,1 | 2,8 / 4,1 | 0,8 / 0,9 | 0,5 / 0,9 | 0,9 / 2,0 | 0,9 / 2,2 | 0,9 / 1,8 |
| geco | 10 / 8,5 | 11 / 8,6 | 9,5 / 8,2 | 12 / 10 | 10 / 8,1 | 6,1 / 6,2 | 9,8 / 8,2 | 8,7 / 7,5 | 2,8 / 4,9 |
| rana | 1,5 / 2,5 | 3,7 / 3,9 | 0,8 / 0,9 | 2,9 / 4,0 | 0,8 / 1,2 | 0,6 / 0,9 | 1,0 / 2,0 | 0,9 / 2,7 | 0,6 / 1,3 |
| gipeto | 5,9 / 7,6 | 18 / 20 | 5,1 / 6,3 | 7,7 / 10 | 3,7 / 3,1 | 1,3 / 1,9 | 3,7 / 5,1 | 1,3 / 4,7 | 3,6 / 5,6 |
| bruco | 30 / 53 | 39 / 85 | 16 / 20 | 60 / 100 | 16 / 18 | 7,5 / 13 | 15 / 31 | 22 / 55 | 11 / 24 |
| planaria | 5,4 / 9,4 | 13 / 17 | 3,1 / 3,6 | 12 / 16 | 2,8 / 3,7 | 2,5 / 3,8 | 3,1 / 5,8 | 3,2 / 7,3 | 3,0 / 6,2 |
| ragno | 45 / 65 | 87 / 99 | 29 / 29 | 52 / 90 | 20 / 24 | 8,3 / 9,1 | 26 / 49 | 26 / 58 | 21 / 37 |
| granchio | 4,5 / 6,4 | 9,5 / 9,0 | 2,6 / 2,9 | 7,9 / 9,6 | 2,1 / 2,6 | 0,9 / 1,8 | 2,6 / 4,3 | 1,9 / 4,8 | 2,6 / 4,1 |
| rana pescatrice | 8,5 / 15 | 20 / 31 | 6,0 / 5,4 | 12 / 21 | 5,3 / 5,8 | 3,4 / 4,3 | 5,3 / 10 | 5,1 / 13 | 4,2 / 8,1 |
| chitone | 10 / 19 | 27 / 40 | 5,6 / 6,1 | 26 / 38 | 5,3 / 5,9 | 3,1 / 5,8 | 5,3 / 12 | 5,0 / 9,7 | 5,9 / 11 |
| vespa | 20 / 32 | 59 / 72 | 14 / 16 | 40 / 64 | 13 / 17 | 4,6 / 8,4 | 12 / 23 | 8,1 / 24 | 11 / 20 |
| diavolo | 0,9 / 1,6 | 0,9 / 0,9 | 0,9 / 0,9 | 0,9 / 0,9 | 3,8 / 6,9 | 1,4 / 2,3 | 0,9 / 1,6 | 17 / 37 | 11 / 22 |
| cactus | 1,2 / 1,0 | 0,9 / 0,9 | 0,8 / 0,8 | 0,9 / 0,9 | 1,1 / 1,4 | 0,9 / 1,0 | 0,9 / 0,8 | 2,5 / 5,1 | 1,9 / 3,6 |
| calamaro | 0,9 / 1,5 | 1,3 / 1,5 | 1,0 / 1,0 | 1,3 / 1,8 | 0,4 / 0,8 | 0,8 / 0,7 | 1,4 / 1,2 | 0,8 / 1,4 | 0,4 / 0,6 |
| grillo | 34 / 41 | 52 / 56 | 20 / 22 | 51 / 60 | 17 / 21 | 20 / 18 | 21 / 36 | 17 / 44 | 17 / 30 |
| canocchia | 6,2 / 5,9 | 6,4 / 6,0 | 5,9 / 5,5 | 7,1 / 6,7 | 5,8 / 5,6 | 4,4 / 5,1 | 5,6 / 5,6 | 5,4 / 5,7 | 5,1 / 5,1 |
| casuario | 4,9 / 6,8 | 10 / 11 | 2,8 / 3,5 | 6,1 / 11 | 3,0 / 3,0 | 1,1 / 1,4 | 2,8 / 5,3 | 3,6 / 5,4 | 2,9 / 5,4 |
| lumaca felce | 1,3 / 1,4 | 1,6 / 1,7 | 1,2 / 1,1 | 1,5 / 1,6 | 1,1 / 1,1 | 1,5 / 1,4 | 1,2 / 1,3 | 1,6 / 1,9 | 1,1 / 1,2 |

- **Chi di suo colpisce uno solo** (formica, bruco, leone, ragno, istrice, cervo, cavalluccio) diventa fortissimo: il colpo che vola attraversa tutta la folla. È così anche per il leone, che era già approvato.
- **Chi di suo colpisce tutti attorno** (rana, serpente, pesce palla, megattera) ci perdeva: il suo colpo lanciato adesso è più forte (`power` nella scheda).
- **Ananascosto** resta il più debole per chi è largo: compare addosso a uno solo.

## Prove

`test_fruit_rest` (`--only=ognuno --who=<mostro>` prova tutti i frutti, acerbi e maturi; un gruppo per quello che ha di suo ognuno), e quelle di prima: `test_fruit_eight -- --only=schede`, `test_fruit_attacks -- --only=tutte`, `test_duel_fruits`, `test_duel_fruit_look`.
