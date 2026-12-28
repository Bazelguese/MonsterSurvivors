# La lanterna del domatore

Chiesta da Davide il 2026-12-28, dopo BD4 ("Bellissima"): i pezzi che compongono la bestia devono "tornare assieme in qualcosa di utile", un dettaglio sempre presente come la sciarpa. Fra lanterna, stendardo e corazza ha scelto **la lanterna**.

## Perché
La luce ai piedi del domatore c'era già e l'aveva scelta lui ("Tieni la lanterna"), ma non veniva da niente. La sciarpa è la cosa sua; la lanterna è la cosa dei mostri: il ferro della Bardatura ripiegato, con dentro la fiamma dell'ultimo che l'ha portato.

## I passi (dopo ognuno il suo giudizio)
- **LA1, l'oggetto e la trasformazione** (fatto il 2026-12-28, nella brughiera e in quello che ne eredita).
- **LA2, la regola** (proposta di Claude, **da approvare**): per qualche secondo dopo la discesa i nemici che entrano nella luce prendono il segno di quell'elemento, quello che fa partire le reazioni; più slancio si aveva, più dura. Il domatore continua a non attaccare. Va misurata, perché può dare troppe reazioni gratis.
- **LA3, dappertutto** (da approvare): arena, canyon, duello, bivacco, mappa, menu.

## LA1, come è fatto
- **Il modello** (`tools/bard_lantern.py`, 712 triangoli): lo stesso ferro della bestia. Tre scudi a punta con la fessura accesa, come la testiera; tetto a sei lame, piattello, anello. Quattordici piastre, ognuna sul suo osso. La fiamma è luce: il colore viene dal segno del tipo, quindi un mostro o un elemento nuovo non chiede niente.
- **In mano:** pende dalla destra (la sinistra dà gli ordini) e dondola. Non entra nel cappotto e non si ribalta.
- **Si scende:** mentre il ferro si smonta quattordici piastre volano in mano girandogli attorno, si fanno piccole e scattano una sull'altra; con l'ultima la fiamma si accende. Per 5 secondi la luce ai piedi ha il suo colore, poi torna ambra; la fiamma resta.
- **Si sale:** la lanterna si apre, la fiamma corre dal domatore e quelle piastre tornano bestia. In sella non c'è mai.
- **All'inizio, e se chi l'ha accesa va a terra:** la fiamma è chiara, senza tipo.
- **Scene e fine partita:** è subito intera, in mano.
- **Limite che si sa:** se il domatore guarda a sinistra la mano destra è dietro di lui, e la lanterna si vede poco; la luce a terra sì.
