# L'aspetto della brughiera

*2026-12-22. Chiesto da Davide. Completa `docs/PIANO_ZONE.md`. **Tutto quello che c'è qui è una proposta di Claude e aspetta la sua scelta.** Niente è costruito nel gioco: tre versioni sono state provate in una copia a parte e mandate in video.*

Regole già decise da Davide che valgono qui: sfondi cupi e squadra sempre leggibile (2026-12-01); fulmine = brughiera sotto un temporale, pianura aperta di erica e rocce (2026-12-19).

## 1. L'idea: il colore dice di chi è la terra

L'erica in fiore è viola, e **viola è l'orda**: in un prato fiorito i nemici sparirebbero. Quindi:

- **terra nemica = erica secca.** Erba spenta, cespugli senza fiori, stendardi rossi piantati attorno alla roccaforte;
- **terra liberata = erica in fiore.** Quando cade il guardiano, un'onda parte dal centro: torna il verde, sbocciano i fiori (rosa chiaro, mai viola), gli stendardi spariscono, le pietre si accendono.

Così la mappa si legge guardandola, e un posto liberato resta un posto diverso. Serve anche alla strada in sella: fra due posti liberati si corre nel verde (`PIANO_STRADA.md`).

## 2. Le tre versioni

| | Fondo | Orda | Elemento che si stacca meno |
| --- | --- | --- | --- |
| **1. Ruggine** | Erba color rame, luce di fine giornata | **52** | Terra 32 (poi Fuoco 51) |
| **2. Ferro** | Verde spento e paglia, pioggia | 48 | **Metallo 40** |
| **3. Notte** | Blu, erba argentata | 37 | Metallo 38 |

I numeri dicono quanto un colore è lontano da quello del fondo: più alto = si vede meglio. Sono misurati su un fotogramma per versione; gli elementi col loro colore di `data/types/`. In tutte e tre l'orda è chiara quanto il terreno: la stacca il colore, col bordo lilla e gli occhi rossi.

**Consiglio: tutte e tre, una dopo l'altra.** Ferro all'inizio, Ruggine da metà partita, Notte negli ultimi minuti. Si capisce che ore sono senza guardare l'orologio, e la notte in cui l'orda si vede peggio è anche la più pericolosa. Costa poco: fra una versione e l'altra cambiano solo i colori. Se ne serve una sola, **Ferro**: è la più equilibrata, e la più vicina al temporale già scelto.

## 3. Regole del disegno

1. **Il cielo non si vede mai**: la camera guarda in basso. Il temporale si racconta da terra: ombre di nuvole che corrono, lampi che accendono tutto per un attimo, pioggia.
2. **Le piante stanno basse** (sotto la vita di un nemico) e si piegano al vento e quando ci si passa. Mai sul sentiero o dentro una roccaforte.
3. **Una pietra davanti alla squadra si dirada a scacchi.** Senza, le pietre del Cerchio coprivano la squadra.
4. **Sentieri di terra battuta** portano da un posto all'altro.
5. **Contorno scuro e tre toni**, come le piante del canyon. Le rocce sono quelle del canyon, coi colori di qui.
6. **I fiori non sono mai viola**, e gli stendardi rossi stanno solo in terra nemica.

**Un conto da far tornare.** Il quarto "Erica in fiore" (`PIANO_EVENTI.md`, sezione 5) è terra nemica ma fiorita. Per non confonderlo con la terra liberata lì i fiori sarebbero **gialli** (ginestra), la regola resta la stessa.

## 4. In che ordine

- **Prova 1:** terreno, erba, rocce e l'onda del verde. La domanda di quella prova è un'altra, ma l'onda è il premio che si vede.
- **Prova 3:** il temporale che attraversa la mappa, il giorno che passa.

## 5. Note per chi costruisce

- Si parte dagli strumenti del canyon (forno, atmosfere, oggetti disegnati con una sola passata), quando quel lavoro è finito.
- Il territorio liberato nella prova è un cerchio solo; nel gioco serve una mappa dei posti liberati letta dagli shader di terreno, piante e rocce.
- Nella prova c'erano circa 82×66 unità di prato attorno a un posto solo, e girava senza scheda video: **la velocità sul PC di Davide non è misurata**. La mappa vera è lunga 480.
- L'orda e la squadra non sono state toccate.
- Colori (fondo scuro / erba scura / erba chiara / sentiero / foglie in luce / foschia): Ruggine `2b211d 4a3221 7d5228 5b4a3a a86c2e 2c1f1e`; Ferro `191f20 27332f 475348 4b4d49 8b9474 1a2226`; Notte `10151f 1d2b3f 35506b 3a4252 7d9ab0 1c2a3c`. Liberata (verde scuro / chiaro / fiori): Ruggine `33402a 6f7a38 d98bb0`; Ferro `24443a 4f8056 e3a0c4`; Notte `17383f 2f7270 f0b4d8`.
