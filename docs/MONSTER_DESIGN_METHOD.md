# Monster Survivors · Metodo per le linee evolutive

Per creare una linea, rivedere uno stadio o passare il lavoro a un altro autore. Leggi anche la [revisione visiva](MONSTER_DESIGN_REVIEW.md), lo [studio di design](STUDIO_MONSTER_DESIGN.md) e la [galleria delle bozze](../art/concept/bozze/README.md).

## 1. Scegli quale spazio occupare

Prima di cercare l'animale, scrivi cosa vedrà fare il giocatore. Confronta la proposta con la linea dello stesso elemento e con la creatura dalla sagoma più simile. La fregata e la lucciola hanno entrambe una massa luminosa, ma per la prima la carica sale alla gola e per la seconda pende dall'addome.

- Verifica il roster in [DESIGN](DESIGN.md) e le meccaniche in [MOSTRI](MOSTRI.md). Consulta [LINEE_EVOLUTIVE](LINEE_EVOLUTIVE.md) per soggetti, varianti e tentativi scartati. Conserva gli identificativi delle alternative.
- Scegli fra Attorno, Campo e Perimetro. Spiega in una frase come si muove, cosa fa ai nemici e quale parte del corpo lo rende possibile. Segna il gameplay ipotetico come proposta.
- Parti da tre fenomeni reali, con una fonte verificata accanto a ciascuno. Distingui il fatto dall'invenzione. Per esempio la [planaria si divide e rigenera](https://biology.ucsd.edu/about/news/article_092517.html). La divisione interrotta e l'occhio che prende il controllo sono invenzioni del gioco.
- Presenta tre idee con proiezione sui tre stadi, ruolo e rischio di somiglianza. Esprimi una preferenza. Fai scegliere a Davide animale, carattere e palette. Se sceglie più linee tienile separate. Se ha già scelto, riparti da lì.

## 2. Disegna prima le tre ombre

Compila la tabella prima di scrivere il primo prompt. Questo esempio usa la planaria effettivamente scelta.

| | Stadio 1 | Stadio 2 | Stadio 3 |
|---|---|---|---|
| Momento | Compare un secondo sguardo | L'occhio domina il fianco | I corpi condividono l'occhio |
| Cosa c'è di nuovo | Gemma oculare | Collo sollevato | Tre teste indipendenti |
| Cosa si aggiorna | Lobi viola e sorriso | Lobi striati, occhio ingrandito | Macchie collegate, tre sorrisi |
| Posa | Raccolta | Testa alta, coda ripiegata | Colli ad altezze diverse |
| Da nero | Goccia con due punte | Curva verticale | Ventaglio a tre bracci |

**Regola di passaggio.** Copri il colore e pareggia l'ingombro. Quale forma appare o si apre? Dove si sposta il peso? Se la risposta è soltanto «più grande», cambia l'anatomia o il modo di stare in piedi. Verifica separatamente 1→2 e 2→3. Una posa diversa aiuta, ma l'evoluzione deve sopravvivere anche a una posa neutra.

Scegli un filo visivo e un cambiamento funzionale. La medusa conserva l'occhio mentre passa da polipo a disco a cupola. Il corpo del casuario si inclina e l'elmo diventa un cuneo da carica. Le quattro pinne della megattera terminano in onde. Un dettaglio che sporge dal profilo vale più di molti segni interni.

## 3. Prepara la generazione

L'elemento si legge dalla massa principale e dal gesto. Fuoco rosso, Acqua blu, Terra ocra o bruno, Natura verde, Aria azzurro chiaro, Fulmine giallo, Metallo grigio, Corruzione rosa. Riserva gli occhi rossi ai nemici corrotti. Verifica gli accostamenti a dimensione ridotta.

Usa un soggetto originale. Confrontalo con il roster e con figure riconoscibili già esistenti. Se basta cambiare tinta per confonderli, varia distribuzione del peso e organo principale. Un animale che indossa un oggetto, contiene un altro soggetto o ha un effetto appoggiato sul dorso richiede una ragione anatomica più forte. La sacca della fregata funziona perché si comprime, si espande e alimenta il soffio.

**Prompt in inglese.** Per lo stadio richiesto offri A, B e C con tre scelte visive leggibili. Mantieni costanti stile e inquadratura. Metti per primo ciò che Midjourney tende a perdere. Aggiungi un gesto e al massimo due novità principali. Evita nomi di franchise e similitudini con altri animali. Usa la versione approvata come riferimento visivo e lo stile già scelto quando disponibile.

```text
[stage] [element] [animal] monster, [dominant anatomy and silhouette], [approved features and palette], [new feature and pose], full body, three-quarter view facing left, chunky pixel art game sprite, thick dark outline, limited palette, flat light gray background --no shadow text scenery --stylize 50
```

Esempio per il serpente intermedio, con il vincolo più fragile all'inizio.

```text
young wind serpent monster, one unbranched navy tail ending in a single tight upward curl, tall S-shaped sky blue body with white cloud markings and cream belly, two long white whiskers, amber eyes, forehead pearl, swept back fins and flowing white mane, full body, three-quarter view facing left, chunky pixel art game sprite, thick dark outline, limited palette, flat light gray background --no wings legs forked tail shadow text scenery --stylize 50
```

## 4. Leggi l'immagine ricevuta

Tieni tre elenchi brevi per ogni iterazione.

| Registro | Domanda | Esempio |
|---|---|---|
| Da conservare | Cosa ha scelto Davide? | Tentacolini corti del calamaro anche quando spariscono le code lunghe |
| Da sviluppare | Quale imprevisto spiega una nuova capacità? | L'occhio sul fianco della planaria o le pinne secondarie della megattera |
| Da correggere | Qual è la modifica minima? | Ingrandire le cosce del ratto e ridare le punte alla coda, lasciando intatti i ventagli |

Rileggi ogni vincolo prima di consegnare. Se resta un difetto locale in una forma approvata, intervieni solo su quello. Non attribuire al risultato dettagli previsti nel prompt che nell'immagine mancano. Il granchio può creare le sfere durante l'attacco anche se lo sprite a riposo ha le chele vuote.

## 5. Controllo e consegna

1. Affianca i tre sprite su fondo neutro in celle da 64 px, poi osserva le sagome nere. Verifica i vuoti fra arti, la direzione dello sguardo e l'oggetto dell'attacco. Controlla se altre due linee si confondono.
2. Confronta con la scala effettiva di progetto e con uno sfondo affollato quando possibile. La [pipeline](../tools/sprite_pipeline.py) e i [ritocchi](../tools/sprite_retouch.json) possono cambiare proporzioni, colore e lettura. Una tavola statica non dimostra la resa animata.
3. Distingui fra ritocco locale, prova in movimento e revisione della forma. Per ogni critica indica cosa va mantenuto e come capire se la modifica funziona.
4. Registra la scelta più recente. Per un caricamento di bozze usa la galleria e tre file per linea in ordine, verifica hash e link sul ramo di lavoro. Mantieni distinti concept, sprite elaborati e disponibilità nel gioco. L'approvazione estetica da sola non abilita un nuovo mostro.

**Passaggio di consegne.** Indica codice, elemento, zona proposta, fonte biologica, tratto fisso, percorso dei tre stadi, versi del prompt da conservare, file scelti, eventuale ritocco, dubbio aperto e prossima decisione. Se una generazione si interrompe, riprendi dall'ultima immagine scelta.
