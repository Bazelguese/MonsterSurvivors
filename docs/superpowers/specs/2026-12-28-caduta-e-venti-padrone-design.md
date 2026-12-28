# Il Padrone: la caduta e le 20:00

*2026-12-28. Terzo e quarto pezzo della sua tana, dopo l'ingresso (`2026-12-28-ingresso-padrone-design.md`). Davide: "Camera ok, vai avanti". **Tavole approvate ("Tavole ok, costruisci") e scene costruite lo stesso giorno. Giudizio sul video: "Scene ok, mettilo".***

Tavole: `docs/bozze/caduta_e_venti_padrone/caduta.jpg` e `venti.jpg` (in `attrezzi/` i file usa e getta con cui sono fatte).

## Perché
Oggi usa le due scene de L'ultimo domatore. Nella caduta va quasi bene; alle 20:00 no: la terra trema e si spacca come se uscisse da sotto, lui è già in piedi con la testa tagliata fuori, e non c'è un momento in cui compare. L'idea dell'ingresso resta la regola: **non lo vedi mai muoversi**, cambia solo mentre è buio. Deve solo fare paura; niente imitazione del domatore, niente ordini, la faccia non si strappa.

## La caduta (circa 13 secondi; INVIO la salta)
1. **Cede.** Campo largo di fianco, contro la luna: crolla, l'urto fa volare via l'orda. È l'unico movimento che si vede.
2. **Gli occhi restano aperti.** Primissimo piano. Al contrario dell'altro boss, a lui non si spengono.
3. **Silenzio.** Gran campo dall'alto: restano solo loro.
4. **È finita.** Alle spalle del domatore, che fa due passi avanti. La testa penzola.
5. **Buio.** Mezzo secondo.
6. **Ti guarda.** Stessa inquadratura, stesso corpo: la testa è dritta verso di te.
7. **Il rosso.** Il volto del domatore, fermo; il rosso gli sale in faccia.
8. **Dentro gli occhi.** La camera ci si butta, e il duello si apre da lì senza stacchi, come adesso.

## Le 20:00 (circa 14 secondi; INVIO la salta)
**Prima, mentre si gioca ancora:** al posto della terra che si spacca, un'ombra si allarga sotto i piedi e la luce cala ("Un'ombra sotto di te! Esci dal cerchio!"). **La regola resta quella di oggi:** stesso cerchio, stesso tempo per uscirne, stesso danno a chi resta. Le costruzioni lì attorno spariscono mentre è buio.
1. **Tutti fermi.** I corrotti smettono di attaccare e guardano verso di te.
2. **Dietro non c'è nessuno.** Il domatore di fronte, la luna alle spalle.
3. **Buio.** Restano solo gli occhi dei corrotti.
4. **Non eri solo.** Stessa inquadratura: il domatore è in mezzo alle sue gambe.
5. **Era sopra di te.** La camera sale lungo il corpo; in cima la faccia sta già guardando giù.
6. **Dall'alto.** Coi suoi occhi: il domatore alza la testa e lo guarda. Non scappa.
7. **Buio ancora.**
8. **Il nome.** È laggiù davanti, le mani dietro la schiena. Si combatte.

## Per chi costruisce
- Due campi nuovi di `BossBodyData` accanto a `entrance_scene`, per la caduta e per le 20:00 (vuoti = le scene di tutti). Le inquadrature si scrivono in `tools/padrone_scene.py`.
- I movimenti ci sono già: `fall`, `downed`, `stir` (preso da quando la testa è già su), `asleep` (la testa che pende: da sotto è lui che ti guarda), `idle`.
- L'ultima inquadratura della caduta deve combaciare con `downed_eyes_shot` del duello.
- Alle 20:00 si può essere dovunque sulla mappa: `_clearest` gira la scena dove non ci sono colline davanti; da guardare in tutti i punti della griglia.
- Nelle inquadrature 4 e 5 il domatore sta fra le gambe ma un passo più avanti: niente incastri, da contare con ogni set del guardaroba.

## Strade scartate
- **Uscire dalla terra:** è l'altro boss.
- **La figura lontana che si avvicina a ogni buio:** è già il suo ingresso nella tana.
- **Una mano enorme sulla spalla del domatore:** si capisce subito, ma le dita entrerebbero nei vestiti.

## Com'è stata costruita
- Inquadrature in `tools/padrone_scene.py`, elenchi `FALL` e `RISE` (13,8 e 15,8 secondi); nel gioco `fall_scene` e `rise_scene` di `BossBodyData`.
- L'attimo prima delle 20:00: la luna si spegne per un terzo di secondo, e quando torna l'ombra è già sotto i piedi, i massi attorno e le costruzioni sparite. Poi il buio cresce fino a spegnere tutto quando la scena comincia. Restano sempre accesi i rossi: il bordo del cerchio e gli occhi dei corrotti.
- Nella prova: finché lo si vede non cambia mai posto, e il domatore gli sta sempre a 2 unità.
