# Monster Survivors — Elementi, debolezze e reazioni

Dec 1, 2026 · @Davide

**Stato: proposta approvata da Davide nelle linee generali il 2026-12-01, non ancora integrata in `DESIGN.md`.** Finché non viene integrata, `DESIGN.md` resta la fonte di verità per il gioco: i 4 tipi attuali (Fuoco, Natura, Terra, Acqua in ciclo) restano nel codice finché Davide non approva il passaggio. Tutti i numeri sono valori di partenza da tarare giocando.

## Cosa cambia in breve

- Gli elementi passano da 4 a **8**: Fuoco, Acqua, Terra, Natura, Aria, Fulmine, Metallo, Corruzione.
- Al posto del ciclo, una **tabella di debolezze fatta a mano**: ogni elemento ha 2 debolezze scelte perché sembrino ovvie.
- **Resistenze a specchio**: se A è debole a B, B resiste ad A.
- Nuovo livello, le **reazioni**: due elementi diversi combinati sullo stesso nemico producono un effetto.
- Ogni mostro ha **uno o due** elementi (non più sempre due).

## Gli elementi e i colori

| Elemento | Colore |
| --- | --- |
| Fuoco | Rosso |
| Acqua | Blu |
| Terra | Ocra/marrone |
| Natura | Verde |
| Aria | Azzurrino (più chiaro del blu dell'Acqua) |
| Fulmine | Giallo |
| Metallo | Grigio |
| Corruzione | Rosa |

L'orda è viola (vedi `AMBIENTAZIONE.md`). Con 8 elementi il colore da solo non basta: sopra i nemici serve un'icona dell'elemento.

**Corruzione:** è un elemento come gli altri e possono averla anche i mostri alleati. Non è forte contro nessun elemento; la sua particolarità è ancora da decidere (vedi domande aperte).

## Primo livello: debolezze e resistenze (il nemico)

La domanda per il giocatore: *che elemento uso contro questo nemico?*

| Elemento | Debole a | Perché | Resiste a |
| --- | --- | --- | --- |
| Fuoco | Acqua, Terra | spegne, soffoca | Natura, Aria, Metallo |
| Acqua | Fulmine, Natura | folgora, assorbe | Fuoco, Metallo |
| Terra | Natura, Aria | le radici spaccano, il vento erode | Fuoco, Fulmine |
| Natura | Fuoco, Metallo | brucia, taglia | Acqua, Terra, Corruzione |
| Aria | Fulmine, Fuoco | squarcia, consuma | Terra, Corruzione |
| Fulmine | Terra, Metallo | scarica a terra, parafulmine | Acqua, Aria |
| Metallo | Fuoco, Acqua | fonde, arrugginisce | Natura, Fulmine |
| Corruzione | Natura, Aria | la vita e l'aria pulita la scacciano | — |

Lettura della tabella: "il Fuoco è debole all'Acqua" vuol dire che una tecnica d'Acqua contro un nemico di Fuoco è un colpo sulla debolezza. "Il Fuoco resiste alla Natura" vuol dire che una tecnica di Natura contro un nemico di Fuoco fa metà danno.

Effetto sulla squadra: le resistenze contano solo sui nemici, perché i mostri non hanno HP. Più resistenze ha un elemento, più è dura l'ondata di quell'elemento: Fuoco e Natura sono le ondate più resistenti (3), la Corruzione la più fragile (nessuna resistenza).

**Regole:**

1. **Colpo sulla debolezza:** danno ×1,5 e, se è una tecnica, **knockdown** (come oggi in `DESIGN.md`). Gli attacchi base non fanno mai knockdown.
2. **Colpo su una resistenza:** danno ×0,5. Niente knockdown.
3. **Nemico con due elementi (proposta):** per l'elemento del colpo si guarda ciascuno dei due elementi del nemico: +1 se ne è la debolezza, −1 se ne è una resistenza. Somma positiva = debolezza, negativa = resistenza, zero = neutro. Come oggi, un nemico non è mai debole a un suo elemento.

## Secondo livello: reazioni (i tuoi mostri tra loro)

La domanda per il giocatore: *in che ordine combino i miei elementi?* È il gioco delle combo nella coda del Focus.

**Regole (proposta):**

1. **Il segno.** Ogni colpo lascia sul nemico il segno del suo elemento, per 4 secondi. Un nemico porta un solo segno: un segno nuovo sostituisce il vecchio.
2. **La reazione.** Quando una **tecnica** colpisce un nemico segnato da un elemento diverso, e quella coppia ha una reazione, scatta la reazione e il segno si consuma.
3. **Gli attacchi base** lasciano il segno ma non fanno mai reazioni.
4. **L'ordine non conta:** Acqua poi Fulmine fa la stessa reazione di Fulmine poi Acqua.
5. **Debolezza e reazione sono indipendenti:** lo stesso colpo può fare entrambe (knockdown dalla debolezza, effetto dalla reazione).
6. **I nemici non nascono con un segno:** i segni li lasciano solo i colpi della squadra.

**Le reazioni (prima versione, nomi ed effetti da rivedere):**

| Coppia | Reazione | Effetto |
| --- | --- | --- |
| Fuoco + Acqua | Vapore | Nube che acceca: i nemici dentro si fermano |
| Fuoco + Natura | Incendio | Le fiamme saltano ai nemici vicini |
| Fuoco + Aria | Vampata | L'area della tecnica si allarga |
| Fuoco + Metallo | Arroventato | Danno nel tempo |
| Acqua + Fulmine | Folgorazione | Scossa a catena tra i nemici vicini |
| Acqua + Terra | Fango | Rallentati del 40% |
| Acqua + Natura | Fioritura | Cura un po' il domatore |
| Acqua + Metallo | Ruggine | Prendono +25% di danno |
| Terra + Natura | Radici | Bloccati sul posto |
| Terra + Aria | Tempesta di sabbia | Area che acceca e rallenta |
| Fulmine + Metallo | Conduttore | Il fulmine rimbalza da un nemico all'altro |
| Fulmine + Aria | Temporale | Fulmini che cadono nell'area per qualche secondo |

Le coppie non elencate non reagiscono (per esempio Terra + Fulmine: "la terra scarica il fulmine"). Le reazioni della Corruzione dipendono dalla sua particolarità, ancora da decidere.

## Cosa tocca nel resto del design

| Parte di `DESIGN.md` | Cosa succede |
| --- | --- |
| Tipi e debolezze (ciclo di 4) | Sostituiti da questo documento |
| Doppio tipo, 6 coppie = 6 mostri | I mostri hanno 1 o 2 elementi; il roster non è più legato a 6 coppie |
| Roster dei 6 mostri | Da ripensare (nomi dal folklore, coppie dei vecchi tipi) |
| Stato "bagnato" | Diventa il segno d'Acqua |
| Tratti di coppia (Vapore, Magma, Fango...) | Assorbiti dalle reazioni; le carte di level-up potranno potenziare le reazioni |
| Classe Specialista (serie dello stesso tipo) | Da ripensare: un elemento solo non reagisce con sé stesso |
| Classi Stratega e Cacciatore | Restano |
| Ondate tipizzate | Restano, con 8 elementi possibili |
| Colori per tipo in `CLAUDE.md` | Da aggiornare con la tabella sopra |

## Domande aperte

- [ ] La particolarità della Corruzione (e le sue reazioni).
- [ ] Come ripensare lo Specialista.
- [ ] Nomi ed effetti delle reazioni: questa è una prima versione.
- [ ] Il nuovo roster: quali mostri, con quali elementi.
- [ ] Quando passare al nuovo sistema nel codice: la fase 2 è a metà e i passi che mancano (classi, ondate tipizzate, level-up) dipendono dagli elementi.
