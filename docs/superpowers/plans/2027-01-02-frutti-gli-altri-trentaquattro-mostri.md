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
- **Calamaro:** taglia quando passa a metà strada. Col raggio non attraversa più e torna accanto al domatore: dal suo trespolo non avrebbe preso nessuno.
- **Rana pescatrice:** i frutti cambiano la scossa che parte da lei; i fili danno la loro, come oggi.
- **Ragno:** il retino pesca lo stesso, e il colpo dei frutti è più forte a campana piena.
- **Ratto canguro:** la pedata dei frutti arriva a ogni testa su cui salta, più forte a ogni rimbalzo. Coi frutti che lo fanno attaccare più in fretta salta al più due volte più svelto: il resto diventa danno.
- **Serpente:** il giro è attorno al domatore, e da lì parte anche la perla quando vola.
- **Stella canestro:** le braccia prendono e tengono lo stesso.

**Visto costruendo:** coi frutti che colpiscono tanti nemici insieme le imprese contate a colpi (le bolle della canocchia, per esempio) si compiono in fretta, quindi il mostro può evolvere prima. È una cosa da guardare nel bilanciamento (F6).

## Prove

`test_fruit_rest` (`--only=ognuno --who=<mostro>` prova tutti i frutti, acerbi e maturi; un gruppo per quello che ha di suo ognuno), e quelle di prima: `test_fruit_eight -- --only=schede`, `test_fruit_attacks -- --only=tutte`, `test_duel_fruits`, `test_duel_fruit_look`.
