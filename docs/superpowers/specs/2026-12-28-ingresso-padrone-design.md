# L'ingresso del Padrone nella tana

*2026-12-28. Chiesto da Davide: "C'è un altro boss, il padrone, vorrei per lui una super cut scene". Fra "anche un po' pena" e "solo paura" ha scelto **"Solo paura"**. **Tavola approvata ("Il colpo non mi è chiaro, comunque direi che va bene", con la richiesta di giocare di più con la telecamera: "close up, grandi campi"). Scena costruita lo stesso giorno: aspetta il suo giudizio sul video.***

*Terza versione, stesso giorno.* Davide, sulla seconda: "togliamo sto concept dell'imitazione di te, deve solo far paura, deve essere inquietante". Via anche gli ordini da cane («Vieni qui», «Giù!»): scelta sua.

Tavola: `docs/bozze/ingresso_padrone/tavola.jpg`, girata nella tana vera col modello del Padrone. In `attrezzi/` ci sono i file usa e getta con cui è fatta.

## L'idea (proposta di Claude)
**Non lo vedi mai muoversi.** Ogni volta che la luna si spegne è da un'altra parte: più vicino, poi addosso, poi alle spalle. Nessun gesto da capire, nessun passo, quasi nessun suono. Alla fine è di nuovo dov'era all'inizio.

## Le inquadrature (circa 45 secondi, INVIO salta)
1. **Qualcuno.** In fondo, fra i corrotti, c'è qualcuno. Non si muove.
2. **Più vicino.** La luna si spegne un attimo. Stessa inquadratura, stessa posa, ma è più vicino.
3. **Il buio.** Si spegne ancora: si accendono due occhi, qui davanti.
4. **Non sono piedi.** Torna la luce. I corrotti sono spariti. Quelle non sono gambe da persona.
5. **Non finisce mai.** La camera sale lungo il corpo, fino agli occhi.
6. **Si china.** Senza un rumore, le mani dietro la schiena. Il domatore non arretra.
7. **Il muso.** La testa scende fino a lui. Lo annusa, a lungo.
8. **La faccia.** Quella dell'uomo è ferma, gli occhi dentro si muovono. Se la liscia.
9. **Non c'è più.** Buio, poi la luna torna e davanti non c'è niente. Silenzio.
10. **Dietro.** È alle spalle del domatore, che se ne accorge dal respiro e non si volta subito.
11. **Il colpo.** All'improvviso. Il suo mostro gli prende la mano in volo.
12. **Il nome.** Buio. È di nuovo laggiù, fermo, com'era all'inizio. I corrotti sono tornati.

## Com'è stata costruita
26 inquadrature, 59 secondi, in `tools/padrone_scene.py` (si cambiano lì, una riga ciascuna). Rispetto alla tavola:
- **Più regia:** gran campo d'apertura con loro piccoli in fondo alla conca; primo piano del domatore; lo stesso posto alle sue spalle per tutto l'inizio, che stringe a ogni buio; rasoterra sulle zampe; un solo movimento dai piedi agli occhi; campo largo di fianco contro la luna; la scena vista coi suoi occhi mentre annusa; primissimo piano della faccia; la conca vuota che gli viene addosso (la camera si allontana e la lente stringe).
- **Il colpo in sei stacchi, perché si capisca:** la mano che si alza; campo largo, per vedere dove sono tutti; dalle spalle del domatore, la mano che comincia a cadere; al rallentatore il mostro gli prende la mano; campo largo sullo schianto; da vicino, la mano piantata **di fianco** al domatore, che non si è spostato. Prima del colpo il domatore si gira verso di lui.

- Le regole di regia dell'ingresso de L'ultimo domatore (`2026-12-27-ingresso-boss-design.md`): ogni sguardo ha un bersaglio, tutti restano al loro posto, un movimento di camera per inquadratura, la linea fra i due non si scavalca senza motivo, il rosso viene dai suoi occhi.
- **La faccia non si strappa qui:** è la sorpresa di metà vita, come la maschera de L'ultimo domatore.
- Il domatore non è mai intimorito. Niente sangue. Prima che si entri la tana è vuota.
- Il domatore non schiva: la schivata è dell'altro ingresso.

## Strade scartate
- **L'attesa della carezza** (abbassa la testa e aspetta un "bravo"): fa pena, e Davide vuole solo paura.
- **Uscire dalla terra:** è l'ingresso de L'ultimo domatore.

## Per chi costruisce
- Il regista c'è già: `ZonesEntrance` con inquadrature `ZonesShot`. Servono, spenti di norma: quale file di inquadrature usa ogni boss (oggi è uno solo, `zones_entrance.tres`), dove sta e dove guarda il boss in ogni inquadratura, e un mostro della squadra che parte e salta. **Il mostro è quello che si ha, qualunque sia**, coi suoi movimenti.
- I movimenti ci sono quasi tutti (`idle`, `loom`, `smooth`, `hit`). Nuovi: la testa che scende e annusa (nella tavola è `loom` con le ossa piegate a mano, e **gli occhi devono restare visibili**), il colpo improvviso da dietro, il colpo deviato. Nel buio lui cambia posto a schermo nero: nessuna camminata.
- Dipende dal corpo del Padrone nella tana (il passo P5 della richiesta 162). P4, gli attacchi, non serve.
- Da guardare: `PadroneFighter.joint` e `palm` si chiamano all'infinito se si gioca un movimento di colpo senza passare da `strike` (visto facendo la tavola).
- Le altre due scene del boss (caduta e 20:00) per lui sono da progettare a parte.
