# L'ingresso del Padrone nella tana

*2026-12-28. Chiesto da Davide: "C'è un altro boss, il padrone, vorrei per lui una super cut scene". Fra "anche un po' pena" e "solo paura" ha scelto **"Solo paura"**. **Aspetta il suo giudizio sulla tavola: non è stato costruito niente.***

*Seconda versione, stesso giorno.* Davide, sulla prima: "non mi piace questa cosa di copiare, deve imitare l'umano che lo teneva ma deve restare mostruoso". Le due inquadrature dove copiava il domatore (2 e 9) sono cambiate, e tutte e dodici sono rigirate coi movimenti e le braccia nuovi ("Braccia ok, fai tavola").

Tavola: `docs/bozze/ingresso_padrone/tavola.jpg`, girata nella tana vera col modello del Padrone. In `attrezzi/` ci sono i file usa e getta con cui è fatta.

## L'idea (proposta di Claude)
**Ti tratta come il suo cane.** Da lontano è una persona composta che ti chiama. Non vai, e allora viene lui. Fa paura perché è vicino, poi perché non finisce mai, poi perché si capisce di chi sono quei gesti: del padrone che trattava così lui. Nessuno lo spiega.

Alla fine ci sono due ordini, uno dopo l'altro: il suo «Giù!», a cui il domatore non obbedisce, e quello del domatore, a cui il suo mostro obbedisce.

## Le inquadrature (circa 45 secondi, INVIO salta)
1. **Qualcuno.** In fondo, fra i corrotti, una persona con le mani dietro la schiena. Aspetta.
2. **«Vieni qui».** Si china e tende la mano, come si chiama un cane. Il domatore non si muove.
3. **Il buio.** Una nuvola copre la luna. Quando gli occhi si accendono è molto più vicino. Nessun passo.
4. **Non sono piedi.** Torna la luce: è lì davanti, sulle zampe.
5. **Non finisce mai.** La camera sale lungo il corpo, fino agli occhi.
6. **Si china.** Come si guarda un cane che non ha obbedito, le mani sempre dietro la schiena.
7. **Il muso.** La testa scende ancora, fino al domatore. Annusa. Lui non arretra.
8. **La faccia.** Quella dell'uomo è ferma, gli occhi dentro si muovono. Se la liscia col palmo.
9. **«Giù!»** Di colpo è dritto, la mano alzata: sta per cadere.
10. **L'ordine, il tuo.** Il domatore non sta giù: stende il braccio, e il suo mostro parte.
11. **Deviato.** Il mostro gli prende la mano in volo. Per un attimo è una bestia bastonata.
12. **Il nome.** Si ricompone, le mani dietro la schiena, come se niente fosse.

## Cosa non cambia
- Le regole di regia dell'ingresso de L'ultimo domatore (`2026-12-27-ingresso-boss-design.md`): ogni sguardo ha un bersaglio, tutti restano al loro posto, un movimento di camera per inquadratura, la linea fra i due non si scavalca senza motivo, il rosso viene dai suoi occhi.
- **La faccia non si strappa qui:** è la sorpresa di metà vita, come la maschera de L'ultimo domatore.
- Il domatore non è mai intimorito. Niente sangue. Prima che si entri la tana è vuota.
- Il domatore non schiva: la schivata è dell'altro ingresso.

## Strade scartate
- **L'attesa della carezza** (abbassa la testa e aspetta un "bravo"): fa pena, e Davide vuole solo paura.
- **Uscire dalla terra:** è l'ingresso de L'ultimo domatore.

## Per chi costruisce
- Il regista c'è già: `ZonesEntrance` con inquadrature `ZonesShot`. Servono, spenti di norma: quale file di inquadrature usa ogni boss (oggi è uno solo, `zones_entrance.tres`), dove sta e dove guarda il boss in ogni inquadratura, e un mostro della squadra che parte e salta. **Il mostro è quello che si ha, qualunque sia**, coi suoi movimenti.
- I movimenti ci sono quasi tutti (`idle`, `order`, `loom`, `smooth`, `slam`, `hit`). Nuovi: la testa che scende fino a terra e annusa (nella tavola è `loom` con le ossa piegate a mano, e **gli occhi devono restare visibili**), il ritorno di scatto col braccio alto, il colpo deviato.
- Dipende dal corpo del Padrone nella tana (il passo P5 della richiesta 162). P4, gli attacchi, non serve.
- Da guardare: `PadroneFighter.joint` e `palm` si chiamano all'infinito se si gioca un movimento di colpo senza passare da `strike` (visto facendo la tavola).
- Le altre due scene del boss (caduta e 20:00) per lui sono da progettare a parte.
