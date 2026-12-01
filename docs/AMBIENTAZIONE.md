# Monster Survivors — Ambientazione e stile

Dec 1, 2026 · @Davide

Direzione scelta da Davide il 2026-12-01. Serve come guida per lo style bible e per i prompt delle immagini, non è una storia: storia e dialoghi restano fuori dal prototipo (vedi `DESIGN.md`). Regole e numeri del gioco restano in `DESIGN.md`; qui non cambia nessuna meccanica.

## Tono

Folk horror cupo e fisico: corpi, carne e sangue. Le creature vengono dal folklore di tutto il mondo, ma qui sono pericolose e sbagliate, non carine.

## Il mondo in breve

- **Il patto.** Le creature del folklore esistono davvero. Un domatore può legarne una a sé con un patto, pagando con il proprio corpo: ogni patto gli lascia un segno.
- **Il domatore.** Un essere umano che sopravvive solo grazie ai suoi patti. Chi sia (volto e nome, o figura anonima) è ancora aperto.
- **Gli slegati (l'orda).** Quando un domatore muore, le sue creature perdono la forma: masse di carne e della materia del loro tipo, in cui si riconosce solo un frammento (una coda di volpe, un guscio, un volto di pietra). Il nome "slegati" è provvisorio.
- **Gli élite.** Slegati che hanno conservato più forma, come se ricordassero ancora un padrone. Per questo si possono legare di nuovo.

**Come le regole del gioco si leggono nel mondo:**

| Regola (da `DESIGN.md`) | Nel mondo |
| --- | --- |
| Il patto di reclutamento costa HP, una scelta di livello o forza | Il domatore paga con il proprio corpo |
| L'orda è fatta dei mostri del roster, desaturati via shader | Gli slegati: creature che hanno perso il loro domatore e la loro forma |
| Gli élite sconfitti si possono reclutare | Hanno conservato abbastanza forma da accettare un nuovo patto |

## I tipi in chiave horror

Le regole del ciclo non cambiano; cambia solo la materia di cui sono fatti i mostri e i loro effetti.

| Tipo | Colore (prototipo) | Materia e immaginario |
| --- | --- | --- |
| Fuoco | Rosso | Brace, cenere, carne bruciata |
| Acqua | Blu | Palude, annegati, pelle gonfia |
| Natura | Verde | Radici, marcio, cose che crescono dentro i corpi |
| Terra | Marrone/ocra | Pietra, tombe, ossa |

## Stile visivo

### In campo: riferimento Legionbound

Riferimento indicato da Davide: *Legionbound* (Spicy Garlic Games, 2026), autobattler in pixel art. Cosa si vede dagli screenshot e cosa ne prendiamo:

- **Pixel grossi e pochi dettagli:** sagome semplici e riconoscibili, due o tre toni per colore, niente sfumature morbide. Ogni personaggio si riconosce dalla sagoma anche in mezzo alla folla.
- **Personaggi saturi su sfondi spenti:** gli sfondi sono scuri e poco contrastati, i personaggi accesi. Per noi: sfondo scuro, alleati nei colori saturi del tipo, orda grigia e carnosa.
- **Atmosfera fatta di particelle:** pioggia, neve, lucciole, scintille. Da noi sono effetti in codice, come già previsto dal design.
- **Scritte in campo in un carattere gotico in pixel** (nomi delle tecniche, numeri del danno): adatto all'horror.

Differenze da tenere presenti:

- Legionbound è in vista laterale; il nostro design prevede vista 3/4 con camera fissa in diagonale. Si prende lo stile del disegno, non l'inquadratura.
- I personaggi di Legionbound sembrano piccoli, a occhio 25-35 pixel di altezza ingranditi più volte (stima mia dagli screenshot). Il design prevede mostri da 64×64. Da decidere se restare a 64 o scendere.

### Interfaccia: principi di Persona 3

Si prendono i principi, non l'aspetto: blu freddo con il bianco, linee tagliate in diagonale, testo grande e netto, atmosfera notturna. Il Focus (il tempo che si ferma) è il momento in cui lo stile dell'interfaccia si vede di più.

Conflitto aperto: il blu è anche il colore del tipo Acqua, e oggi il Focus mette un velo blu sullo schermo. Due soluzioni possibili: interfaccia blu con i tipi sempre dentro riquadri bianchi o scuri, oppure Focus di un altro colore (per esempio verdastro) e blu solo nei menu.

### Sangue e gore

Deciso da Davide: **gli sprite generati restano senza sangue; sangue, schizzi e pezzi sono effetti in codice** (particelle e shader).

Motivo: le regole di Midjourney vietano il gore, e nella loro definizione rientrano sangue, corpi mutilati e arti staccati ([linee guida della community](https://docs.midjourney.com/docs/community-guidelines)). Anche l'anatomia deformata dei mostri potrebbe avvicinarsi al limite: da provare con i primi concept.

### Somiglianze

Shin Megami Tensei e Persona usano già creature del folklore di tutto il mondo come mostri, Kitsune e Kappa compresi. Proposta, da confermare: aggiungere al "controllo somiglianze" della pipeline anche "se ricorda un demone di Shin Megami Tensei o Persona, si scarta".

## Domande aperte

- [ ] Chi è il domatore: volto e nome, o figura anonima?
- [ ] Nome del gioco e nome definitivo dell'orda.
- [ ] Mostri a 64×64 come da design, o più piccoli come in Legionbound?
- [ ] Blu dell'interfaccia contro blu del tipo Acqua.
- [ ] Aggiungere Shin Megami Tensei e Persona al controllo somiglianze?
- [ ] Steam: il questionario sui contenuti ha una sezione sui contenuti maturi, violenza compresa. Da compilare con attenzione quando si prepara la pagina ([documentazione Steamworks](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)).
