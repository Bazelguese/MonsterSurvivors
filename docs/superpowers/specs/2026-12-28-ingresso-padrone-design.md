# L'ingresso del Padrone nella tana

*2026-12-28. Chiesto da Davide: "C'è un altro boss, il padrone, vorrei per lui una super cut scene". Fra "anche un po' pena" e "solo paura" ha scelto **"Solo paura"**. **Aspetta il suo giudizio sulla tavola: non è stato costruito niente.***

Tavola: `docs/bozze/ingresso_padrone/tavola.jpg`, girata nella tana vera col modello del Padrone (richiesta 162) messo in posa a mano. In `attrezzi/` ci sono i file usa e getta con cui è fatta.

## L'idea (proposta di Claude)
**Da lontano è una persona che ti imita.** Fa paura perché sembra uno come te, poi perché è vicino, poi perché non finisce mai. È anche la sua regola nel duello ("ti imita"), fatta vedere senza spiegarla.

Alla fine lo stesso gesto si vede due volte: il suo ordine fa cadere la mano, quello del domatore fa muovere un mostro.

## Le inquadrature (circa 45 secondi, INVIO salta)
1. **Qualcuno.** In fondo, fra i corrotti, una persona con cappuccio e sciarpa ocra. Ferma.
2. **Ti imita.** Il domatore dà l'ordine ai suoi; laggiù, un attimo dopo, un braccio si alza uguale.
3. **Il buio.** Una nuvola copre la luna. Quando gli occhi si accendono è molto più vicino. Nessun passo.
4. **Non sono piedi.** Torna la luce: è lì davanti, sulle zampe.
5. **Non finisce mai.** La camera sale lungo il corpo, fino agli occhi.
6. **Si piega.** In due, piano, sopra il domatore.
7. **Il muso.** Esce dal cappuccio e annusa. Il domatore non arretra.
8. **La faccia.** Quella dell'uomo è ferma, gli occhi dentro si muovono. Se la liscia col palmo.
9. **L'ordine, il suo.** Si rialza di colpo e copia di nuovo il gesto: la mano sta per cadere.
10. **L'ordine, il tuo.** Il domatore non schiva: stende il braccio, e il suo mostro parte.
11. **Deviato.** Il mostro gli prende la mano in volo; il colpo finisce di lato.
12. **Il nome.** Torna dritto davanti alla luna, com'era all'inizio.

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
- Movimenti nuovi nel forno del Padrone: dritto come un uomo, l'ordine da dritto, si piega in due, annusa, si rialza col braccio alto, colpo deviato. Oggi sono finti: ossa piegate a mano sopra ai movimenti del duello.
- Dipende dal corpo del Padrone nella tana (il passo P5 della richiesta 162). P4, gli attacchi, non serve.
- Da guardare: `PadroneFighter.joint` e `palm` si chiamano all'infinito se si gioca un movimento di colpo senza passare da `strike` (visto facendo la tavola).
- Le altre due scene del boss (caduta e 20:00) per lui sono da progettare a parte.
