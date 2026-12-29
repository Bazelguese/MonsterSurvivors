# Monster Survivors — Linee evolutive (proposta)

Dec 1, 2026 · @Davide

Proposta da provare su Midjourney. Dal 2026-12-02 le evoluzioni sono nel design (`DESIGN.md`, "I mostri"); qui restano le prove d'arte, come le prime prove di `AMBIENTAZIONE.md`. Non cambia nessuna regola del gioco.

Scelte di Davide (2026-12-01): **8 linee, una per elemento**, **3 stadi** ciascuna, **l'elemento non cambia** evolvendo (corretto da Davide il 2026-12-02: il primo elemento resta, ma evolvendo se ne può aggiungere un secondo, vedi `MOSTRI.md`), furetto, talpa e medusa delle prime prove **restano e si rifanno**.

## Le 8 linee in breve

| Elemento | Animale | Cosa non cambia mai (la sagoma) | Cosa cresce | Rischio somiglianze da controllare |
| --- | --- | --- | --- | --- |
| Fuoco | Furetto mascherato | Corpo lungo, pelo rosso scuro e crema, maschera di fuoco attorno agli occhi | Il fuoco si allarga: maschera, poi metà coda, poi pizzetto, mantello e coda tutta in fiamme | Fiamme su collo e spalle (Typhlosion); furetto lungo (Furret) |
| Acqua | Medusa-ciclope | Un occhio solo grande al centro, blu traslucido | Polipo a terra, poi disco a stella, poi cupola coi tentacoli d'acqua | Corona e mantello (Jellicent); sfere rosse (Tentacruel); giglio di mare con gli occhi (Lileep) |
| Terra | Talpa-geode | Sempre bassa a terra, grandi artigli da scavo, pietra di geode | Il geode diventa scudo e poi la ricopre tutta; il muso diventa una trivella | Palla di roccia con braccia (Geodude); rocce con cristalli (Roggenrola, Boldore, Carbink); trivelle (Excadrill) |
| Natura | Lumaca-felce | Corpo a foglia con le venature, occhi grandi sulle antenne, sempre bassa | La felce sulla schiena si srotola: spirale, uncino, ventaglio | Pianta sulla schiena che cresce (Bulbasaur); albero sulla schiena (Torterra) |
| Aria | Colibrì-vortice | Sempre in volo, azzurrino, occhi grandi | Le ali si moltiplicano (2, 4, 6), il becco diventa una lancia, il corpo finisce in un vortice | Ali di nuvola (Swablu, Altaria); corpo che finisce in una nuvola (Tornadus) |
| Fulmine | Lemure catta | Coda ad anelli bianchi e neri, occhi ambra nella maschera nera, pelo grigio e bianco | Gli anelli della coda si accendono come una batteria | Corpo giallo, guance rosse, coda a zigzag o con la punta a fulmine (Pikachu, Raichu) |
| Metallo | Tartaruga alligatore cyborg | Guscio a tre file di punte, becco a uncino, sempre a terra | Il metallo sostituisce il corpo: un bullone, metà, tutto | Tartaruga azzannatrice (Chewtle, Drednaw); tartaruga coi cannoni (Blastoise) |
| Corruzione | Tasso degli occhi | Tasso basso e tozzo, pelo grigio scuro, striscia del muso rosa acceso | Sulla striscia del muso si aprono occhi: uno chiuso, poi aperto, poi tre | Bianchi e neri a strisce (Zigzagoon, Linoone, Obstagoon di Galar) |

Perché questi animali: ogni sagoma è diversa dalle altre (lungo, tondo fluttuante, tozzo, a spirale, piccolo volante, in piedi con coda, palla di aculei, occhioni), così a 64 px si distinguono anche senza colore. Il rischio somiglianze non è un divieto: è cosa guardare nei risultati (controllo somiglianze della pipeline). **I nomi dei giochi non vanno mai nei prompt.**

## Regole per tutte le linee

1. **Gli stadi crescono di grandezza** (corretto il 2026-12-01 su richiesta di Davide: prima la regola diceva il contrario, e gli stadi finivano grandi uguali). Le immagini di Midjourney riempiono tutte il riquadro, quindi la grandezza la decide il gioco, nei dati del mostro (`sprite_size`): stadio 1 al 70%, stadio 2 al 100%, stadio 3 al 140% di un mostro di oggi (1,1 / 1,6 / 2,2 unità; a 1920×1080 circa 90, 128 e 180 px). Numeri segnaposto, le evoluzioni non sono ancora nel gioco. Lo script fa `art/sprites/_linee.png`, con i tre stadi di ogni linea alla loro grandezza. Oltre alla grandezza contano le proporzioni: stadio 1 testa enorme, stadio 3 testa piccola su un corpo grosso.
2. **Prompt corti, con la creatura all'inizio.** Prima stadio, elemento e animale (`baby fire ferret`), poi i tratti fissi della colonna "Cosa non cambia mai", poi al massimo due dettagli dello stadio. Midjourney tiene 2 o 3 dettagli e lascia cadere gli altri: nelle prime prove la talpa evoluta ne aveva 9 e ha perso cristalli, artigli e muso.
3. **Niente parole che chiamano un altro animale o oggetto** ("come un pangolino", "fortezza"): prendono il sopravvento sulla creatura.
4. **Niente frasi su immagini che Midjourney non vede** ("stessa forma della sua versione piccola"): la versione piccola gliela si dà come immagine di riferimento, non a parole.
5. **Più mostro che animale** (deciso da Davide il 2026-12-01, per le linee dopo il lemure): l'animale è il punto di partenza, ma ogni linea ha qualcosa che un animale vero non ha (un corpo di pietra, un'anatomia impossibile). Resta carino: l'horror è delle versioni corrotte.
6. **Un solo elemento per linea**, col suo colore (tabella in `AMBIENTAZIONE.md`). Dal 2026-12-02 un mostro può prendere un secondo elemento evolvendo (`MOSTRI.md`): come si vede negli sprite è ancora da decidere.
7. Tutti i prompt hanno già: vista di tre quarti verso sinistra, niente ombre, sfondo grigio chiaro piatto, `--stylize 50`, riferimento di stile.
8. **La postura cambia in una direzione sola** (da Davide, 2026-12-01): da uno stadio all'altro il mostro può alzarsi, allungarsi, allargarsi, ma non tornare indietro (in piedi allo stadio 2 e di nuovo a quattro zampe allo stadio 3 non ha senso). Meglio ancora se la postura viene da come vive l'animale.
9. **Ogni stadio cambia la sagoma, non solo i dettagli** (da Davide, 2026-12-01): se tra uno stadio e l'altro cambiano solo pezzi piccoli (una placca, un colore), non si legge come un'evoluzione.
10. **Niente pose addormentate** (da Davide, 2026-12-01): un mostro che dorme è difficile da animare. Anche il cucciolo è sveglio.
11. **Le versioni corrotte non si generano** (deciso da Davide il 2026-12-02): le fa uno shader sugli sprite dei mostri. Le righe "Per la versione corrotta" di ogni linea restano come spunti per lo shader e per gli effetti.
12. **Per le linee nuove la traccia è `STUDIO_MONSTER_DESIGN.md`** (deciso da Davide il 2026-12-06), con le sue regole: sagoma che si riconosce da nera, due ganci per linea, il secondo elemento che prende una parte sola del corpo. Le linee già fatte per ora non si ritoccano.
13. **Un tratto che sporge dalla sagoma fin dallo stadio 1** (Davide, 2026-12-06). Nel prompt non si scrive "tratto che sporge": Claude lo traduce in parole concrete, all'inizio del prompt e con la misura (`very long curled tail held high`), senza nominare altri animali o oggetti (regola 3).
14. **Un'evoluzione aggiunge, non toglie** (Davide, 2026-12-26, dopo la rana 34). Quello che lo stadio prima aveva resta, e cresce; quando una prova si rifà, i dettagli buoni della prova prima restano e si aggiunge solo quello che Davide chiede. Se Davide chiede "più grosso" o "il vento attorno", vuol dire *in più*, non *al posto di*. Prima di mandare un prompt rifatto, Claude controlla riga per riga di non aver tolto niente di quello che c'era.

## Prima di generare

Controllato sulle prime prove (2026-12-01): i PNG di Midjourney portano scritto dentro il prompt usato, e tutti avevano `--chaos 20`; sei su otto avevano anche `--profile 1pjlv31`.

- **Niente `--chaos`** (nell'interfaccia web si chiama Variety). Più è alto, più le 4 immagini sono diverse tra loro, ma meno fedeli al prompt.
- **Personalizzazione spenta.** `--profile` (o `--p`) spinge le immagini verso un gusto salvato sull'account; se la personalizzazione è attiva nelle impostazioni di creazione viene aggiunto anche senza scriverlo. Per queste prove va spenta, così i risultati dipendono solo dal prompt e dal riferimento di stile.
- **`--stylize 50`** è già nei prompt: più è basso, più Midjourney segue il prompt e meno ci mette del suo (va da 0 a 1000, normale 100). Se le creature escono rigide o spente, prova 100; se escono ancora lontane dal prompt, prova 25.
- **Le evoluzioni si fanno dopo la forma base**, mai prima: servono come riferimento.

## Come tenere la stessa creatura da uno stadio all'altro

Cercato il 2026-12-01. **Attenzione:** le pagine della documentazione di Midjourney non si aprivano da qui; quello che segue viene dai riassunti della ricerca, quindi va confermato da te nell'interfaccia.

- La versione di Midjourney predefinita oggi è la **V8.2**. Per tenere lo stesso personaggio c'è l'**Edit Model**: accetta **fino a 4 immagini di riferimento**, si apre dal web (dalla barra di creazione o aprendo un'immagine) oppure con `--edit` su Discord. Sostituisce i vecchi Omni Reference (`--oref`) e Character Reference (`--cref`).
- Lo **Style Reference** (`--sref`) funziona insieme all'Edit Model. Per la V8.2 Midjourney consiglia di descrivere lo stile anche a parole: i nostri prompt lo fanno già.
- **Piano B:** se l'Edit Model non tiene la creatura, aggiungere `--v 7 --oref [link dello stadio 1] --ow 100` al prompt (Omni Reference della V7: una sola immagine, costa il doppio, non va in modalità Fast né Draft). Con `--ow` più basso cambia di più, più alto copia di più.

**Procedura per ogni linea:**

1. **Stadio 1:** prompt normale. Per furetto, talpa e medusa puoi mettere il vecchio concept come riferimento, se la creatura ti piaceva.
2. **Stadio 2:** Edit Model con lo **stadio 1** come riferimento, più il prompt dello stadio 2.
3. **Stadio 3:** Edit Model con **stadio 1 e stadio 2** come riferimenti, più il prompt dello stadio 3.
4. **Se uno stadio cambia troppo poco** rispetto al precedente (successo allo stadio 3 della talpa): i riferimenti pesano più del prompt. Si rigenera senza immagini di riferimento, solo con `--sref`, e col prompt che comincia da quello che cambia. Più il cambio è grande, meno riferimenti.
5. Mandami i 3 PNG scelti: li passo dallo script e ti preparo l'anteprima a 64 px, con i 3 stadi affiancati, per vedere se si leggono come la stessa creatura.

**Una linea alla volta** (deciso da Davide il 2026-12-01). Si parte dal **lemure** (sezione 6): animale nuovo, dice se una creatura mai provata regge i 3 stadi. Seconda: la **talpa** (sezione 3), fatta. Terza: la **medusa** (sezione 2), fatta. Quarta: la **lumaca** (sezione 4), fatta. Quinta: la **tartaruga alligatore cyborg** (sezione 7), al posto dell'istrice scartato, fatta. Sesta: il **colibrì** (sezione 5), fatta. Settima: il **furetto** (sezione 1), fatta. Ottava e ultima: il **tasso** (sezione 8), fatta. **Tutte e 8 le linee sono fatte** (2026-12-02); restano i ritocchi (i colori si valutano più avanti, vedi "Sfondo tolto dallo script; colori annullati", in fondo).

`[LINK_STILE]` = link Midjourney del **furetto evoluto** (il riferimento di stile scelto). Non è ancora annotato nel progetto: quando me lo mandi lo scrivo qui e in `AMBIENTAZIONE.md`.

---

## 1. Fuoco — Furetto mascherato (settima linea, fatta)

### L'idea: la maschera del furetto è di fuoco

Deciso da Davide il 2026-12-01 (al posto del furetto-miccia con le zampe in più, scartato). Molti furetti veri hanno una **maschera** scura attorno agli occhi. Il nostro ce l'ha di fuoco, e stadio dopo stadio il fuoco si allarga: alla coda, poi al mento e alle spalle, finché il furetto porta un **pizzetto** e un **mantello** di fiamme, come un bandito o un duellante.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Maschera** | Piccola, di fuoco, attorno agli occhi | Di fuoco | Di fuoco, più grande e accesa |
| **Coda** | Normale | **Metà coda in fiamme** | **Tutta in fiamme** |
| **Pizzetto** | — | — | **Un pizzetto di fuoco** sotto il mento |
| **Mantello** | — | — | **Un mantello di fiamme** dalle spalle |
| **Ciuffo** | — | **Un ciuffo ribelle** sulla testa | Lo stesso ciuffo, più grande (di fuoco negli sprite: va bene così, Davide 2026-12-04) |
| **Corpo e posa** | Piccolo, già lungo, basso, curioso | **Molto più lungo, sempre con quattro zampe**, attento | Grande, lungo, fiero |

- **Il corpo è sempre lungo** (è un furetto). Pelo rosso scuro e crema: il rosso del Fuoco anche senza fiamme. Niente corpo giallo (Fulmine), niente blu, viola, rosa.
- **Tra stadio 1 e 2 il cambio è piccolo** (solo la coda): per farlo leggere, lo stadio 2 è molto più lungo (quattro zampe, mai di più) e ha un ciuffo ribelle sulla testa (Davide, 2026-12-01), e nel gioco è più grande (regola 1).
- **Somiglianze da controllare:** Quilava e Typhlosion (fiamme su collo e spalle: il mantello dello stadio 3 è proprio lì, va controllato bene); Furret (furetto lungo); Delphox e Braixen (volpi di fuoco "da mago").
- **Per le pose, più avanti:** da fermo il mantello e la coda ondeggiano; il lancio è un giro su sé stesso che fa schioccare il mantello.
- **Per la versione corrotta (spunti per lo shader):** la maschera spenta e colata come cera, il mantello ridotto a cenere che si sfalda, la coda carbonizzata.

**Stadio 1** (senza riferimenti)

```text
baby fire ferret monster, small slim ferret with a long body, dark red and cream fur, a small mask of fire around its eyes, big round eyes, standing low on four paws, curious, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, wings, yellow body, blue, purple, pink, flames on neck, flames on back, flaming tail --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young fire ferret monster, very long stretched slim ferret body, only four legs, dark red and cream fur, a wild messy tuft of fur sticking up on its head, a mask of fire around its eyes, the back half of its tail on fire, big eyes, alert, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, wings, yellow body, blue, purple, pink, flames on neck, flames on back, extra legs, six legs --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult fire ferret monster, large long ferret with dark red and cream fur, a big wild messy tuft of fur sticking up on its head, a blazing mask of fire around its fierce eyes, a small pointed goatee of fire under its chin, a cape of flames flowing from its shoulders, a fully flaming tail, proud stance on four paws, small head, large body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, wings, yellow body, blue, purple, pink --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** la maschera di fuoco c'è in tutti e tre? La coda brucia a metà nello stadio 2 e tutta nello stadio 3? Allo stadio 3 si vedono pizzetto e mantello? Ricorda Typhlosion?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/furetto_mascherato_1.png`, `furetto_mascherato_2.png`, `furetto_mascherato_3.png`; sprite in `art/sprites/`. La maschera c'è in tutti e tre; lo stadio 2 è molto più lungo; lo stadio 3 ha pizzetto, mantello e coda in fiamme.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Il ciuffo è di fuoco** negli stadi 2 e 3, non di pelo come deciso. **Non serve più: il 2026-12-04 Davide ha detto che va bene di fuoco.**

   ```text
   Change only the tuft on top of the head: make it a messy tuft of dark red fur, not fire. Do not change anything else.
   ```

2. **Ombre lilla sul pelo crema** (stadio 2) e grigio-azzurre (stadio 3): tirano al viola dell'orda e al blu dell'Acqua.

   ```text
   Change only the shadows of the cream fur: make them warm beige and light brown, with no lilac, purple or blue. Do not change anything else.
   ```


## 2. Acqua — Medusa-ciclope (terza linea, fatta)

### L'idea: la vita vera di una medusa, con un occhio solo

Le meduse vere crescono passando per forme diversissime: da larva si attaccano a uno scoglio e diventano un **polipo**, una specie di piccolo vaso con una corona di tentacoli; poi il polipo si divide in dischi che si staccano e nuotano via (**efira**, un disco a stella coi lobi grandi); infine l'efira diventa la **medusa** adulta, la cupola coi tentacoli. Sono i nostri tre stadi: un'evoluzione drastica, ma vera.

**Cosa la fa mostro:** le meduse vere non hanno occhi né cervello. La nostra ha **un occhio solo, grande, al centro del corpo**, che resta uguale in tutti e tre gli stadi: è il filo che lega forme così diverse, e un occhio grande si vede anche a 64 px (quelli piccoli spariscono, come al lemure). Allo stadio 3 i tentacoli sono fatti d'acqua che scorre: è l'elemento.

| | Stadio 1 — Polipo | Stadio 2 — Efira | Stadio 3 — Medusa |
| --- | --- | --- | --- |
| **Sagoma** | Piccola e verticale, appoggiata a terra su un piede a ventosa | Piatta e larga, una stella che fluttua | Alta, una cupola che fluttua coi tentacoli lunghi |
| **Occhio** | Grande, assonnato | Al centro del disco | Dentro la cupola, agguerrito |
| **Tentacoli** | Un anello corto in cima | Corti, sotto il disco | Lunghi, fatti d'acqua che scorre |
| **Racconto** | Nasce attaccata, aspetta | Si stacca e comincia a nuotare | Padrona dell'acqua |

- **Postura in una direzione sola:** sale dal fondo verso l'alto. Attaccata a terra, poi fluttua piatta, poi fluttua alta.
- **Si genera senza immagini di riferimento, tutti e tre gli stadi.** Il cambio da uno stadio all'altro è grande, e i riferimenti verrebbero copiati (lezione della talpa). A tenere insieme la linea ci pensano l'occhio, descritto con le stesse parole in tutti e tre i prompt, il blu e `--sref`.
- **Colori:** blu traslucido (Acqua), bianco, pupilla blu scuro. **Mai rosso** (le sfere rosse di Tentacruel), **mai rosa** (Corruzione e Toxapex).
- **Somiglianze da controllare:** Jellicent e Frillish (corona, tentacoli a mantello, faccia: per questo allo stadio 3 c'è `cape, crown, face` tra le esclusioni); Tentacool e Tentacruel (sfere rosse); Lileep (un giglio di mare con gli occhi: lo stadio 1 non deve sembrare un fiore su uno stelo).
- **Per le pose, più avanti:** il polipo saltella sul piede; la medusa adulta "respira" pulsando la cupola, che è come nuotano le meduse vere.
- **Per la versione corrotta (spunti per lo shader):** la medusa vera può fare una pila di copie di sé (lo stadio tra polipo ed efira, la strobila): la corrotta è una pila di meduse fuse insieme, con un occhio per ognuna.

**Stadio 1** (senza riferimenti)

```text
baby water jellyfish monster, a tiny polyp shaped like a little vase standing on a small sucker foot, a ring of short blue tentacles on top, one big round eye with a dark blue pupil in the middle of its translucent blue body, sleepy, oversized eye, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, red, pink --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young water jellyfish monster, floating in the air, a flat translucent blue star-shaped disc with big rounded lobes around the edge, one big round eye with a dark blue pupil in the center of the disc, short thin tentacles under the disc, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, red, pink, legs --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult water jellyfish monster, floating in the air, a large translucent blue dome, one big round eye with a dark blue pupil inside the dome, fierce, long flowing tentacles made of streams of water, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, red, pink, legs, cape, crown, face --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** l'occhio è uno solo, grande e uguale nei tre stadi? Lo stadio 1 sta a terra, il 2 è piatto, il 3 è alto? Niente gambe negli stadi 2 e 3? Niente corona, mantello o faccia allo stadio 3?

### Forme scelte (2026-12-01)

Generate da Davide e scelte: `art/concept/medusa_ciclope_1.png`, `medusa_ciclope_2.png`, `medusa_ciclope_3.png`. Polipo, efira a stella e medusa sono venuti come da idea, senza immagini di riferimento.

Passate dallo script: **l'occhio si legge in tutti e tre**, ed è la cosa che le tiene insieme. Da ritoccare, con le stesse regole dei ritocchi del lemure (il ritocco 1 non serve più: le ombre diventavano viola solo per la palette, tolta il 2026-12-01):

1. **Stadi 1 e 3, le ombre lilla.** L'azzurro-lavanda delle ombre, ridotto alla palette, diventa viola: il colore dell'orda.

   ```text
   Change only the shading colors: make all shadows pure blue and dark blue, with no lavender, lilac or purple. Do not change anything else.
   ```

2. **Stadio 2, i bordi rosa.** Il rosa sul bordo della stella è il colore della Corruzione.

   ```text
   Change only the pink highlights on the edges: make them white and light blue. Do not change anything else.
   ```

3. **Facoltativo, stadio 3.** I tentacoli sono normali, non d'acqua che scorre, e l'occhio non è agguerrito.

   ```text
   Change only the tentacles: make them flowing streams of clear water with small droplets. Make the eye a bit fiercer with a slightly lowered upper eyelid. Do not change anything else.
   ```


## 3. Terra — Talpa-geode (seconda linea, fatta)

**Stadio 3 ridisegnato (approvato da Davide il 2026-12-28, vale questo):** tre grandi artigli per zampa davanti, trivella sporgente, cristalli blu e viola in fila sulla schiena, corazza ocra. Davide: "Sostituisci tutti e 6". Entra nel gioco insieme al suo scheletro nuovo. Originale in `art/concept/bozze/restyling/`. Dove il testo sotto descrive il terzo stadio di prima, vale questa riga.

### L'idea: un mostro col corpo di pietra che si apre

Deciso da Davide il 2026-12-01: più mostro, meno animale (la prima proposta, una talpa dal naso a stella, era "solo una talpa"). La talpa-geode è un mostro fatto di due materie: **testa e zampe sono di talpa, pelose e calde; il corpo è un geode**, una pietra tonda che dentro è cava e piena di cristalli. Crescendo il geode si crepa e poi si spacca, e i cristalli escono.

| | Stadio 1 | Stadio 2 | Stadio 3 |
| --- | --- | --- | --- |
| **Sagoma** | Una palla di pietra appoggiata a terra, con testa e manone che spuntano | Una talpa bassa a quattro zampe, col corpo peloso fuori dalla pietra | Bassa e larga, con una corona di cristalli che sale dalla schiena |
| **Il geode** | Chiuso, liscio: il cucciolo ci sta dentro | Diventato uno scudo che copre solo la schiena, con una crepa e pochi cristalli | Lo scudo cresce fino a chiudere tutto il corpo in un unico geode, coi cristalli a corona |
| **Artigli** | Zampe rosa, enormi per il corpo | Artigli marroni con le punte di pietra | Pale di pietra enormi |
| **Muso** | A punta, naso rosa | **A trivella, di pietra** | **La trivella occupa tutta la faccia** |
| **Occhi** | Chiusi a mezzaluna | Chiusi | **Aperti e agguerriti**, alla base della trivella |
| **Racconto** | Un sasso che ha messo fuori la testa | È uscita dal sasso e se lo porta sulla schiena; scava col muso | La pietra l'ha ricoperta tutta: ora è un geode che scava, e apre gli occhi per combattere |

- **Sempre bassa a terra:** la talpa vive scavando, quindi non si alza mai in piedi. La sagoma cresce in una direzione sola: palla, ovale basso, poi larga con la corona di cristalli (prima versione dello stadio 2 in piedi, scartata da Davide: in piedi e poi di nuovo a quattro zampe non ha senso).
- **Stadio 2 e 3 (decisi da Davide il 2026-12-01):** allo stadio 2 il corpo esce dal geode, che resta solo sulla schiena come uno scudo, e il muso diventa una trivella; allo stadio 3 lo scudo ricopre tutto il corpo in un unico geode coi cristalli, la trivella occupa tutta la faccia e gli occhi si aprono. Lo stadio 1 tiene il muso a punta col naso rosa. Rischio somiglianze alto: Drilbur ed Excadrill sono talpe con la trivella; allo stadio 3, tutto di pietra, anche Geodude e i mostri di roccia.
- **Cosa si legge a 64 px:** la pietra (palla chiusa, scudo sulla schiena, geode intero con la corona di cristalli) e il muso (punta, trivella, trivella che è tutta la faccia).
- **Occhi chiusi negli stadi 1 e 2, a mezzaluna:** la talpa ha occhi minuscoli, e puntini piccoli a 64 px spariscono (successo al lemure); chiusi si leggono come un sorriso. **Allo stadio 3 si aprono, agguerriti** (Davide, 2026-12-01): devono essere grandi abbastanza da vedersi a 64 px.
- **Colori:** pelo marrone e pietra grigio-ocra (la Terra), cristalli giallo-ocra chiari. **Mai viola né rosa acceso:** il viola è dell'orda, il rosa della Corruzione. Il rosa pallido sta solo nel naso e nelle zampe del cucciolo.
- **Somiglianze da controllare, alte:** Geodude (una palla di roccia con due braccia); Roggenrola, Boldore e Gigalith (rocce con cristalli arancioni: per questo i nostri cristalli sono lunghi prismi chiari, raccolti in una corona, non bozzi arancioni sparsi); Carbink (roccia con cristalli); Drilbur ed Excadrill (talpe con la trivella). Niente buche (Diglett), niente guscio da tartaruga.
- **Per le pose, più avanti:** da ferma i cristalli brillano a turno; il lancio è un colpo d'artigli a terra; il cucciolo può rotolare come un sasso.
- **Per la versione corrotta (spunti per lo shader):** il geode marcio e spaccato male, i cristalli diventati **viola** (l'ametista è un geode vero, e il viola è il colore dell'orda), la trivella spezzata, gli occhi tanti.

**Stadio 1**

```text
baby earth mole monster, its round body is a closed stone geode, furry brown mole head with a pointed snout and pink nose, tiny closed smiling eyes, two oversized pink digging paws, resting on the ground, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, drill, turtle shell, face on the rock, hole in the ground, purple --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
young earth mole monster, on all fours low to the ground, furry brown body, a stone shield of geode rock covering only its back with a crack showing a few golden-ochre crystals, drill-shaped stone snout, tiny closed eyes, big brown digging claws with stone tips, same creature as the reference, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, turtle shell, face on the rock, hole in the ground, purple --sref [LINK_STILE]
```

**Stadio 3** (senza immagini di riferimento, solo `--sref`: vedi sotto)

```text
giant fully evolved earth monster, a massive round stone geode body with a huge crown of golden-ochre crystals bursting out of its back, its whole face is a giant stone drill, two big fierce open eyes, huge stone shovel claws of a mole, crouched low and wide, ready to charge, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, turtle shell, hole in the ground, purple, fur --sref [LINK_STILE]
```

**Stadio 3, prima prova (2026-12-01):** generato con gli stadi 1 e 2 come riferimento, è cambiato troppo poco per sembrare un'evoluzione: i riferimenti vengono copiati e la frase "same creature as the references" spingeva a copiare ancora di più. Ora il prompt comincia da quello che è nuovo (geode gigante, faccia a trivella, occhi agguerriti), toglie quella frase e il pelo, e lo stadio 3 si genera **senza immagini di riferimento**, solo con `--sref` per lo stile. Se poi esce troppo diverso dalla linea, si prova con il solo stadio 2 come riferimento.

**Cosa guardare nei risultati:** si capisce che testa e zampe sono pelose e il corpo è pietra? La faccia sta solo sulla testa? Lo stadio 1 ricorda Geodude, lo stadio 3 Boldore? Il geode è chiuso, crepato, aperto?

### Forme scelte (2026-12-01)

Generate da Davide e scelte: `art/concept/talpa_geode_1.png`, `talpa_geode_2.png`, `talpa_geode_3.png`. Lo stadio 1 è una talpa pelosa seduta davanti al suo geode; gli stadi 2 e 3 hanno la trivella e la corona di cristalli; il 3 ha gli occhi aperti e agguerriti.

Passate dallo script, tre cose da ritoccare (il ritocco 2 pesa meno da quando la palette è tolta, il 2026-12-01: il rosa resta quello originale, non più il rosa acceso della Corruzione), con le stesse regole dei ritocchi del lemure (frase iniziale "Edit this pixel art sprite. Change ONLY…"):

1. **Stadio 3, i colori.** Il corpo è blu con crepe arancioni e rosse: a 64 px si legge come Acqua o Fuoco, non come Terra.

   ```text
   Change only the colors of the body: make the stone body ochre, brown and warm grey, with no blue, no red and no orange cracks. Keep the crystals, the drill, the eyes and the pose exactly the same.
   ```

2. **Stadio 1, le zampe.** Il rosa delle zampe e del naso, ridotto alla palette, diventa il rosa acceso della Corruzione.

   ```text
   Change only the paws and the nose: make them a pale, soft beige-pink, much less saturated. Do not change anything else.
   ```

3. **Stadi 2 e 3, la sagoma.** Sono la stessa posa con la stessa corona: lo stadio 3 si distingue solo per colori e occhi. Più avanti si può rigenerare lo stadio 3 più grosso e diverso nella forma; per ora va bene così (Davide è passato alla linea successiva).


## 4. Natura — Lumaca-felce (quarta linea, fatta)

### L'idea: il guscio è una felce che si srotola

Le foglie nuove delle felci nascono arrotolate a spirale strettissima (si chiamano "pastorali" o "riccioli", in inglese *fiddlehead*), e crescendo si srotolano dalla punta. **Hanno la forma di un guscio di lumaca.** La nostra lumaca non ha un guscio: ha una felce viva che le cresce sulla schiena, e la sua evoluzione è la felce che si srotola.

Il corpo viene da un animale vero: la lumaca di mare *Elysia chlorotica* è verde smeraldo, ha la forma di una foglia e tiene nel corpo il verde delle alghe che mangia (se la usi davvero come una pianta, per fare energia dal sole, gli scienziati lo discutono ancora). Qui il corpo è una foglia con le venature.

**Cosa la fa mostro:** è mezza animale e mezza pianta. Un animale vero non ha una felce al posto del guscio.

| | Stadio 1 | Stadio 2 | Stadio 3 |
| --- | --- | --- | --- |
| **Sagoma** | Bassa e tonda, con una spirale stretta sulla schiena | Bassa, con un ricciolo alto che sale dalla schiena a forma di punto di domanda | Bassa, con un grande ventaglio di fronde aperte |
| **La felce** | Arrotolata stretta, pelosetta | Mezza srotolata, spuntano le prime foglioline | Tutta aperta; in punta alle fronde restano piccoli riccioli |
| **Corpo** | Piccola foglia verde, liscia | Più lunga, con due balze di foglia ondulate sui fianchi | Grande, con le balze sui fianchi larghe e ondulate |
| **Occhi** | Grandi, su antenne corte | Su antenne lunghe con foglioline | Su antenne lunghissime con piccole foglie |
| **Racconto** | Un germoglio che striscia | La felce comincia ad aprirsi | Un piccolo bosco che cammina |

- **Postura in una direzione sola:** il corpo resta sempre basso e strisciante; cresce solo la felce, che si srotola e sale. La spirale che si apre si legge anche a 64 px: stretta, a uncino, a ventaglio.
- **Occhi grandi in cima alle antenne**, come le lumache vere, ma grandi: quelli piccoli, rimpiccioliti, spariscono.
- **Stadio 2 (da Davide, 2026-12-01):** non deve cambiare solo la felce. Le antenne si allungano e mettono foglioline; il corpo si allunga e sui fianchi crescono balze di foglia ondulate (la lumaca di mare *Elysia* ha i fianchi a forma di foglia). Allo stadio 3 antenne e balze crescono ancora.
- **Si genera senza immagini di riferimento**, come la medusa: il corpo a foglia e gli occhi sulle antenne sono descritti con le stesse parole nei tre prompt.
- **Colori:** verde in tutte le sue sfumature (la Natura). **Mai lilla, viola o rosa**: alla medusa le ombre lavanda, ridotte alla palette, sono diventate viola orda.
- **Somiglianze da controllare:** Bulbasaur, Ivysaur e Venusaur (una pianta sulla schiena che cresce: da noi è una felce a spirale, mai un bulbo né un fiore); Torterra (un albero sulla schiena: niente alberi); Shelmet e Magcargo (lumache).
- **Per le pose, più avanti:** da ferma le fronde ondeggiano; il lancio è la felce che si srotola di colpo verso il nemico.
- **Per la versione corrotta (spunti per lo shader), presa dalla realtà:** esiste un verme parassita (*Leucochloridium paradoxum*) che entra nelle antenne delle lumache, le gonfia a strisce e le fa pulsare, per farle sembrare bruchi e farle mangiare dagli uccelli. La lumaca corrotta ha le antenne gonfie, a strisce viola, che pulsano, e la felce marcia.

**Stadio 1** (senza riferimenti)

```text
baby nature snail monster, small leaf-shaped green body with leaf veins, big round eyes on top of two short eyestalks, its shell is a tightly curled fuzzy fern fiddlehead spiral, crawling, oversized eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, legs, tree, flower, purple, pink --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young nature snail monster, longer leaf-shaped green body with wavy leafy frills along both sides, big round eyes on top of two long eyestalks with tiny leaves, its fern fiddlehead shell is half unrolled into a tall curled frond rising from its back, crawling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, legs, tree, flower, purple, pink --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult nature snail monster, large leaf-shaped green body with big wavy leaf frills along both sides, big round eyes on top of two very long eyestalks with small leaves, a huge fan of fully unrolled fern fronds rising from its back, small curled spirals at the frond tips, majestic, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, legs, tree, flower, purple, pink --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** la felce si legge come una spirale che si apre (stretta, a uncino, a ventaglio)? Il corpo sembra una foglia? Gli occhi sulle antenne sono grandi? Ricorda Bulbasaur?

### Forme scelte (2026-12-01)

Generate da Davide e scelte: `art/concept/lumaca_felce_1.png`, `lumaca_felce_2.png`, `lumaca_felce_3.png`; sprite in `art/sprites/`. La felce si legge bene nei tre stadi (spirale, uncino, ventaglio coi riccioli in punta); allo stadio 2 compaiono antenne con foglioline e corpo frastagliato.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Gli occhi cambiano colore a ogni stadio** (crema, arancio, rosa-rosso). Allo stadio 3 il rosa-rosso ricorda il rosa della Corruzione.

   ```text
   Change only the eyes: make them cream white with a dark brown pupil, like a snail's eyes. Do not change anything else.
   ```


## 5. Aria — Colibrì-vortice (sesta linea, fatta)

### L'idea: un colibrì che diventa vento

Due fatti veri: il colibrì sta fermo in aria battendo le ali così in fretta che si vedono sfocate; e il **colibrì spadaccino** è l'unico uccello col becco più lungo del corpo. Il nostro mostro spinge tutte e due le cose oltre il possibile: **le ali si moltiplicano** finché diventano un anello di vento, **il becco diventa una lancia**, e il corpo, da sotto, si scioglie in un piccolo vortice.

**Cosa lo fa mostro:** quattro e poi sei ali, e metà corpo fatto di vento.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Una pallina di piume | Lungo e sottile, orizzontale, con l'ago davanti | Un anello di vento attorno al corpo e un vortice sotto: verticale |
| **Becco** | Corto | Un ago lungo quanto il corpo | Una lancia più lunga del corpo |
| **Ali** | Due, piccole e sfocate | Quattro | Sei, sfocate in un anello di vento |
| **Coda** | Piumino | Due lunghi nastri che si arricciano nel vento | Il corpo finisce in un piccolo vortice |
| **Racconto** | Un batuffolo che sta a galla nell'aria | Impara a pungere | È diventato metà vento |

- **Postura in una direzione sola:** sempre in volo; dal corpo verso il vento.
- **Ogni stadio cambia la sagoma** e più pezzi insieme: becco, ali, coda.
- **Occhi grandi e scuri.**
- **Colori:** azzurrino chiaro e bianco (l'Aria, più chiara del blu dell'Acqua). **Niente verde e rosso** dei colibrì veri (sono Natura e Fuoco), niente viola né rosa.
- **Somiglianze da controllare:** Swablu e Altaria (ali di nuvola: per questo niente nuvole, il vento è fatto di linee che girano); Tornadus (genio col corpo che finisce in una nuvola: il nostro vortice è sottile e trasparente, niente faccia da uomo); Ninjask (ali sfocate).
- **Gli effetti del vento** (le linee che girano) a 128 px possono diventare macchie chiare: se succede, il vortice si fa più grosso o si lascia agli effetti in codice.
- **Per le pose, più avanti:** da fermo le ali sono un anello che vibra; il lancio è una picchiata col becco avanti.
- **Per la versione corrotta (spunti per lo shader):** ali strappate e spennate, il becco spezzato, il vortice che si è fermato e pende sotto come uno straccio (le piume strappate e ali bucate di `AMBIENTAZIONE.md`).

**Stadio 1** (senza riferimenti)

```text
baby air hummingbird monster, tiny round fluffy pale sky-blue and white body, short beak, huge round dark eyes, two small blurred fast wings, hovering in the air, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, legs, cloud, green, red, purple, pink --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young air hummingbird monster, slim pale sky-blue and white body, a long thin needle beak as long as its body, big dark eyes, four wings, two long tail streamers curling in the wind, hovering in the air, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, legs, cloud, green, red, purple, pink --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult air hummingbird monster, large pale sky-blue and white body, a huge lance beak longer than its body, big fierce dark eyes, six wings blurred into a ring of wind around it, its lower body ends in a small swirling whirlwind instead of a tail, hovering in the air, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, legs, cloud, green, red, purple, pink --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** le ali sono due, quattro, sei? Il becco si allunga fino a superare il corpo? Allo stadio 3 sotto c'è un vortice e non una nuvola? I colori restano azzurrini, senza verde e rosso?

### Forme scelte (2026-12-01)

Generate da Davide e scelte: `art/concept/colibri_vortice_1.png`, `colibri_vortice_2.png`, `colibri_vortice_3.png`; sprite in `art/sprites/`. Le sagome cambiano bene (pallina, ago orizzontale coi nastri, anello di vento col vortice sotto) e il vortice resta anche dopo lo script.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Stadio 3 lilla e viola:** le ombre del corpo e del vento tirano al viola, il colore dell'orda.

   ```text
   Change only the colors: make all shadows and the wind pale sky blue and light grey, with no lavender, lilac or purple. Do not change anything else.
   ```

2. **Le ali non sono 2, 4, 6:** allo stadio 2 se ne vedono due. Facoltativo: rigenerare lo stadio 2 con quattro ali ben visibili.


## 6. Fulmine — Lemure catta (prima linea, fatta)

### L'idea: la coda è una batteria

La coda del lemure catta vero ha anelli bianchi e neri. Qui gli anelli bianchi sono le celle di una batteria: **si accendono di giallo uno stadio dopo l'altro**. Così l'evoluzione si legge da un solo dettaglio, anche a 64 px e in mezzo all'orda. Gli anelli sono 5 e larghi, non i 13 circa del lemure vero, perché a 64 px anelli sottili diventano grigio.

Ogni stadio prende un comportamento vero del lemure catta e lo carica di elettricità:

| | Stadio 1 | Stadio 2 | Stadio 3 |
| --- | --- | --- | --- |
| **Sagoma** | Una palla di pelo con la coda avvolta attorno | A quattro zampe, coda alzata dritta | Seduto dritto, braccia aperte, coda in verticale come un'antenna |
| **Coda (la batteria)** | Anelli spenti, una scintilla sulla punta | Accesi gli anelli verso la punta | Tutti accesi, una palla di scintille in punta |
| **Pelo** | Liscio | Ritto per l'elettricità statica | Liscio: la carica ora sta nella coda |
| **Racconto** | Il cucciolo si chiude nella coda per proteggersi | Gira con la coda alzata, carica a metà | Si siede verso il cielo e chiama il fulmine |

- **Stadio 3, la posa:** viene dalla posa "da adoratore del sole" del lemure vero, che si siede dritto con pancia e braccia aperte verso il sole per scaldarsi. Il nostro non prende il sole: prende il temporale.
- **Le tre sagome sono diverse tra loro** (palla, orizzontale con la coda in su, verticale a forma di Y) ma hanno in comune la coda ad anelli. A 64 px il cambio di stadio si vede subito.
- **Colori:** pelo grigio e bianco, maschera nera attorno agli occhi color ambra, come il lemure vero. Il giallo del Fulmine sta solo negli anelli accesi e nelle scintille. Corpo mai giallo, guance mai rosse, coda mai a zigzag, punta della coda tonda e non a forma di fulmine: sono i segni di Pikachu e Raichu.
- **Per le pose, più avanti:** i maschi veri hanno sui polsi una ghiandola con uno sperone, e nelle "sfide di puzza" strofinano la coda sui polsi e poi la sventolano contro il rivale. Da qui può venire la posa di lancio: strofina la coda sul polso (si carica come un palloncino sui capelli) e la sventola. Non va nei prompt, che devono restare corti.
- **Per la versione corrotta (spunti per lo shader):** anelli bruciati e spenti, coda sfilacciata, pelo strinato (le "scariche spente" di `AMBIENTAZIONE.md`).
- **Un'idea per il gioco, non decisa:** l'antenna dello stadio 3 si sposa con la reazione Temporale (Fulmine + Aria: fulmini che cadono nell'area). Il design non cambia.

**Stadio 1**

```text
baby lightning ring-tailed lemur, curled up in a ball, long tail with five thick black and white rings wrapped around its body, huge amber eyes in a black mask, grey and white fur, one small spark at the tail tip, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, zigzag tail, yellow fur, red cheeks --sref [LINK_STILE]
```

**Stadio 2** (riferimento: stadio 1)

```text
young lightning ring-tailed lemur, walking on all fours, long tail with five thick rings raised straight up, huge amber eyes in a black mask, grey and white fur standing up with static, the rings near the tail tip glowing yellow, same creature as the reference, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, zigzag tail, yellow fur, red cheeks --sref [LINK_STILE]
```

**Stadio 3** (riferimenti: stadio 1 e 2)

```text
adult lightning ring-tailed lemur, sitting upright with arms spread wide and chest out, long tail with five thick rings standing straight up, huge amber eyes in a black mask, grey and white fur, every tail ring glowing bright yellow, a round ball of sparks at the tail tip, small head, same creature as the references, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, zigzag tail, yellow fur, red cheeks --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** la coda ha anelli larghi e ben distinti? Allo stadio 2 sono accesi solo quelli verso la punta? (Midjourney non sa contare bene: se li accende tutti o nessuno, si corregge col ritocco.) Le tre sagome sono diverse? Ricorda Pikachu o Raichu?

### Prima prova (2026-12-01)

Generata da Davide con i prompt qui sopra e piaciuta: `art/concept/lemure_1.png`, `lemure_2.png`, `lemure_3.png`. Lo stadio 1 è uscito seduto sulla coda come su un salvagente, meglio dell'idea di partenza.

Passata dallo script (allora a 64 px con la palette):

- **Funziona:** la batteria si legge (spenta, scintilla in punta, tutta accesa) e a 64 px il giallo dello stadio 3 è la cosa più visibile; le tre sagome sono diverse (ciambella, quattro zampe con la coda a uncino, Y a braccia aperte); nessun segno di Pikachu.
- **Da ritoccare:** vedi la lista sotto.

### Ritocchi da fare

> **Dal 2026-12-01 gli sprite non passano più per la palette né per i 64 px** (decisione di Davide, vedi `DESIGN.md`): con i colori originali il lemure tiene gli occhi ambra e il grigio chiaro. Restano da fare i ritocchi 1, 3 (se la scintilla sparisce) e 4; il 2 è facoltativo.

Per un programma che modifica le immagini con una richiesta scritta (per esempio ChatGPT). Le richieste sono in inglese, che questi strumenti capiscono meglio. Una richiesta per volta, su un'immagine per volta; dopo ogni ritocco si ripassa l'immagine dallo script per vedere come viene a 64 px.

**Da mettere all'inizio di ogni richiesta** (questi strumenti tendono a ridisegnare tutta l'immagine):

```text
Edit this pixel art sprite. Change ONLY what I describe below. Keep everything else exactly the same: same pose, same proportions, same pixel size, same colors, same thick dark outline, same flat light grey background, no shadow, no new details.
```

1. **Stadio 3, la faccia (il più importante).** La faccia è diventata tutta nera: negli stadi 1 e 2 è bianca con la maschera nera attorno agli occhi, il segno del lemure. A 64 px gli occhi spariscono.

   ```text
   Change only the face: make it white and light grey with black patches around the eyes, like a ring-tailed lemur, and a small black nose. Keep the amber eyes and make them slightly bigger.
   ```

2. **Stadio 2, il pelo.** A 64 px testa e corpo grigio scuro diventano una macchia: resta solo la coda.

   ```text
   Change only the fur color of the head and body: make it light grey and white like a ring-tailed lemur, with a white face and black patches around the amber eyes. Keep the spiky static fur shape, the pose and the tail exactly the same.
   ```

3. **Stadio 2, la scintilla.** È troppo piccola e staccata dalla coda: lo script la toglie.

   ```text
   Make the yellow spark at the tip of the tail bigger: a bright yellow glow attached to the tail tip, covering the last white ring. Do not change anything else.
   ```

4. **Stadio 1, un segno del Fulmine.** Non c'è niente di giallo: a 64 px nulla dice che è di Fulmine.

   ```text
   Add one small bright yellow spark attached to the tip of the tail (the dark tuft on the left). Do not change anything else.
   ```

5. **Facoltativo, stadio 3.** La palla di scintille sta sopra la testa e sembra un cappello.

   ```text
   Move the ball of sparks at the tip of the tail a little higher and to the right, so it does not touch the head. Do not change anything else.
   ```

Non da ritoccare ora: gli occhi ambra spariscono a 64 px in tutti e tre (troppo piccoli per la riduzione, come nelle prime prove). Il ritocco 1 li ingrandisce un po' allo stadio 3; se serve, si sistema poi nello sprite a mano.

**Cosa controllare dopo ogni ritocco:** lo stile è rimasto lo stesso (pixel della stessa grandezza, stesso contorno)? Il resto dell'immagine è rimasto uguale? Se lo strumento ha ridisegnato tutto, si scarta e si riprova con una richiesta più corta.

## 7. Metallo — Tartaruga alligatore cyborg (quinta linea, fatta)

**Stadio 3 ridisegnato (approvato da Davide il 2026-12-28, vale questo):** muso più lungo con la bocca spalancata, esca bianca, placche rialzate sul guscio, coda a segmenti che si alza con un aculeo in punta. È nel gioco, col suo scheletro, dal 2026-12-29. Originale in `art/concept/bozze/restyling/`. Dove il testo sotto descrive il terzo stadio di prima, vale questa riga.

### L'idea: una tartaruga che diventa macchina

Deciso da Davide il 2026-12-01, al posto dell'istrice-calamita (scartato). La **tartaruga alligatore** esiste: ha il guscio con tre file di grosse placche a punta, un becco a uncino che morde fortissimo, e sulla lingua un'appendice a forma di verme che fa muovere a bocca aperta per attirare i pesci (la usano soprattutto le giovani). La nostra **diventa un cyborg**: stadio dopo stadio il metallo sostituisce pezzi del corpo.

**Cosa la fa mostro:** mezza animale e mezza macchina. Allo stadio 3 anche l'esca sulla lingua è di metallo, con una luce.

| | Stadio 1 (piccola) | Stadio 2 (media) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Tonda e piccola, seduta | **Lunga e bassa**, con pinne alte sulla schiena e una coda lunga | **Enorme cupola** di punte, bocca spalancata |
| **Guscio** | Il suo, a punte, con una placca d'acciaio imbullonata | Le tre file di placche diventano **pinne d'acciaio alte** | Una cupola d'acciaio rivettata con tre file di punte enormi |
| **Testa** | Sua: becco a uncino, occhi grandi, esca a verme sulla lingua | **Dentro un elmo d'acciaio con un solo grande occhio meccanico** a luce bianca; becco d'acciaio | Mascella d'acciaio a tagliola, spalancata; due occhi meccanici; l'esca è una luce di metallo appesa a un cavo |
| **Coda e zampe** | Coda corta, zampe sue | **Coda lunga a segmenti d'acciaio** | Pistoni d'acciaio sulle zampe |
| **Racconto** | Il primo bullone | La macchina prende la testa | Tutta macchina, tranne la forma |

- **Postura in una direzione sola:** sempre a terra, a quattro zampe; cresce in peso e in metallo.
- **Ogni stadio cambia la sagoma** (corretto il 2026-12-01: nella prima versione tra stadio 1 e 2 cambiava troppo poco): tonda, poi lunga e bassa con le pinne, poi una cupola enorme. E cresce di grandezza: 70%, 100%, 140%.
- **Colori:** pelle grigio scuro e acciaio grigio (il Metallo); **le luci sono bianche**. Niente rosso (Fuoco: niente occhio rosso da robot), niente blu (Acqua), niente giallo (Fulmine), niente viola né rosa: l'esca vera è rosa, la nostra è grigia e poi di metallo.
- **Somiglianze da controllare, alte:** **Chewtle e Drednaw** (Pokémon basati proprio sulla tartaruga azzannatrice: per questo niente corno sulla testa); Blastoise (tartaruga coi cannoni: per questo niente cannoni); Tirtouga e Carracosta; Torterra.
- **Per le pose, più avanti:** da ferma sta immobile a bocca aperta e muove l'esca, come quella vera; il lancio è la tagliola che scatta.
- **Per la versione corrotta (spunti per lo shader):** la macchina guasta e arrugginita, placche staccate che lasciano vedere la carne sotto, l'esca che si muove da sola (ruggine e lamiera piegata di `AMBIENTAZIONE.md`).

**Stadio 1** (senza riferimenti)

```text
baby metal alligator snapping turtle monster, small round dark grey turtle with a spiky ridged shell, hooked beak, big round eyes, one shiny steel plate bolted on its shell, mouth open with a small grey worm-shaped lure on its tongue, short tail, oversized head, sitting, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, cannons, horn, red, blue, yellow, purple, pink --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young cyborg alligator snapping turtle monster, long low body, its head is inside a steel helmet with one big round mechanical eye glowing white, the three ridges of its shell are now tall steel fins, a long segmented steel tail, hooked steel beak, walking on all fours, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, cannons, horn, red, blue, yellow, purple, pink --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult cyborg alligator snapping turtle monster, massive and heavy, its whole shell is a riveted steel dome with three rows of huge steel spikes, a giant steel trap jaw wide open, a metal lure with a white light hanging from its mouth on a cable, thick steel pistons on its legs, two white mechanical eyes, fierce, standing on all fours, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, cannons, horn, red, blue, yellow, purple, pink --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** il metallo cresce da uno stadio all'altro (un bullone, metà, tutto)? Si capisce che è una tartaruga alligatore (guscio a punte, becco a uncino)? Ricorda Drednaw? Le luci sono bianche, non rosse?

### Forme scelte (2026-12-01)

Generate da Davide e scelte: `art/concept/tartaruga_cyborg_1.png`, `tartaruga_cyborg_2.png`, `tartaruga_cyborg_3.png`; sprite in `art/sprites/`. In `_linee.png`, alla loro grandezza, la crescita si legge: piccola, media con le pinne alte, grande con la tagliola spalancata e l'esca-luce.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Troppo scura.** Grigio quasi nero su fondo scuro: nel gioco la salva il contorno colorato degli alleati, ma a schermo si perde.

   ```text
   Change only the colors: make the skin medium grey and the steel parts light silver grey with white highlights, much lighter than now. Do not change anything else.
   ```

2. **Colori di altri elementi allo stadio 3:** bocca rosso acceso (Fuoco) e artigli gialli (Fulmine).

   ```text
   Change only the inside of the mouth to dark grey and the claws to light grey. Do not change anything else.
   ```

3. **Stadio 1 già cyborg:** ha già l'occhio meccanico e il guscio rivettato, così tra stadio 1 e 2 cambia poco. Facoltativo: rigenerarlo con un solo bullone e gli occhi veri.


## 8. Corruzione — Tasso degli occhi (ottava linea, fatta)

### L'idea: sulla striscia del muso si aprono occhi

Deciso da Davide il 2026-12-02: un tasso (al posto del tarsio), con gli occhi in più come cosa che cresce. Il tasso vero ha il muso bianco con due strisce nere, diverse da tasso a tasso, e vive in tane che passano da una generazione all'altra, alcune abitate da secoli. Il nostro ha **la striscia del muso rosa acceso**, il colore della Corruzione, e **su quella striscia si aprono occhi**: prima uno sulla fronte, poi altri lungo la schiena, finché la striscia corre dal naso alla coda piena di occhi aperti. Come se ogni occhio fosse uno degli antenati della tana che guarda.

**Cosa lo fa mostro:** gli occhi in più. Carino ma inquietante (`AMBIENTAZIONE.md`).

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un cucciolo tondo e paffuto | Un tasso tozzo a quattro zampe | **Un tasso vero, grande e pesante, in piedi sulle zampe dietro**: testa a cuneo col muso lungo, **bocca mostruosa spalancata** piena di denti, artigli alzati, zampe e pancia nere |
| **Striscia rosa** | Sul muso | Dal naso lungo la testa e la schiena | Sul muso |
| **Occhi in più** | Uno sulla fronte, **chiuso** | Quello della fronte **aperto**, più due piccoli sulla schiena | Quello della fronte e **altri due lungo le strisce del muso**: niente occhi sulla schiena |
| **Artigli** | Zampette corte | Grandi, da scavo | Enormi |
| **Racconto** | Ha qualcosa sulla fronte | L'occhio si apre, e non è il solo | Un vecchio tasso che guarda con troppi occhi |

- **Postura in una direzione sola:** cucciolo, poi a quattro zampe, poi **in piedi** allo stadio 3 (da Davide, 2026-12-02): si alza e non torna giù.
- **Ogni stadio cambia la sagoma** e più pezzi insieme: striscia, occhi, artigli.
- **Colori:** pelo grigio scuro e nero, striscia e iridi degli occhi in più **rosa acceso**. **Niente viola né lilla** (l'orda) e niente strisce bianche, che con il rosa farebbero confusione. Gli alleati di Corruzione hanno anche il contorno colorato del gioco.
- **Somiglianze da controllare:** Zigzagoon, Linoone e Obstagoon di Galar (bianchi e neri a strisce, simili a tassi e procioni).
- **Per le pose, più avanti:** da fermo gli occhi sulla schiena sbattono uno dopo l'altro, come un'onda; il lancio è una zampata a terra mentre tutti gli occhi si spalancano.
- **Per la versione corrotta (spunti per lo shader):** gli occhi in più diventano troppi, storti, di grandezze diverse, alcuni chiusi e cuciti; il pelo cade a ciuffi.

**Stadio 1** (senza riferimenti)

```text
baby corruption badger monster, small chubby round badger cub, dark grey fur, a face with hot pink and black stripes, two big round dark eyes, a small closed third eye on its pink forehead stripe, short legs, cute but slightly unsettling, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, purple, lavender, blue, white stripes --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young corruption badger monster, stocky dark grey badger, a hot pink stripe running from its nose over its head and along its back, the third eye on its forehead wide open with a pink iris, two more small pink eyes open along the stripe on its back, big digging claws, walking on all fours, cute but unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, purple, lavender, blue, white stripes --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult corruption badger monster, big heavy European badger standing upright on its hind legs, wedge-shaped head with a long snout, a huge monstrous mouth wide open with rows of sharp teeth, hot pink and black striped face, small round ears, grizzled grey fur, black legs and belly, huge front digging claws raised, a third pink eye open on its forehead and two more small pink eyes along the pink face stripes, fierce, cute but unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, purple, lavender, blue, white stripes, eyes on back, four legs --sref [LINK_STILE]
```

**Stadio 3 (da Davide, 2026-12-02):** più tasso, niente occhi sulla schiena (gli occhi in più stanno sulla faccia), in piedi sulle zampe dietro, con una bocca mostruosa spalancata.

**Cosa guardare nei risultati:** la striscia è rosa acceso, non bianca? Gli occhi in più crescono (uno chiuso, poi aperto, poi tre sulla faccia)? Sembra un tasso (tozzo, basso, artigli da scavo)? Niente viola?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/tasso_occhi_1.png`, `tasso_occhi_2.png`, `tasso_occhi_3.png`; sprite in `art/sprites/`. Allo stadio 2 gli occhi in più sono venuti sulla faccia (quattro, sulle strisce), non sulla schiena: va bene così, gli occhi crescono solo sulla faccia. Lo stadio 3 è in piedi con la bocca spalancata.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Stadi 2 e 3: le strisce sono rosso e gli occhi arancio**, colori del Fuoco. Il rosa acceso della Corruzione c'è solo nello stadio 1.

   ```text
   Change only the colors of the face stripes and of the extra eyes: make them hot pink, like bubblegum pink, not red and not orange. Do not change anything else.
   ```

2. **Troppo scuro sul fondo scuro** (pelo quasi nero, stadi 1 e 3): nel gioco aiuta il contorno colorato degli alleati.

   ```text
   Change only the dark fur: make it dark grey instead of black. Do not change anything else.
   ```



### Stile degli stadi 2 e 3 (Davide, 2026-12-26)

Davide: "mi piacciono molto ma li sento distanti dallo stile di gioco". Rispetto allo stadio 1 hanno il contorno più sottile, più sfumature e fiamme più dettagliate. Provata la riduzione a quadretti automatica (`pixelate`, 90-120 celle): rovina faccia e maschera, scartata. Corretto solo il pelo grigio-azzurro dello stadio 3, portato al crema. **Da rifare in Midjourney:** ogni stadio con la sua immagine attuale come riferimento (così resta il disegno) e **lo stadio 1 come `--sref`** (così prende il suo stile). I prompt sono quelli di sopra, con in più *chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors* e, nei `--no`, *fine details, soft shading, painterly, thin outline*.


**Rifatti (2026-12-26):** Davide ha generato i nuovi stadi 2 e 3 nello stile dello stadio 1 (quadretti grossi, contorno spesso, pochi colori), sostituiti a `furetto_mascherato_2..3`. Correzioni: ombre grigio-azzurre del pelo crema portate al beige caldo. **Da sapere:** lo stadio 2 nuovo ha quasi la stessa sagoma dello stadio 1 (stessa posa, stesse proporzioni; cambiano il ciuffo e la coda di fuoco); quello di prima era molto più lungo. Da decidere con Davide se rifarlo più lungo, con lo stadio 2 vecchio come riferimento e lo stadio 1 come `--sref`.


**Stadio 2 lungo (Davide, 2026-12-26):** si rifà lo stadio 2 col corpo lungo di prima, nello stile nuovo. Riferimento: **lo stadio 2 vecchio** (quello lungo, nella storia di git e su Midjourney), per la sagoma; `--sref`: **lo stadio 1**, per lo stile. Restano (regola 14) il ciuffo di fuoco, la maschera di fuoco, il petto crema, il pelo rosso scuro, le zampe marrone scuro, metà coda in fiamme.

```text
young fire ferret monster, very long stretched slim ferret body three times longer than it is tall, low to the ground, only four short legs, dark red fur with a cream chest and dark brown legs, a wild tuft of fire on its head, a mask of fire around its big eyes, the back half of its long tail on fire, alert, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, wings, yellow body, blue, purple, pink, grey, extra legs, six legs, short body, sitting, fine details, soft shading, painterly, thin outline --sref [LINK_FURETTO_1]
```


**Prima prova dello stadio 2 lungo (Davide, 2026-12-26):** "viene solo stupido". Lungo e nello stile giusto, ma rigido e senza carattere: occhi enormi tondi e vuoti dentro la maschera, bocca molle, posa dritta da statuina. Il furetto è un **duellista** (`MOSTRI.md`: scatti, Riposte, Flèche): serve uno sguardo furbo e una posa pronta a scattare. Dalle impostazioni visibili su Midjourney: **chaos 20** acceso e un profilo "Monsters" (personalizzazione): vanno spenti, come scritto in "Prima di generare". Riferimento consigliato: lo **stadio 2 vecchio** lungo come immagine, lo stadio 1 solo come `--sref` (se lo stadio 1 è anche l'immagine di riferimento, ricopia la sua faccia da cucciolo).

**Stadio 2 lungo, con carattere**

```text
young fire ferret monster, sleek very long slim body three times longer than it is tall, crouched low and ready to dash with one front paw lifted and head pushed forward, sharp narrowed confident eyes inside a mask of fire, a sly smirk, a wild tuft of fire on its head, dark red fur with a cream chest and dark brown legs, the back half of its long tail on fire streaming behind, only four short legs, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, wings, yellow body, blue, purple, pink, grey, extra legs, short body, sitting, standing stiff, round goggle eyes, blank stare, open mouth, derpy, goofy, fine details, soft shading, painterly, thin outline --sref [LINK_FURETTO_1]
```


**Stadio 2 lungo scelto (2026-12-26):** generato da Davide col prompt "con carattere": lungo e basso, acquattato con una zampa alzata, occhi stretti dentro la maschera, coda in fiamme tesa dietro. Sostituito a `furetto_mascherato_2`, con la stessa correzione delle ombre (beige caldo).


### Lo stadio 2 rifatto (Davide, 2026-12-26)

**Perché.** Davide: "rifacciamo il secondo stadio del lemure". Guardato accanto agli altri due: stile diverso (pelo fine e rumoroso, grigio-blu scuro, mentre lo stadio 1 è a quadretti grossi, grigio chiaro e bianco), più piccolo e senza carattere, la coda accesa appena.

**Cosa si rifà:** la stessa posa (a quattro zampe, coda alzata dritta), nello **stile dello stadio 1**. **Si aggiunge, non si toglie** (regola 14): occhi ambra enormi nella maschera nera, il collare di pelo bianco, pelo grigio chiaro e bianco, la coda grossa a cinque anelli neri e bianchi, la scintilla in punta; in più il pelo ritto per l'elettricità statica e gli anelli verso la punta accesi di giallo.

**Come si genera:** con lo stadio 2 attuale come riferimento (la posa) e **lo stadio 1 come `--sref`** (lo stile), come il furetto.

**Stadio 2, rifatto** (riferimento: lo stadio 2 attuale; `--sref`: lo stadio 1 del lemure)

```text
young lightning ring-tailed lemur monster, walking on all fours with its long thick tail raised straight up, five thick black and white tail rings with the two rings near the tip glowing bright yellow, a spark at the tail tip, huge amber eyes in a black mask, a fluffy white ruff around its face, light grey and white fur standing up with static, curious lively expression, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, zigzag tail, yellow fur, red cheeks, dark fur, blue, purple, fine details, soft shading, painterly, thin outline --sref [LINK_LEMURE_1]
```


### Lo stadio 3 rifatto (Davide, 2026-12-26)

**Perché.** Davide: "il corpo principale è identico al secondo stadio e non va bene". Negli sprite lo stadio 3 è l'uccellino dello stadio 2 con le ali in più e un vortice sotto: il corpo non cambia.

**Cosa cambia:** **il corpo stesso diventa vento**: dal petto in giù l'uccello si scioglie in un grande tornado che gira e finisce a punta (l'idea della linea era già "il corpo finisce in un vortice", ma il vortice era venuto piccolo e staccato). Petto più grande e gonfio, una cresta alta di piume. Da nero: una testa col becco a lancia sopra un tornado, con le sei ali aperte a ventaglio: niente più sagoma da uccellino.

- **Si aggiunge, non si toglie** (regola 14): azzurrino e bianco, occhi scuri grandi, becco ad ago diventato lancia, le ali (ora sei), le code a ricciolo dello stadio 2 che diventano i giri del tornado.
- **Come si genera:** senza riferimenti (il corpo deve cambiare).

**Stadio 3, rifatto** (senza riferimenti)

```text
adult air hummingbird monster, its whole body from the chest down turns into a big swirling tornado of wind that tapers to a point, a large puffed pale sky-blue and white chest, a tall crest of feathers on its head, a huge lance beak longer than its body, big fierce dark eyes, six long wings fanned out in a circle behind it, curling wind streamers spiralling around the tornado, hovering in the air, pixel art monster sprite, thick dark outline, flat saturated colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, legs, feet, tail feathers, cloud, green, red, purple, pink --sref [LINK_STILE]
```


**Stadio 2 nuovo (2026-12-26):** generato da Davide nello stile dello stadio 1, al posto del vecchio `lemure_2`: a quattro zampe, coda alzata a cinque anelli con la punta accesa, collare bianco, pelo ritto con le scintille. Tolta la vecchia correzione del ritaglio.


**Stadio 3 nuovo (2026-12-26):** generato da Davide, al posto del vecchio `colibri_vortice_3`: petto gonfio, cresta alta, becco a lancia, sei ali a ventaglio e il corpo che dal petto in giù è un tornado. Il tornado è grigio chiaro senza contorno e il ritaglio normale lo toglieva insieme allo sfondo: usato il ritaglio per colore (`cut: mode color`, soglia 8). Tolta la vecchia correzione del viola.

---

# Secondo giro: mostri a doppio elemento

Deciso da Davide il 2026-12-02: altri 8 mostri, ognuno **con due elementi fin dall'inizio** (il primo è quello dell'attacco base, come dice `DESIGN.md`). Per ogni linea Claude propone 3 idee e Davide sceglie. **Fatti tutti e 8 il 2026-12-02** (lo stadio 3 del leone è da rigenerare). Valgono le regole del primo giro, tranne la 6 (qui gli elementi sono due) e la 11 (le versioni corrotte le fa lo shader).

### Le coppie (proposta di Claude; Davide è passato a usarle il 2026-12-02)

Scelte perché ogni elemento faccia da primo una volta e, contando la falena, compaia esattamente due volte negli 8 mostri nuovi; dove si può la coppia è una reazione del design (`DESIGN.md`, "Reazioni").

Nomi delle reazioni aggiornati il 2026-12-04 a quelli riscritti con Davide il 2026-12-03 (`DESIGN.md`, Reazioni): oggi tutte le coppie reagiscono.

| # | Coppia (primo / secondo) | Reazione del design | Spunto da cui partire (da verificare prima delle proposte) |
| --- | --- | --- | --- |
| 9 | Corruzione / Fuoco | Mutazione | La falena dell'uomo-falena (scelta) |
| 10 | Fuoco / Metallo | Fusione (era Arroventato) | Lo scarabeo cacciaincendi (scelta di Davide) |
| 11 | Acqua / Fulmine | Corrente (era Folgorazione) | Il barracuda-railgun (idea di Davide) |
| 12 | Terra / Aria | Tempesta di sabbia | La sfinge (scelta di Davide, al posto della ganga) |
| 13 | Natura / Corruzione | Escrescenza | Il coniglio dalla maschera (idea di Davide) |
| 14 | Aria / Natura | Polline | Il leone dente di leone (idea di Davide) |
| 15 | Fulmine / Terra | Folgorite | Il lombrico-folgorite (scelta di Davide) |
| 16 | Metallo / Acqua | Ruggine | Lo squalo martello-incudine (idea di Davide) |

## 9. Corruzione / Fuoco — Falena dell'uomo-falena (fatta)

### L'idea: dal bruco alla leggenda

Idea scelta da Davide: la falena-candela proposta per il Fuoco, ma con la Corruzione, ispirata alla leggenda del **Mothman** (l'uomo-falena): tra il 1966 e il 1967, a Point Pleasant in West Virginia, decine di persone dissero di aver visto una creatura alta, umanoide, con grandi ali e occhi rossi che brillavano. **Eccezione voluta da Davide** alla regola "niente folklore" di `AMBIENTAZIONE.md`: è una leggenda moderna, e dà l'evoluzione umanoide.

Le falene vere passano per tre forme (bruco, crisalide, adulto), e volano verso le luci. La nostra **è la luce**: porta una fiamma (il Fuoco), e ha gli occhi rosa che brillano nel buio (la Corruzione, al posto degli occhi rossi della leggenda).

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un bruco paffuto che striscia | **Un bozzolo chiuso**, dritto, appoggiato a terra | **Umanoide**, alto e sottile, con grandi ali aperte |
| **Fuoco** | Una fiammella di candela sulla testa | Fiammelle in cima al bozzolo, come lo stoppino di una candela | Ali di fuoco aperte, con un grande occhio finto su ognuna |
| **Corruzione** | Due grandi occhi rosa che brillano, puntini rosa sul corpo | **I due occhi rosa guardano fuori da una crepa** del bozzolo | Due enormi occhi rosa e nient'altro in faccia |
| **Racconto** | Una lucina nel buio | Si chiude nel bozzolo, ma guarda | La leggenda: un'ombra alta con gli occhi accesi |

- **Postura in una direzione sola:** striscia, poi sta dritto nel bozzolo, poi esce in piedi da umanoide.
- **Stadio 2 nel bozzolo** (da Davide, 2026-12-02: la crisalide mezza schiusa "viene male"): bozzolo chiuso, ma sveglio, con gli occhi che guardano fuori da una crepa; si anima con il bozzolo che oscilla, gli occhi che si muovono e le fiammelle in cima.
- **Colori:** corpo scuro; **rosa acceso** per occhi e puntini (Corruzione), **arancio e rosso** per le fiamme (Fuoco). Rosa e rosso sono vicini: il rosa va tenuto rosa caramella, le fiamme arancio. Niente viola (orda), blu, verde.
- **Nei prompt niente nome "Mothman"**: porterebbe verso il film del 2002 e le immagini già esistenti; si descrive la creatura.
- **Somiglianze da controllare, alte:** Volcarona e Larvesta (falena e bruco di fuoco), Frosmoth, Venomoth e Dustox (falene).
- **Per le pose, più avanti:** da fermo le ali di fuoco si aprono e chiudono piano; il lancio è un colpo d'ali che getta fiamme.

**Stadio 1** (senza riferimenti)

```text
baby corruption fire moth monster, a small plump dark caterpillar, a little candle flame burning on top of its head, two big glowing hot pink eyes, tiny hot pink spots along its body, crawling, cute but slightly unsettling, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, purple, lavender, blue, green --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young corruption fire moth monster, a closed upright cocoon of dark silk standing on the ground, two big glowing hot pink eyes peering out through a crack in the cocoon, small orange flames flickering on top of the cocoon like a candle wick, eerie, cute but unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, purple, lavender, blue, green, arms, legs, wings --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult corruption fire moth monster, a tall slim dark humanoid moth man standing upright, two huge glowing hot pink eyes and no other face, big feathery antennae, large moth wings made of orange and red fire spread wide, each wing with a big eye-shaped spot, a fluffy collar of dark fur, long thin arms, eerie, cute but unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, purple, lavender, blue, green --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** bruco, bozzolo con gli occhi, umanoide? Gli occhi rosa ci sono in tutti e tre? Rosa e fiamme si distinguono? Ricorda Volcarona?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/falena_1.png`, `falena_2.png`, `falena_3.png`; sprite in `art/sprites/`. Bruco con la candela, bozzolo con gli occhi, umanoide con le ali di fuoco: la crescita si legge anche alla grandezza del gioco.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Stadi 1 e 2 quasi neri** sul fondo scuro: si vedono solo occhi e fiamma.

   ```text
   Change only the dark body color: make it dark grey-brown, a bit lighter, so the shape reads on a dark background. Do not change anything else.
   ```

2. **Stadio 3: il bianco degli occhi finti sulle ali tira al lilla** (il viola dell'orda).

   ```text
   Change only the white parts of the eye spots on the wings: make them warm cream, with no lilac or purple. Do not change anything else.
   ```


---

## 12. Terra / Aria — Sfinge (fatta)

### L'idea: una statua del deserto che il vento ha svegliato

Deciso da Davide il 2026-12-02, al posto della ganga delle tempeste (scartata). **Eccezione voluta da Davide** alla regola "niente folklore" di `AMBIENTAZIONE.md`, come la falena.

La sfinge è un leone con la testa di un re (in Egitto) o con le ali (in Grecia). La Grande Sfinge di Giza è scolpita direttamente nella roccia calcarea, e il vento e la sabbia l'hanno consumata per millenni. La nostra è **un leone di arenaria vivo** (la Terra) a cui il vento (l'Aria) ha scavato buchi nel corpo e ha dato le ali.

**Cosa la fa mostro:** un corpo di pietra consumato dal vento, con buchi da cui esce sabbia, e ali fatte di vento e piume.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | **Un blocco di arenaria grezzo, non finito**: solo la testa da cucciolo di leone scolpita davanti, due zampette appena abbozzate | Seduto nella posa della sfinge, zampe davanti | In piedi, grande, ali aperte larghissime |
| **Terra** | Arenaria grezza, segni dello scalpello e crepe | Arenaria, la sabbia che vola via dal corpo | Arenaria con buchi scavati dal vento, da cui esce sabbia |
| **Aria** | Solo gli occhi azzurrini: niente ali | Ali di piume azzurrine, chiuse | Ali enormi di vento e piume azzurrine, aperte |
| **Copricapo** | Nessuno | A strisce ocra e marroni | A strisce ocra e marroni |
| **Racconto** | Una statua appena cominciata, che apre gli occhi | La statua si siede e guarda | La statua si alza e il vento la porta |

- **Postura in una direzione sola:** blocco di pietra, poi statua seduta, poi in piedi con le ali aperte.
- **Stadio 1 come blocco grezzo** (da Davide, 2026-12-02: nella prima versione stadio 1 e 2 uscivano identici). Cresce come una statua: cominciata, finita, svegliata dal vento.
- **Muso da leone, non da uomo:** la sfinge egizia ha una faccia umana, ma una faccia umana su un mostro carino è difficile (e il "carino" si perde). Se la vuoi umana, si cambia.
- **Colori:** arenaria ocra e marrone (Terra), azzurrino per occhi e ali (Aria). **Il copricapo egizio vero è a strisce oro e blu: qui è ocra e marrone**, perché il blu è dell'Acqua. Niente oro, viola, rosa, verde, rosso; niente piramidi.
- **Somiglianze da controllare:** Sigilyph, Yamask e Cofagrigus (Pokémon egizi), Litleo e Pyroar (leoni), Hippowdon (deserto).
- **Per le pose, più avanti:** da ferma la sabbia esce a sbuffi dai buchi del corpo; il lancio è un colpo d'ali che solleva una tempesta di sabbia.

**Stadio 1** (senza riferimenti)

```text
baby earth air sphinx monster, a small rough unfinished block of sandstone with only a cute lion cub head carved on its front, two little stone paws barely sticking out, big round pale sky-blue eyes, chisel marks and cracks all over, sitting on the ground, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, human face, wings, headdress, gold, blue stripes, pyramid, purple, pink, green, red --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young earth air sphinx monster, sandstone lion sitting upright in a sphinx pose with its front paws forward, striped ochre and brown headdress, pale sky-blue eyes, folded wings of pale sky-blue feathers, sand blowing off its stone body in the wind, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, human face, gold, blue stripes, pyramid, purple, pink, green, red --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult earth air sphinx monster, large majestic sandstone lion standing tall, striped ochre and brown headdress, fierce glowing pale sky-blue eyes, huge wings of swirling pale sky-blue wind and feathers spread wide, wind-worn hollows in its stone body with sand streaming out of them, small head, large body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, human face, gold, blue stripes, pyramid, purple, pink, green, red --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** sembra di pietra viva, con i buchi del vento? Il copricapo è a strisce ocra, non oro e blu? Accucciata, seduta, in piedi? Le ali crescono?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/sfinge_1.png`, `sfinge_2.png`, `sfinge_3.png`; sprite in `art/sprites/`. Blocco di pietra con la testa da cucciolo, cucciolo di sfinge col copricapo e le alette, sfinge grande con le ali di vento.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Stadio 1: zampe e ombre blu** (il colore dell'Acqua).

   ```text
   Change only the blue parts on the paws and the shadows: make them warm brown and ochre, with no blue. Do not change anything else.
   ```

2. **Copricapo arancio acceso** negli stadi 2 e 3: tira al Fuoco. Facoltativo.

   ```text
   Change only the orange stripes of the headdress: make them sandy ochre, less saturated. Do not change anything else.
   ```

3. **Stadio 3: le ali sembrano nuvole grigio-verdi** (rischio Altaria). Facoltativo: piume azzurrine più nette.


---

## 11. Acqua / Fulmine — Barracuda-railgun (fatta)

### L'idea: un pesce che è un'arma elettrica

Idea di Davide (2026-12-02), al posto delle tre proposte (ornitorinco, anguilla, torpedine): un pesce unito a un'arma elettrica, "un barracuda-railgun". Il barracuda vero ha il corpo lungo come un siluro e i denti a zanna, e caccia stando fermo e poi scattando di colpo. Il nostro **scatta come un proiettile sparato**:

- lungo il corpo ha **anelli elettrici** come le bobine di un fucile di Gauss (le bobine si accendono una dopo l'altra e spingono il proiettile);
- allo stadio 3 **le mascelle sono due rotaie**, come in un railgun (la corrente corre su due rotaie parallele e spara quello che c'è in mezzo), e tra le rotaie si carica una palla d'acqua e fulmine.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un pesciolino tondo e paffuto | Lungo e sottile, un siluro orizzontale | Lunghissimo, con le mascelle allungate in due rotaie dritte |
| **Acqua** | Corpo blu argentato | Corpo blu argentato | Una palla d'acqua carica tra le rotaie |
| **Fulmine** | Due anelli gialli accesi | Una fila di anelli gialli dalla testa alla coda, scintille tra uno e l'altro | Anelli accesi e rotaie piene di scariche gialle |
| **Racconto** | Ha appena due bobine | Una canna di fucile che nuota | Il colpo è carico |

- **Sempre in aria, senza zampe**, come la medusa: è un pesce. Cresce in lunghezza.
- **Colori:** blu argentato (l'Acqua, primo elemento), giallo per anelli e scariche (il Fulmine). **Niente rame e arancio** delle bobine vere (tirano al Fuoco), niente viola, rosa, rosso.
- **Somiglianze da controllare, alte:** **Arrokuda e Barraskewda** sono barracuda Pokémon; quello che ci distingue sono gli anelli e le rotaie. Poi Eelektross (anguilla elettrica) e Sharpedo.
- **Per il gioco, un'idea non decisa:** l'attacco base potrebbe essere un colpo dritto che attraversa una fila di nemici, come un railgun.
- **Per le pose, più avanti:** da fermo gli anelli si accendono uno dopo l'altro dalla coda alla testa; il lancio è il colpo che parte dalle rotaie.
- **Alternativa che aveva proposto Davide:** anguilla elettrica unita a una bobina di Tesla. Resta come idea se il barracuda non convince.

**Stadio 1** (senza riferimenti)

```text
baby water lightning barracuda monster, small chubby round silvery blue fish, big round eyes, tiny pointed teeth, two glowing yellow electric rings around its body, small sparks, floating in the air, no legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, legs, copper, orange, purple, pink, red --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young water lightning barracuda monster, long slim torpedo-shaped silvery blue fish, sharp fang-like teeth, a row of glowing yellow electric coil rings all along its body from head to tail, crackling sparks between the rings, fierce eyes, floating in the air horizontally, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, legs, copper, orange, purple, pink, red --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult water lightning barracuda monster, large long silvery blue fish, its upper and lower jaws stretched forward into two long straight parallel rails crackling with yellow electricity, a glowing ball of water and lightning charged between the rails at the tip, glowing yellow coil rings along its body, fierce, floating in the air, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, legs, copper, orange, purple, pink, red --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** gli anelli gialli si contano (due, una fila, una fila con le rotaie)? Allo stadio 3 le mascelle sono due rotaie dritte? Niente rame? Ricorda Barraskewda?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/barracuda_1.png`, `barracuda_2.png`, `barracuda_3.png`; sprite in `art/sprites/`. Un anello, una fila di anelli, le rotaie con la palla carica: la crescita si legge.

Da sapere e da ritoccare:

1. **Pesci lunghi in un riquadro quadrato:** stadi 2 e 3 sono lunghi e sottili, quindi nello sprite quadrato occupano poca altezza e a schermo sembrano più piccoli del cucciolo tondo. Quando entreranno nel gioco, la loro grandezza (`sprite_size`) va alzata un po' rispetto agli altri.
2. **Stadio 2: anelli color rame e oro scuro,** non gialli accesi: tirano al Fuoco e alla Terra.

   ```text
   Change only the rings around the body: make them bright glowing yellow with small sparks, not copper or dark gold. Do not change anything else.
   ```

### Lo stadio 3 rifatto (Davide, 2026-12-26)

**Perché.** Lo stadio 3 è lo stadio 2 con le rotaie: lo stesso siluro dritto, solo più lungo. Da nero la sagoma è la stessa linea orizzontale (regola 9).

**Cosa cambia (scelto da Davide): la posa curva.** Il corpo si piega **a S mentre carica il colpo**, con la coda arricciata dietro e le rotaie puntate avanti: il barracuda vero aspetta fermo e poi scatta, e questa è la carica prima dello scatto. Da nero non è più una linea dritta, e in più riempie meglio il riquadro quadrato (il problema dei pesci lunghi, punto 1 qui sopra).

- **Si aggiunge, non si toglie** (regola 14): restano corpo blu argentato, mascelle a rotaie con le scariche, palla d'acqua e fulmine tra le rotaie, anelli gialli lungo il corpo con le scintille, denti a zanna, sempre in aria e senza zampe.
- **Niente serpente o anguilla** nei `--no`: con la curva Midjourney potrebbe farne un'anguilla.
- **Come si genera:** senza riferimenti (la posa deve cambiare); `--sref`: lo stadio 2 del barracuda.

**Stadio 3, rifatto** (senza riferimenti; `--sref`: lo stadio 2 del barracuda)

```text
adult water lightning barracuda monster, large long silvery blue fish, its body arched in a deep S-shaped curve with the tail curled up behind, ready to strike, its upper and lower jaws stretched forward into two long straight parallel rails crackling with yellow electricity, a glowing ball of water and lightning charged between the rails at the tip, sharp fang-like teeth, glowing yellow coil rings all along its curved body with crackling sparks between the rings, fierce eyes, floating in the air, no legs, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, legs, copper, orange, purple, pink, red, straight body, snake, eel, fine details, soft shading, painterly, thin outline --sref [LINK_BARRACUDA_2]
```

**Cosa guardare:** il corpo è piegato a S (non dritto)? Le rotaie restano dritte e puntate avanti, con la palla carica in punta? Sembra ancora un pesce, non un'anguilla? Gli anelli seguono la curva?

**Stadio 3 nuovo (2026-12-26):** generato da Davide, al posto del vecchio `barracuda_3`. Il corpo è piegato a S, testa lunga con la bocca piena di denti e una luce carica dentro, pinne appuntite, una fila di anelli gialli lungo il corpo. Da nero non è più una linea dritta. **Rispetto al prompt:** le mascelle non sono due rotaie dritte e la palla carica sta in bocca, non fra le rotaie; gli anelli sono piccoli cerchi sulla pelle, non bobine attorno al corpo; ricorda un po' un drago marino. Il ventre era beige (tira alla Terra): lo script lo gira sul grigio-azzurro argentato. Grandezza normale.

---

## 10. Fuoco / Metallo — Scarabeo cacciaincendi (fatta)

### L'idea: lo scarabeo che corre verso il fuoco

Scelto da Davide tra tre proposte (lumaca vulcanica, scarabeo cacciaincendi, nibbio incendiario). Lo **scarabeo dei fuochi** (*Melanophila*) esiste: ha sensori che sentono il calore degli incendi a chilometri di distanza (uno studio del 1998 stimava 12 km per un incendio di 10 ettari), perché le sue larve crescono solo nel legno appena bruciato. Fa parte della famiglia chiamata degli "scarabei metallici", per la corazza lucida. Il nostro **corre verso il fuoco e se lo tiene dentro**: la corazza di metallo diventa rovente, poi si apre e dalla schiena sboccia un fiore di fuoco.

Era la reazione **Arroventato** (Fuoco + Metallo) fatta mostro. Dal 2026-12-03 Fuoco + Metallo fa **Fusione** (i nemici vicini restano saldati fra loro), che col disegno non c'entra più: il metallo che si scalda resta l'idea dello scarabeo, non della reazione.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Tondo e piccolo, a terra | Più alto sulle sei zampe, corazzato | Largo: le elitre (le ali dure) **alzate e aperte di lato** come uno scarabeo che sta per volare, le ali sottili spiegate dietro |
| **Metallo** | Guscio d'acciaio scuro lucido | Armatura d'acciaio | Armatura con giunture di metallo fuso |
| **Fuoco** | Due macchie arancio sui fianchi: i sensori del calore | Bordi della corazza roventi, sensori accesi | **Una fiamma a forma di giglio** che sboccia dalla schiena, ali di metallo arroventato |
| **Racconto** | Sente un incendio lontano | Ci corre dentro e si scalda | Dopo l'incendio, fiorisce |

- **Postura in una direzione sola:** a terra, poi alto sulle zampe, poi con le ali aperte.
- **Stadio 3 (da Davide, 2026-12-02):** nella prima versione le ali si aprivano davanti come due ante (colpa della frase "come porte di una fornace": regola 3); ora si alzano e si aprono di lato come in uno scarabeo vero. E la fiamma ha una forma: un **giglio**, scelto da Claude tra giglio e teschio perché il giglio di fuoco vero (*Cyrtanthus ventricosus*) fiorisce solo dopo gli incendi, spinto dal fumo, a volte 8 giorni dopo; il teschio avrebbe tirato verso la Corruzione.
- **Colori:** acciaio grigio scuro (il Metallo), arancio e rosso del metallo rovente (il Fuoco, primo elemento). **Niente verde** (i veri scarabei metallici sono spesso verdi iridescenti: è il colore della Natura), niente giallo, blu, viola, rosa.
- **Niente corno e niente pinze**, per stare lontano dagli scarabei Pokémon.
- **Somiglianze da controllare:** Heracross e Pinsir (corno, pinze), Scizor (insetto d'acciaio rosso), Volcarona (insetto di fuoco), Durant (formica d'acciaio), Sizzlipede e Centiskorch.
- **Per le pose, più avanti:** da fermo le macchie dei sensori pulsano; il lancio è la corazza che si apre e sputa calore.

**Stadio 1** (senza riferimenti)

```text
baby fire metal beetle monster, small round beetle with a polished dark steel shell, two glowing orange heat-sensor spots on its sides, two short feathery antennae, big round curious eyes, six tiny legs, standing on the ground, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, horn, pincers, green, blue, purple, pink, yellow --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young fire metal beetle monster, bigger armored beetle standing high on six legs, its steel shell glowing red-hot along the edges like heated metal, two bright orange heat-sensor spots on its sides, long antennae, sharp eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, horn, pincers, green, blue, purple, pink, yellow --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult fire metal beetle monster, large armored beetle, its hard steel wing covers lifted up and spread out to the sides like a beetle about to fly, thin glowing red-hot metal wings unfolded behind them, a big flame shaped like a lily flower blooming from its back between the wing covers, molten orange seams across its armor, fierce glowing eyes, standing on six strong legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, horn, pincers, green, blue, purple, pink, yellow, doors, skull --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** il metallo si scalda da uno stadio all'altro (scuro, bordi roventi, fiore di fuoco)? Allo stadio 3 le ali dure sono alzate di lato, non aperte davanti? Si vedono le due macchie dei sensori? Niente corno, niente pinze, niente verde? Ricorda Scizor o Heracross?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/scarabeo_1.png`, `scarabeo_2.png`, `scarabeo_3.png`; sprite in `art/sprites/`. Il metallo si scalda da uno stadio all'altro e allo stadio 3 le ali si aprono di lato.

Da sapere e da ritoccare:

1. **Stadi 2 e 3 con più di sei zampe:** sembrano ragni più che scarabei. Facoltativo da correggere.
2. **La fiamma dello stadio 3 non ha la forma del giglio:** è una fiamma normale. Facoltativo:

   ```text
   Change only the big flame on the back: shape it like an open lily flower made of fire, with six pointed petals. Do not change anything else.
   ```

3. **Molto scuro** sul fondo scuro (come la falena e la tartaruga): si leggono soprattutto le parti roventi.



### Lo stadio 3 rifatto (Davide, 2026-12-26)

**Perché.** Davide: "in pratica lo stadio 2 è uguale al 3". Guardando gli sprite: stesso corpo, stessa testa, stessa posa da ragno con più di sei zampe; lo stadio 3 aggiunge solo ali e fiamma. La regola 9 (ogni stadio cambia la sagoma) non è rispettata.

**Cosa si rifà:** lo **stadio 3, in volo**, come diceva già la tabella ("a terra, poi alto sulle zampe, poi con le ali aperte"). Da nero passa da un insetto in piedi a un insetto in volo con le elitre spalancate e il giglio di fuoco sopra: sagoma tutta diversa. Lo stadio 2 resta.

- **Si aggiunge, non si toglie** (regola 14): restano i sensori arancio sui fianchi, le antenne lunghe, i bordi roventi e il guscio d'acciaio scuro; in più ali, giglio di fuoco, giunture di metallo fuso.
- **Sei zampe, raccolte sotto il corpo** (correzione: negli sprite di prima erano più di sei e sembrava un ragno; nei `--no` *spider, many legs*).
- **Il giglio con sei petali a punta**, come diceva la scheda (la prima volta era venuta una fiamma normale).
- **Come si genera:** **senza riferimenti**: col riferimento dello stadio 2 Midjourney rifarebbe la stessa posa.

**Stadio 3, rifatto** (senza riferimenti)

```text
adult fire metal beetle monster flying in the air, its hard dark steel wing covers lifted up and spread wide to the sides, thin glowing red-hot metal wings beating behind them, a big flame shaped like an open lily flower with six pointed petals blooming from its back, two bright orange heat-sensor spots on its sides, glowing red-hot edges and molten orange seams across its armor, long antennae, fierce glowing eyes, exactly six legs tucked under its body, larger heavier body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, horn, pincers, green, blue, purple, pink, yellow, doors, skull, spider, many legs, standing on the ground --sref [LINK_STILE]
```

**Cosa guardare:** è in volo, con le elitre spalancate di lato (non aperte davanti come due ante)? Il giglio ha i petali a punta? Le zampe sono sei e raccolte? Si vedono ancora i sensori arancio e le antenne? Da nero è diverso dallo stadio 2?


**Stadio 3 nuovo (2026-12-26):** generato da Davide, al posto del vecchio `scarabeo_3`. Elitre spalancate di lato, ali di metallo rovente, un grande giglio di fuoco a petali appuntiti, sensori arancio e antenne: da nero è largo e diverso dallo stadio 2. **Le zampe sono ancora più di sei** e penzolano: non è proprio in volo. **Tenuto così da Davide** (2026-12-26), anche le zampe dello stadio 2. Grandezza 1,45.

### Lo stadio 2 rifatto (Davide, 2026-12-26)

**Perché.** Davide: "il salto da prima a terza è strano, serve qualcosa di mezzo". Lo stadio 1 è un cucciolo tondo con gli occhioni e le antenne piumose, lo stadio 2 uno scarabeo vero, alto e da ragno: non c'è un passaggio.

**Cosa cambia (scelto da Davide):** lo stadio 2 tiene le **proporzioni da cucciolo** (corpo tondo e pieno, occhi grandi, antenne piumose ma lunghe) e cresce: più alto sulle zampe, bordi roventi. In più le elitre si **socchiudono** dietro e da sotto spunta **un bocciolo di fiamma chiuso**: il seme del giglio di fuoco dello stadio 3 (regola 5). Così si legge la storia: cucciolo che sente il fuoco, giovane che se lo tiene dentro, adulto che fiorisce.

- **Si aggiunge, non si toglie** (regola 14): dal vecchio stadio 2 restano guscio d'acciaio scuro, bordi roventi, sensori arancio, antenne lunghe, alto sulle zampe; dallo stadio 1 occhi grandi e antenne piumose.
- **Sei zampe** (nei `--no` *spider, many legs*). Lo stadio 3 ne ha di più ed è stato tenuto così da Davide: se stona accanto al nuovo 2, si vede dopo.
- **Come si genera:** senza riferimenti (la posa da ragno va cambiata); `--sref`: lo stadio 1 dello scarabeo.

**Stadio 2, rifatto** (senza riferimenti; `--sref`: lo stadio 1 dello scarabeo)

```text
young fire metal beetle monster, bigger round chunky armored beetle standing high on six legs, its polished dark steel shell glowing red-hot along the edges like heated metal, two bright orange heat-sensor spots on its sides, long feathery antennae, big round eyes with a determined look, its hard wing covers slightly parted at the back with a small closed flame bud peeking out between them, still young and cute, exactly six legs, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, horn, pincers, green, blue, purple, pink, yellow, spider, many legs, open wings, flying, big flame, fine details, soft shading, painterly, thin outline --sref [LINK_SCARABEO_1]
```

**Cosa guardare:** è ancora tondo, con gli occhi grandi? Si vede il bocciolo di fiamma tra le elitre socchiuse (piccolo e chiuso, non già il giglio)? Sei zampe? Messo fra lo stadio 1 e il 3, fa da passaggio?

**Stadio 2 nuovo (2026-12-26):** generato da Davide, al posto del vecchio `scarabeo_2`. Guscio tondo d'acciaio scuro a cupola, antenne lunghe, sensori arancio, una crepa rovente, zampe con le punte rosso scuro, occhio socchiuso. Fa da passaggio fra il cucciolo tondo e lo scarabeo in volo. **Rispetto al prompt mancano** il bocciolo di fiamma fra le elitre e le antenne piumose. La crepa era gialla (colore del Fulmine): lo script la gira sull'arancio (`set_hue` 24). Grandezza normale.

---

## 13. Natura / Corruzione — Coniglio dalla maschera (fatta)

**Stadio 3 ridisegnato (approvato da Davide il 2026-12-28, vale questo):** maschera pallida di legno coi denti a zig-zag, rami fioriti come corna, orecchie di foglia, tre artigli per mano, coda di vertebre con un solo aculeo rosa. L'ombra a terra è tolta dallo script. Originale in `art/concept/bozze/restyling/`. Dove il testo sotto descrive il terzo stadio di prima, vale questa riga.

### L'idea: il coniglio carino che non si toglie più la maschera

Idea di Davide (2026-12-02): "qualcosa come il coniglio di *Donnie Darko*". Quel coniglio è un personaggio di un film, quindi **non si rifà**: niente maschera argentata, niente denti scoperti alla sua maniera, niente costume. Si prende **l'atmosfera**: un coniglietto carino che crescendo diventa alto, umanoide e inquietante, con una maschera e un sorriso storto.

La maschera è nostra: **di corteccia** (la Natura, primo elemento). Gli occhi che brillano dai buchi della maschera e la muffa sul pelo sono **rosa** (la Corruzione). Crescendo, dalle orecchie spuntano rametti, poi rami con fiori rosa.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un coniglietto tondo, seduto | Allampanato, **in piedi** sulle zampe dietro, un po' curvo | **Umanoide**, alto e sottile, braccia lunghissime |
| **Maschera di corteccia** | Piccola, due buchi tondi per gli occhi | Più grande, con un **sorriso storto inciso** | Grande, il sorriso pieno di denti di legno |
| **Natura** | Pelo verde-grigio di muschio, due germogli sulle orecchie | Rametti dalle orecchie, come piccole corna | Le orecchie sono rami con fiori |
| **Corruzione** | Occhi rosa dai buchi della maschera, artiglietti rosa | **Artigli rosa** affilati (niente macchie sul pelo) | Artigli rosa lunghi, fiori rosa, **coda di scheletro lunga con un pungiglione rosa da scorpione** |
| **Racconto** | Un coniglietto con una mascherina buffa | La maschera ha cominciato a sorridere da sola | Non si capisce più dove finisce la maschera |

- **Postura in una direzione sola:** seduto, poi in piedi, poi umanoide.
- **Da Davide (2026-12-02):** niente macchie rosa sul pelo; il rosa sta negli artigli (in tutti e tre gli stadi, così crescono invece di comparire dal nulla). Allo stadio 3 una coda di scheletro, solo vertebre, che si allunga sopra la schiena e finisce in un pungiglione da scorpione.
- **Colori:** verde muschio e grigio, corteccia chiara (la Natura), rosa acceso (la Corruzione). Niente viola, blu, rosso; niente argento né metallo nella maschera.
- **Somiglianze da controllare:** il coniglio di *Donnie Darko* (Frank): **il controllo più importante**, la maschera deve restare di corteccia e il sorriso inciso nel legno; Buneary e Lopunny, Scorbunny (conigli); Trevenant e Phantump (alberi con la faccia); Gligar, Skorupi e Drapion (code da scorpione); Cubone e Marowak (ossa).
- **Per le pose, più avanti:** da fermo inclina la testa di scatto e la coda ondeggia; il lancio è il pungiglione che colpisce da sopra la testa.

**Stadio 1** (senza riferimenti)

```text
baby nature corruption rabbit monster, small round bunny with soft mossy green-grey fur, a tiny mask of pale bark over its face with two round eye holes glowing hot pink, two little green sprouts on its long ears, tiny hot pink claws, sitting on the ground, cute but slightly unsettling, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, silver mask, metal mask, skull, costume, purple, blue, red --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young nature corruption rabbit monster, lanky rabbit standing upright on its hind legs, slightly hunched, mossy green-grey fur, a bigger bark mask with a wide crooked carved grin and two glowing hot pink eye holes, small twigs growing from its ears like little antlers, long thin arms with sharp hot pink claws, cute but unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, silver mask, metal mask, skull, costume, spots, purple, blue, red --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult nature corruption rabbit monster, tall thin humanoid rabbit standing upright, mossy green-grey fur, a large bark mask with a huge crooked carved grin full of wooden teeth and two glowing hot pink eye holes, its long ears turned into branching twigs with hot pink blossoms, very long arms with long sharp hot pink claws, a long skeletal tail made of bare vertebrae curving up over its back and ending in a hot pink scorpion stinger, eerie, cute but unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, silver mask, metal mask, skull, costume, spots, purple, blue, red --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** la maschera è di corteccia, non d'argento? Il sorriso è inciso nel legno? Seduto, in piedi, umanoide? Somiglia troppo al coniglio del film?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/coniglio_1.png`, `coniglio_2.png`, `coniglio_3.png`; sprite in `art/sprites/`. Coniglietto con la maschera, coniglio in piedi col sorriso e i rametti, umanoide con le orecchie a rami e la coda di scheletro col pungiglione. La maschera è di corteccia: lontana dal coniglio del film.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Stadio 3: occhi, sorriso, artigli e pungiglione arancio-rosso**, non rosa acceso: tirano al Fuoco.

   ```text
   Change only the glowing eyes, the carved grin, the claws and the stinger: make them hot pink, like bubblegum pink, not orange or red. Do not change anything else.
   ```


---

## 14. Aria / Natura — Leone dente di leone (fatta)

### L'idea: il "dente di leone" diventa un leone

Idea di Davide (2026-12-02), al posto delle tre proposte (soffione, elica d'acero, rana volante): "un leone d'aria, tipo il dente di leone". Il gioco di parole è vero: *dandelion* viene dal francese antico *dent de lion*, "dente di leone", per le foglie col bordo a denti. Il nostro leone **ha la criniera che fa come il fiore**: un bocciolo chiuso, poi il soffione bianco, poi i semi che volano via col vento.

È la vita vera del dente di leone (bocciolo, soffione, semi nel vento) messa su un leone; e il seme del soffione vola grazie a un anello d'aria che gli si forma sopra (scoperta del 2018): il ponte tra Natura e Aria.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un cucciolo di leone seduto | Un leone snello in piedi | Un leone grande che ruggisce, avvolto dai semi |
| **Criniera** | Un bocciolo verde chiuso | Un soffione bianco tondo, qualche seme che vola via | Un soffione enorme, decine di semi che volano e girano attorno |
| **Natura** | Corpo di foglie verdi, un collare di foglie a denti | Foglie a denti su zampe e coda | Un collare di foglie a denti su petto e zampe |
| **Aria** | — | I primi semi nel vento, occhi azzurrini | Vento azzurrino che fa girare i semi |
| **Racconto** | Un germoglio con la faccia da gattino | Fiorito e pronto | Ruggisce e il vento porta i suoi semi ovunque |

- **Postura in una direzione sola:** seduto, poi in piedi, poi ruggisce.
- **Niente fiore giallo:** il dente di leone vero passa per un fiore giallo tra il bocciolo e il soffione, ma il giallo è del Fulmine. Si salta: bocciolo verde, poi soffione bianco.
- **Colori:** verde foglia (la Natura), bianco e azzurrino per il soffione e il vento (l'Aria, primo elemento). Niente giallo, viola, rosa, rosso.
- **Somiglianze da controllare:** Litleo e Pyroar (leoni con la criniera), Cottonee, Whimsicott e Jumpluff (batuffoli e semi che volano), Shaymin (fiori e vento).
- **Per le pose, più avanti:** da fermo la criniera perde un seme ogni tanto; il lancio è un ruggito che soffia via la criniera in una raffica di semi (che poi ricresce).

**Stadio 1** (senza riferimenti)

```text
baby air nature lion cub monster, small round lion cub with a leafy green body, its mane is a small closed green flower bud, a collar of jagged toothed green leaves around its neck, big round eyes, sitting on the ground, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, yellow, purple, pink, red, cotton --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young air nature lion monster, slim lion with a leafy green body standing on four legs, its mane is a round fluffy white dandelion seed globe, a few white seeds drifting away in the wind, jagged toothed green leaves on its legs and tail, pale sky-blue eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, yellow, purple, pink, red, cotton --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult air nature lion monster, large majestic lion with a leafy green body, a huge white dandelion seed globe mane, dozens of white seeds flying off its mane and swirling around it on pale sky-blue wind, jagged toothed green leaves like a ruff on its chest and legs, roaring, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, yellow, purple, pink, red, cotton --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** la criniera fa bocciolo, soffione, semi che volano? Si legge come un leone? Niente giallo? Le foglie hanno il bordo a denti?

### Forme scelte (2026-12-02)

Generate da Davide: `art/concept/leone_1.png`, `leone_2.png`, `leone_3.png`; sprite in `art/sprites/`. Cucciolo col bocciolo, leone col soffione, leone che ruggisce coi semi nel vento.

**Stadio 3, sistemato dallo script (2026-12-02), non serve più rigenerarlo:** la criniera è bianco-lilla quasi identica allo sfondo (238 contro 233 su 255) e il vento interrompe il contorno scuro, quindi il ritaglio normale la toglieva insieme allo sfondo e il leone restava senza testa. Ora per questa immagine lo script usa un ritaglio "a colore" (vedi "Ritocchi fatti dallo script", in fondo) e la testa c'è. Se si volesse comunque rigenerarlo, con la criniera **azzurrina** (il colore dell'Aria) e il contorno scuro chiuso tutto attorno, il prompt è questo:

```text
adult air nature lion monster, large majestic lion with a leafy green body, a huge pale sky-blue dandelion seed globe mane with a thick dark outline all around it, a few white seeds flying off its mane, jagged toothed green leaves like a ruff on its chest and legs, roaring, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, yellow, purple, pink, red, cotton --sref [LINK_STILE]
```

**Regola per tutte le linee:** niente parti grandi bianche o grigio chiaro senza contorno scuro, perché lo sfondo dei prompt è grigio chiaro.

Da ritoccare: **stadio 2, il bordo rosso della criniera** (il rosso è del Fuoco). Fatto dallo script e annullato il 2026-12-02: i colori si valutano più avanti.

```text
Change only the red outline around the white mane: make it dark green or dark grey. Do not change anything else.
```


---

## 15. Fulmine / Terra — Lombrico-folgorite (fatta)

**Stadio 3 ridisegnato (approvato da Davide il 2026-12-28, vale questo):** la testa è una bocca tonda piena di luce con una corona di raggi a saetta, due occhietti bianchi, segmenti percorsi da scariche, zampe di roccia alla base. Originale in `art/concept/bozze/restyling/`. Dove il testo sotto descrive il terzo stadio di prima, vale questa riga.

### L'idea: il verme che il fulmine trasforma in vetro

Scelto da Davide tra tre proposte (lombrico-folgorite, bombo-tempesta, ragno-aquilone), con la richiesta di "qualcosa di poco conosciuto, o così comune da venir dato per scontato". Il **lombrico** è l'animale dato per scontato per eccellenza, e due fatti veri lo rendono speciale:

- in Florida c'è chi fa uscire i lombrichi dal terreno facendolo vibrare con un paletto: i vermi scappano in superficie perché scambiano la vibrazione per una talpa che scava (studio del 2008);
- quando un fulmine colpisce la sabbia la fonde in un tubo di vetro cavo lungo il suo percorso: la **folgorite**, il "fulmine fossile".

Il nostro lombrico vive dove cadono i fulmini: **il fulmine gli corre dentro e trasforma i suoi anelli in tubi di folgorite**, con le scariche che restano accese dentro il vetro.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un lombrichetto arrotolato su un mucchietto di terra | Lungo, a S, disteso a terra | Enorme, **ritto in piedi**, con le crepe nel terreno attorno |
| **Terra** | Corpo ad anelli ocra e marrone | Anelli ocra e marrone | Anelli di terra tra i tubi di vetro, bocca tonda con dentini di pietra |
| **Fulmine** | Una scintilla gialla sulla testa | **Alcuni anelli sono tubi di vetro** con fulmini gialli dentro | **Quasi tutto il corpo è di vetro** con fulmini dentro |
| **Racconto** | Esce quando la terra trema | Il fulmine l'ha colpito e non è morto | Il fulmine fossile che cammina |

- **Postura in una direzione sola:** arrotolato, poi disteso lungo, poi ritto.
- **Niente rosa:** i lombrichi veri sono rosati, ma il rosa è della Corruzione: il nostro è ocra e marrone (la Terra). Giallo per i fulmini (il Fulmine, primo elemento). Niente viola, blu, rosso.
- **Vetro color sabbia, non trasparente, e con il contorno scuro:** le folgoriti vere sono tubi grigio-sabbia; e il vetro chiaro senza contorno sparirebbe con lo sfondo (come la criniera del leone).
- **Somiglianze da controllare:** Onix e Steelix (serpenti di roccia a segmenti: il rischio più alto allo stadio 3, ritto), Silicobra e Sandaconda (serpenti di sabbia), Wurmple, Tynamo. Niente trivelle (Excadrill).
- **Per le pose, più avanti:** da fermo i fulmini corrono su e giù nei tubi di vetro; il lancio è una scossa che fa tremare il terreno.

**Stadio 1** (senza riferimenti)

```text
baby lightning earth worm monster, small chubby earthworm with a segmented ochre and brown body, cute round face with small eyes, a little yellow spark on top of its head, curled on a small mound of dirt, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, pink, purple, blue, red, clear glass, snake, drill --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young lightning earth worm monster, long segmented ochre and brown earthworm lying in an S shape on the ground, some of its body rings turned into hollow tan glass tubes with dark outlines and yellow lightning crackling inside, cute face with small eyes, small sparks, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, pink, purple, blue, red, clear glass, snake, drill --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult lightning earth worm monster, huge earthworm rearing up tall, most of its segmented body made of thick tan glass tubes with dark outlines and yellow lightning crackling inside them, ochre earth segments between the tubes, a round mouth ringed with small stone teeth, fierce eyes, cracks in the ground around its base, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, pink, purple, blue, red, clear glass, snake, drill --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** il vetro cresce (scintilla, qualche anello, quasi tutto)? Il vetro è color sabbia e ha il contorno? Niente rosa? Ricorda Onix?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/lombrico_1.png`, `lombrico_2.png`, `lombrico_3.png`; sprite in `art/sprites/`. Il vetro cresce da uno stadio all'altro e allo stadio 3 il lombrico è ritto.

Da ritoccare (stesse regole dei ritocchi del lemure):

1. **Stadio 2: una pozza azzurra sotto il corpo**, che lo script non toglie (è colorata): nello sprite resta, ed è il colore dell'Acqua.

   ```text
   Remove the light blue puddle under the worm and leave the plain light grey background. Do not change anything else.
   ```

2. **Stadio 3: il vetro è arancio e rosso**, non color sabbia con fulmini gialli: tira al Fuoco.

   ```text
   Change only the glass rings: make them sandy tan glass with bright yellow lightning inside, not orange or red. Do not change anything else.
   ```


---

## 16. Metallo / Acqua — Squalo martello-incudine (fatta)

### L'idea: la testa a martello diventa davvero un martello

Idea di Davide (2026-12-02), scelta tra quattro proposte (squalo martello, granchio blindato, paguro del relitto, canocchia). Lo squalo martello vero ha la testa larga a forma di T (si chiama "cefalofoil"): lo aiuta a sentire le prede nascoste e a girare di scatto, e lo squalo martello grande è stato visto usarla per **tenere schiacciata sul fondo una razza** prima di morderla. Il nostro usa la testa come un attrezzo: **diventa un martello d'acciaio, poi un'incudine** con cui schiaccia i nemici a terra.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Uno squaletto paffuto con la testa a T corta e tonda | Uno squalo robusto con la testa a martello | Uno squalo pesante, in picchiata, con una testa enorme a incudine |
| **Metallo** | Corpo d'acciaio lucido, pancia blu | Corpo rivettato, **testa a martello d'acciaio** | **Tutto di metallo**, corazzato, **testa a incudine** |
| **Turbo dietro gli occhi** | Due piccoli sfiati che fanno bollicine | **Due turbine** con getti d'acqua corti | **Due grandi reattori** che sparano getti d'acqua potenti all'indietro |
| **Acqua** | Pancia blu, bollicine | Getti d'acqua blu | Getti d'acqua blu potenti, giunture blu che brillano |
| **Racconto** | Un pesciolino con la testa buffa | La testa si fa martello e mette i motori | Un maglio a reazione che piomba sui nemici |

- **Metallico, con due turbo dietro gli occhi** (idea di Davide, 2026-12-02, come i martelli a reazione della fantascienza): i turbo non sparano fuoco ma **getti d'acqua**, così la spinta è dell'Acqua e la macchina è del Metallo. Crescono con lui: sfiati, turbine, reattori.
- **Sempre in aria, senza zampe**, come la medusa e il barracuda; occhi alle due punte della testa, come lo squalo vero.
- **Diverso dal barracuda:** il barracuda è lungo e sottile con gli anelli gialli; lo squalo è tozzo e pesante, con la testa larga.
- **Pesci in orizzontale:** come per il barracuda, nello sprite quadrato occupano poca altezza; quando entreranno nel gioco la loro grandezza (`sprite_size`) va alzata un po'.
- **Colori:** grigio acciaio (il Metallo, primo elemento) e blu (l'Acqua). **Niente ruggine** (resta come spunto per lo shader della corruzione: è la reazione Ruggine), niente rosso, giallo, viola, rosa.
- **Somiglianze da controllare:** Garchomp e Gible (draghi-squalo con la testa a martello), Sharpedo e Carvanha (squali).
- **Per le pose, più avanti:** da fermo i turbo sbuffano piano; il lancio è un'accelerata dei reattori e una picchiata con la testa che batte a terra.

**Stadio 1** (senza riferimenti)

```text
baby metal water hammerhead shark monster, small chubby round shark with a shiny steel grey body and blue belly, a short rounded T-shaped head, big cute eyes at both ends of the head, two tiny vent holes behind the eyes blowing small bubbles, floating in the air, no legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, legs, arms, red, yellow, purple, pink, rust, fire --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young metal water hammerhead shark monster, sturdy shark with a riveted steel body and blue belly, its wide T-shaped head is a steel hammer, eyes at both ends of the head, two small turbine thrusters mounted behind the eyes shooting short blue water jets, floating in the air, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, legs, arms, red, yellow, purple, pink, rust, fire --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult metal water hammerhead shark monster, large heavy fully metallic shark with armored steel plates and blue glowing seams, its huge wide head is a massive steel anvil, fierce eyes at both ends of the head, two big jet thrusters behind the eyes blasting powerful blue water jets backwards, diving down as if to slam the ground, floating in the air, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, legs, arms, red, yellow, purple, pink, rust, fire --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** i turbo dietro gli occhi crescono (sfiati, turbine, reattori) e sparano acqua, non fuoco? La testa diventa martello e poi incudine? Gli occhi sono alle punte della testa? Niente zampe? Ricorda Garchomp?

### Forme scelte (2026-12-02)

Generate da Davide e scelte: `art/concept/squalo_1.png`, `squalo_2.png`, `squalo_3.png`; sprite in `art/sprites/`. Testa a T con le piastre, testa a martello con due turbine, squalo tutto di metallo coi reattori che sparano acqua blu.

Da sapere e da ritoccare:

1. **Stadio 2: i getti d'acqua sono grigio chiaro senza contorno**, e lo script li toglie insieme allo sfondo. Va bene: i getti si faranno con gli effetti del gioco (come allo stadio 3 restano solo perché sono blu acceso).
2. **Stadio 1: piastre color malva**, tra il rosa della Corruzione e il viola dell'orda.

   ```text
   Change only the mauve plates on the head and fins: make them steel grey with light grey highlights. Do not change anything else.
   ```

3. **Stadio 3: occhi rossi** (il rosso è del Fuoco). Facoltativo: occhi azzurri o bianchi.



### Lo stadio 3 rifatto (Davide, 2026-12-26)

**Perché.** Davide: "la terza non è molto diversa dalla seconda, serve dargli un qualcosa in più". Negli sprite lo stadio 3 è lo stadio 2 con la testa un po' più grande e i getti blu: stessa posa orizzontale, stesso corpo.

**Cosa si aggiunge** (scelta di Davide: tutte e due le proposte di Claude):

- **La picchiata verticale:** a testa in giù, il corpo dritto in verticale. Era già nel prompt di prima ("diving down") ma Midjourney l'aveva persa: ora sta in testa al prompt. Da nero la sagoma passa da orizzontale a verticale.
- **La testa su un pistone:** l'incudine è spinta in avanti da un grosso pistone idraulico d'acciaio, staccata dal corpo, come un maglio da forgia. La testa resta un attrezzo, come dice l'idea della linea.
- **La pinna a falce:** una pinna dorsale enorme d'acciaio a falce (il grande squalo martello vero ha la prima pinna dorsale altissima e ricurva).
- **Si aggiunge, non si toglie** (regola 14): restano corpo d'acciaio rivettato, pancia blu, occhi alle punte della testa, i due reattori dietro gli occhi coi getti d'acqua blu (in picchiata vanno verso l'alto), niente zampe.
- **Tre dettagli nuovi:** Midjourney ne tiene 2 o 3. Se ne perde uno, si rigenera col prompt che comincia da quello perso, oppure si aggiunge con l'editor.
- **Come si genera:** **senza riferimenti** (la posa cambia del tutto).

**Stadio 3, rifatto** (senza riferimenti)

```text
adult metal water hammerhead shark monster diving straight down head first with its body vertical, a huge steel anvil head pushed forward on a thick steel hydraulic piston, a giant sickle-shaped steel dorsal fin, two big jet thrusters behind the eyes blasting powerful blue water jets upward, fierce eyes at both ends of the head, armored riveted steel plates with blue glowing seams, blue belly, large heavy body, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, red, yellow, purple, pink, rust, fire, flames, legs, horizontal pose --sref [LINK_STILE]
```

**Cosa guardare:** è in picchiata verticale a testa in giù? La testa è un'incudine enorme su un pistone che la spinge avanti? C'è la pinna dorsale a falce, grande? I getti dei reattori sono blu e vanno verso l'alto? Occhi alle punte della testa, niente zampe, niente ruggine?


**Picchiata tolta (Davide, 2026-12-26):** "la posa in picchiata non va bene, rimane troppo verticale e col resto del gioco diventa inutilizzabile" (nel gioco gli sprite sono visti dall'alto di tre quarti e i mostri si muovono in tutte le direzioni: uno sprite verticale non funziona). Lo stadio 3 resta **orizzontale come gli stadi 1 e 2**, con la testa appena inclinata in giù, pronta a colpire; restano le altre due aggiunte, **la testa su pistone** e **la pinna a falce**, più tutto quello che c'era (regola 14).

**Stadio 3, orizzontale** (senza riferimenti)

```text
adult metal water hammerhead shark monster swimming forward horizontally with its head tilted slightly down ready to strike, a huge steel anvil head pushed forward on a thick steel hydraulic piston, a giant sickle-shaped steel dorsal fin, two big jet thrusters behind the eyes blasting powerful blue water jets backwards, fierce eyes at both ends of the head, armored riveted steel plates with blue glowing seams, blue belly, large heavy body, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, red, yellow, purple, pink, rust, fire, flames, legs, vertical pose, diving straight down, upside down --sref [LINK_STILE]
```


**Niente pistone, pinne lunghe (Davide, 2026-12-26):** "togli quella roba dalla testa, allungagli le pinne, falle tipo quella caudale". Via il pistone: l'incudine torna attaccata al corpo, enorme. In più **tutte le pinne lunghe e a falce come la pinna della coda**: le pettorali allungate all'indietro come lame, la dorsale altissima a falce, la caudale a mezzaluna grande. La sagoma resta orizzontale ma si allarga e si appuntisce: da nero diventa una freccia con le lame, diversa dallo stadio 2 tozzo. Restano (regola 14) i reattori dietro gli occhi coi getti blu, le piastre rivettate, le giunture blu, la pancia blu, gli occhi alle punte della testa.

**Stadio 3, pinne a falce** (senza riferimenti)

```text
adult metal water hammerhead shark monster swimming forward horizontally, a huge massive steel anvil head, very long swept-back sickle-shaped steel pectoral fins like blades, a giant tall sickle-shaped steel dorsal fin, a big crescent-shaped steel tail fin, all its fins long and curved like the tail fin, two big jet thrusters behind the eyes blasting powerful blue water jets backwards, fierce eyes at both ends of the head, armored riveted steel plates with blue glowing seams, blue belly, large heavy body, no legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, red, yellow, purple, pink, rust, fire, flames, legs, piston, rod, long neck, vertical pose, diving straight down, upside down --sref [LINK_STILE]
```


**Stadio 3 nuovo (2026-12-26):** generato da Davide col prompt delle pinne a falce, al posto del vecchio `squalo_3`. Orizzontale, testa a incudine, pinne pettorali, dorsale e caudale lunghe e ricurve come lame, reattori coi getti blu, giunture blu, denti. Da nero è una freccia con le lame, diversa dallo stadio 2 tozzo. Nessuna correzione di colore.

---

## Il terzo giro: il secondo elemento arriva evolvendo (2026-12-04)

Deciso da Davide il 2026-12-04: **8 linee nuove** (17-24), tutte del tipo che ancora mancava: **nascono con un elemento e prendono il secondo evolvendo**, allo stadio 2 o 3 (`DESIGN.md`, "I mostri", Elementi). Gli animali li ha proposti Claude e li ha scelti Davide, in tre giri di proposte. Si parte dal disegno, come per le prime 16.

**Il criterio** (da Davide, scartando le prime proposte): l'idea **si deve vedere nello sprite**, non stare in un fatto curioso che lo sprite non mostra; e **il secondo elemento cambia la sagoma**, prende una parte del corpo (come il velluto che cade dalle corna del cervo), non aggiunge un dettaglio.

**Le coppie** (proposta di Claude, tenuta da Davide): solo coppie non ancora usate; ogni elemento fa da primo una volta e da secondo una volta. Tutte reagiscono (`DESIGN.md`, Reazioni).

| # | Linea | Nasce → prende | Quando | Reazione |
| --- | --- | --- | --- | --- |
| 17 | Agnello-pomice | Fuoco → Terra | stadio 3 | Vetrificato |
| 18 | Scorpione-calamita | Terra → Metallo | stadio 2 | Filone |
| 19 | Pipistrello dalle dita di metallo | Metallo → Corruzione | stadio 3 | Proiettile vivo |
| 20 | Axolotl | Corruzione → Acqua | stadio 2 | Oblio |
| 21 | Cavalluccio marino | Acqua → Natura | stadio 2 | Fioritura |
| 22 | Cervo | Natura → Fulmine | stadio 2 (era stadio 3; Davide, 2026-12-04) | Rigoglio |
| 23 | Scoiattolo volante | Fulmine → Aria | stadio 2 | Corrente ascensionale |
| 24 | Clamidosauro | Aria → Fuoco | stadio 3 | Vampata |

**Per tutti i prompt:** il colore del secondo elemento non deve comparire prima del suo stadio (è nei `--no`). Niente parti grandi bianche o grigio chiaro senza contorno scuro (lo sfondo è grigio chiaro). Le zone e il resto della scheda si decidono dopo, in `MOSTRI.md`, come per le altre linee.

---

## 17. Fuoco → Terra — Agnello-pomice, rifatto come montone testa calda (2026-12-26)

### L'idea: la lana di fuoco si raffredda in pietra

Proposta di Claude, scelta da Davide il 2026-12-04, che ha aggiunto zoccoli e corna di fuoco e ha deciso che tutto arriva allo stadio 3. Un agnello con la **lana di fiamme**; allo stadio 3 la lana si raffredda e diventa **pomice**, la pietra che nasce dalla lava piena di bolle (per questo è soffice e porosa e galleggia: [geology.com](https://geology.com/rocks/pumice.shtml), [Britannica](https://www.britannica.com/science/pumice)). Il fuoco non sparisce: passa a **corna e zoccoli**.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un agnello tondo sulle zampette | Una pecora grossa col vello enorme e le prime corna | Un montone robusto, fiero |
| **Fuoco** | La lana è di fiamme morbide | Tutto il vello è di fiamme, e solo il vello; spuntano corna da montone ancora normali (Davide, 2026-12-04: così il passaggio alla Terra non sembra strano) | Corna da montone arricciate e zoccoli, di fuoco |
| **Terra** | — | — | La lana è diventata pomice ocra-grigia, piena di buchini, con crepe che brillano d'arancio |
| **Racconto** | Un batuffolo che scalda | Un falò che cammina | Il fuoco si è fatto pietra, ma brucia ancora sotto |

- **Postura in una direzione sola:** agnello incerto, pecora piantata, montone fiero.
- **Corna a spirale da montone**, non ramificate: così non si confondono col cervo (linea 22).
- **La pomice è ocra-grigia** (la Terra) e col contorno scuro: grigio chiaro si perderebbe nello sfondo.
- **Somiglianze** (controllate il 2026-12-04 su ricerche che citano le pagine dei wiki; le pagine non si aprivano da qui): Arsox di Palworld ([pagina](https://www.videogamer.com/wiki/Palworld/Arsox): pecora di fuoco rosso-arancio, grosse corna attorcigliate e barba bianca), il più vicino; la linea Bansheep → Ramtasm di Cassette Beasts (agnello che diventa montone, ma spettrale: [wiki](https://wiki.cassettebeasts.com/wiki/Species)); Coalossal (corpo di carbone col fuoco dentro). Da evitare: vello rosso-arancio con corna enormi e barba (Arsox), corpo nero di carbone. Nessuna pecora di fuoco nei Pokémon.
- **Allo stadio 3 i dettagli sono quattro** (pomice, crepe, corna, zoccoli): Midjourney ne tiene 2 o 3. Se perde gli zoccoli, si rigenera col prompt che comincia dagli zoccoli, oppure si aggiungono con l'Edit.

**Stadio 1** (senza riferimenti)

```text
baby fire lamb monster, small round lamb whose fluffy wool is made of soft red and orange flames, tiny dark hooves, big round eyes, standing wobbly on four thin legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, pink, green, horns, white wool --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti; rifatto il 2026-12-04)

Il primo stadio 2 scelto era quasi uguale allo stadio 1 (stesso vello rosso a riccioli, in più solo le corna). Come dice il punto 4 della procedura, si rigenera **senza immagini di riferimento**, col prompt che comincia da quello che cambia: il vello non è più lana rossa ma **un falò alto**, con lingue di fiamma che salgono sopra la schiena; muso e zampe grigio scuro, che preparano la pietra dello stadio 3.

Scelto da Davide il 2026-12-04 il risultato di questo prompt: vello a falò con lingue di fiamma, muso e zampe neri, corna a ricciolo color crema.

```text
young fire sheep monster, its fleece is a tall blazing bonfire of red and bright orange flames rising high above its back in pointed flame tongues, big plump sheep, only the fleece is on fire, dark grey face and legs, a pair of small plain cream-colored curled ram horns, plain dark hooves, big eyes, standing firmly on four sturdy legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, pink, green, white wool, curly wool, flaming horns, flaming hooves, flaming face, beard --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult fire earth ram monster, large sturdy ram whose fleece has cooled into ochre-grey pumice stone full of tiny holes, glowing orange cracks in the stone fleece, curled spiral ram horns made of fire, hooves made of fire, small head, large body, proud stance, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, pink, green, white wool, flaming fleece, beard, black coal --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** la lana è di fuoco nei primi due e di pietra nel terzo? Allo stadio 3 ci sono corna e zoccoli di fuoco? La pomice si stacca dallo sfondo?


### Rifatta: testa calda → testa dura (Davide, 2026-12-26)

**Perché si rifà.** Davide, guardando tutte le linee insieme: "l'immagine fa cagare, è proprio diversa dalle altre l'intera linea, ha poco carattere". Analisi di Claude sugli sprite: **stile** liscio, quasi vettoriale, mentre le altre linee sono pixel art col contorno spesso; **sagoma** sempre la stessa (una scatola di lana su quattro zampe, solo più grande); **carattere** assente (faccia vuota, stessa posa nei tre stadi).

**La nuova idea** (proposta di Claude, scelta da Davide il 2026-12-26): **testa calda → testa dura**, un modo di dire italiano che diventa il mostro. Da giovane è una *testa calda* (Fuoco): litiga con tutto e prende a testate qualunque cosa. Crescendo diventa una *testa dura* (Terra): le corna si fanno di pietra. L'elemento non sta più nella lana ma nella testa, cioè nel carattere.

**I fatti veri:** nei montoni delle Montagne Rocciose le corna arrivano a pesare circa 14 kg, quanto tutto il resto dello scheletro; gli scontri a testate sono così forti che lo schiocco si sente da lontano ([National Geographic](https://www.nationalgeographic.com/animals/mammals/facts/bighorn-sheep), [NWF](https://nwf.org/Educational-Resources/Wildlife-Guide/Mammals/Bighorn-Sheep), [Smithsonian](https://www.smithsonianmag.com/science-nature/ten-fun-facts-about-rams-animal-180971375/)).

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | La testa calda: cozza contro tutto | La carica | La testa dura |
| **Il corpo** | Agnellino arruffato, testa grande, zampe corte, imbronciato, già a testa bassa | Montone giovane, più robusto, a metà carica con le zampe davanti puntate, muso cattivo | Montone enorme e muscoloso, testa bassissima, zampe piantate larghe, sguardo testardo |
| **Fuoco** | Un ciuffo di fiamme sulla fronte | Una criniera di fiamme su testa e fronte | Il ciuffo di fiamme brucia ancora fra le corna; brace nelle crepe delle corna |
| **Corna** | Due bozzi | Corna spesse che cominciano ad arricciarsi | Corna enormi arricciate, di **pietra** marrone crepata |
| **Sagoma da nera** | Una pallina arruffata a testa bassa col ciuffo | Un montone che carica | Una massa bassa e larga dominata da due corna enormi |
| **Terra** | — | — | Le corna |

- **Ricordato da quello che abbiamo imparato:** tratto che sporge dallo stadio 1 (il ciuffo di fuoco e i bozzi di corna, regola 13); ogni stadio cambia la sagoma (regola 9); si aggiunge, non si toglie (regola 14: lana, faccia nera, ciuffo di fuoco, testa bassa e sguardo restano in tutti e tre); occhi aperti; niente parole d'oggetto nei prompt (regola 3); niente bianco grande senza contorno (lo sfondo è chiaro); lo stile delle altre linee: stessa coda del prompt e stesso `--sref`, e Claude controlla i risultati accanto alle altre linee prima di dire che vanno bene.
- **Carattere:** imbronciato, poi arrabbiato, poi testardo. Postura che va in una direzione sola: la testa si abbassa sempre di più.
- **Colori:** lana rosso ruggine (Fuoco), faccia e zampe nero carbone, fiamme arancio e rosse; corna di pietra marrone solo allo stadio 3 (marrone e ocra nei `--no` prima).
- **Somiglianze:** **Arsox** di Palworld, pecora di fuoco con grosse corna attorcigliate e barba bianca: il rischio più vicino; qui niente barba, il fuoco solo sulla testa, la lana scura, le corna di pietra. **Rampardos** (il dinosauro delle testate) e **Gogoat** (la capra) dei Pokémon: qui un montone lanoso.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`, lo stesso link delle altre linee).

**Stadio 1** (senza riferimenti)

```text
baby fire lamb monster, a small tuft of flames on its forehead between two tiny horn buds, head lowered ready to headbutt, grumpy frowning eyes, fluffy rust-red wool, charcoal black face and legs, oversized head, short stubby legs, standing firmly, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, grey, brown, ochre, stone, blue, green, purple, pink, white wool, beard, wings --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young fire ram monster, a blazing mane of flames on its head and forehead, two thick horns starting to curl around its ears, charging forward with its head lowered and front legs braced, angry fierce eyes, fluffy rust-red wool, charcoal black face and legs, sturdier body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, grey, brown, ochre, stone, blue, green, purple, pink, white wool, beard, wings --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult fire earth ram monster, two enormous curled horns made of cracked brown stone with glowing orange embers in the cracks, a tuft of flames still burning on its forehead between the horns, head lowered very low in a charging stance with legs planted wide, stubborn fierce eyes, thick shaggy rust-red wool, charcoal black face and legs, huge heavy muscular body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, green, purple, pink, white wool, grey wool, beard, wings, metal --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** è pixel art col contorno spesso come le altre linee? Il ciuffo di fuoco e la testa bassa ci sono in tutti e tre? Le corna crescono a ogni stadio e diventano di pietra solo allo stadio 3? La faccia ha carattere (imbronciata, arrabbiata, testarda)? Niente barba bianca (Arsox)?


### Forme scelte del montone (2026-12-26)

Generate da Davide coi prompt qui sopra, al posto delle vecchie `agnello_1..3` (le vecchie restano nella storia di git). Pixel art col contorno spesso come le altre linee.

- **Stadio 1:** agnellino di lana rossa col ciuffo di fuoco sulla fronte, i bozzi neri delle corna, faccia nera imbronciata.
- **Stadio 2:** montone a metà carica con la criniera di fuoco sulla testa e le corna arricciate. **Le corna sono già marroni** (il marrone è della Terra, che arriva allo stadio 3): **tenute così da Davide** (2026-12-26).
- **Stadio 3:** montone enorme a testa bassa con le corna di pietra marrone e la brace nelle crepe, il ciuffo di fuoco fra le corna.
- **Correzioni** (`tools/sprite_retouch.json`): stadio 1, lana rosa corallo portata al rosso ruggine degli stadi 2 e 3; stadio 2, fiamme giallo-lime (il giallo è del Fulmine) portate all'arancio. Grandezze: stadio 1 a 0,55, stadio 3 a 1,45.

---

## 18. Terra → Metallo — Scorpione-calamita (proposta, 2026-12-04)

### L'idea: diventa una calamita e si tira addosso il metallo, con la roccia attaccata

Idea di Davide del 2026-12-04, al posto dello scorpione-bilancia ("sembra uno con una bilancia in mano"). Lo scorpione di roccia diventa **magnetico**: attira dal terreno **cubi di metallo ancora incastrati nella roccia**, che gli si attaccano addosso come un'armatura, e così si porta dietro anche la roccia. Scelta fra tre letture, il 2026-12-04, con Davide: "cubi che attira lui" (non cubi che gli crescono dal corpo, non cubi che fluttuano staccati).

Un appoggio vero: in natura esistono **cubi di metallo quasi perfetti dentro la roccia**, quelli di pirite (per esempio a Navajún, in Spagna: [Museo di storia naturale dell'Università di Valencia](https://www.uv.es/uvweb/natural-history-museum/en/2020-january-piece-1286113070610.html), [minerals.net](https://www.minerals.net/Image/2/107/Pyrite.aspx)). La pirite però non è magnetica; il minerale magnetico, la magnetite, fa cristalli a ottaedro ([geology.com](https://geology.com/minerals/magnetite.shtml), [mindat](https://www.mindat.org/show.php?id=2538)). Il mostro mescola le due cose: è un mostro, non serve che sia esatto.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Uno scorpioncino basso | Uno scorpione coperto di cubi, coda che finisce in un grappolo di cubi | Una megamacchina: corpo enorme e squadrato, chele lunghissime, in fondo alla coda una palla chiodata gigante |
| **Terra** | Corpo di placche di pietra ocra e marrone, chele tozze | Roccia color rame fra i cubi, zampe grigio scuro | Roccia color rame incastrata fra le lastre e nelle chele |
| **Metallo** | — | Cubi d'acciaio grigio lucido mezzi incastrati nella roccia, su dorso, chele e coda | Lastre d'acciaio rivettate, pistoni nelle giunture delle zampe, chele lunghe fatte di cubi e roccia, palla d'acciaio e roccia coperta di grossi chiodi |
| **Racconto** | Un sasso con le chele | Comincia ad attirare il metallo | Si è tirato addosso tutta la miniera, macchine comprese |

- **Il metallo arriva allo stadio 2**, come già scritto nella tabella del terzo giro.
- **Acciaio grigio, non oro**: la pirite vera è dorata, ma il giallo è del Fulmine (nei `--no`).
- **Niente parola "calamita" nei prompt** (regola 3: Midjourney disegnerebbe la calamita a ferro di cavallo). Si dice che i cubi gli stanno attaccati addosso.
- **Somiglianze** (controllate il 2026-12-04): **Probopass** (Pokémon Roccia/Acciaio magnetico: [Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Probopass_(Pok%C3%A9mon))) ha l'idea vicina, ma l'aspetto è un grosso naso rosso calamitato, baffi di sabbia di ferro e tre "mini-nasi" staccati che comanda a distanza: da evitare naso rosso, baffi scuri e pezzi che volano staccati (nei `--no` *red*; i cubi sono attaccati, non fluttuano). Menasting di Palworld ([pagina](https://palworld.wiki.gg/wiki/Menasting): scorpione Buio/Terra, corazza scura, fiamme blu, pungiglione a spada): da evitare corazza scura con fiamme blu. Skorupi e Drapion (scorpioni viola).
- Lo stadio 1 è già fatto (immagine scelta da Davide: scorpione di pietra con un masso sul dorso).
- **Stadio 2 scelto da Davide** il 2026-12-04: cubi d'acciaio grigio-blu e roccia color rame, zampe grigio scuro.
- **Stadio 3 (idea di Davide, 2026-12-04):** la forma cambia. La palla in fondo alla coda diventa chiodata e molto grossa, le chele diventano lunghe e fatte di metallo e roccia, il corpo diventa una **megamacchina**: l'aria delle macchine giganti che scavano le miniere, le megastrutture. Per la regola 3 il prompt non dice "macchina": dice i pezzi (lastre d'acciaio rivettate, pistoni nelle giunture, mole enorme) e mette *robot* e *vehicle* nei `--no`, così resta una creatura.
- **Il colore resta quello dello stadio 2** (acciaio grigio-blu, roccia color rame): il rame non è nei `--no`.

**Stadio 1** (senza riferimenti; già generato)

```text
baby earth scorpion monster, small scorpion made of ochre and brown stone plates, two small stubby stone pincers, a short curled stone tail, big round eyes, standing low on its legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, gold, blue, purple, pink, green, metal --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young earth metal scorpion monster, scorpion with a body of ochre and brown stone plates, a few shiny grey steel cubes stuck onto its back and pincers, each steel cube still half embedded in a chunk of brown rock, a curled stone tail, big eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, gold, brass, blue, purple, pink, green, red, magnet, floating pieces --sref [LINK_STILE]
```

**Stadio 3** (con Edit Model: stadio 1 e stadio 2 come riferimenti, come per le altre linee)

```text
adult earth metal scorpion monster, colossal heavy scorpion with a massive blocky body of thick riveted grey steel plates with chunks of copper-brown rock wedged between them, steel pistons in its leg joints, two very long pincers built from grey steel cubes and copper-brown rock, its raised tail ends in a huge round ball of steel and rock covered in big steel spikes, small head, large body, menacing, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, gold, brass, blue, purple, pink, green, red, magnet, floating pieces, robot, vehicle, wheels, stinger --sref [LINK_STILE]
```

**Cosa guardare nei risultati (stadio 3):** è ancora uno scorpione o è diventato un robot o un veicolo? La palla chiodata in fondo alla coda è grossa? Le chele sono lunghe e fatte di cubi e roccia? Si sente la mole (corpo enorme, testa piccola)? Colori come lo stadio 2? Se esce un robot, si tolgono *riveted* e *pistons* e si lascia solo *massive blocky body of grey steel plates*.


### Lo stadio 1 rifatto (Davide, 2026-12-26)

**Perché.** Davide: "è troppo identico al secondo". Negli sprite lo stadio 2 è lo stadio 1 con i cubi sopra: stessa posa, stesse zampe, stesso masso sul dorso.

**Cosa cambia:** lo stadio 1 diventa un **cucciolo** (regola 6, lo schema del bambino): un sassolino tondo e piccolo, testa e occhi grandi, zampette corte e tozze, chele minuscole alzate, la coda corta arricciata sopra la schiena con **un sassolino in punta**. È il seme di quello che verrà (regola 5, "si pensa prima lo stadio 3"): il sassolino in punta alla coda diventa il grappolo di cubi dello stadio 2 e la palla chiodata dello stadio 3. Da nero: un ciottolo con due pinzette e una coda a ricciolo, non più uno scorpione lungo.

- **Colori come prima:** pietra ocra e marrone, niente metallo (arriva allo stadio 2).
- **Come si genera:** senza riferimenti (la sagoma deve cambiare); come `--sref` va bene lo stadio 2 dello scorpione, così lo stile resta lo stesso della linea.

**Stadio 1, rifatto** (senza riferimenti; `--sref`: lo stadio 2 dello scorpione)

```text
baby earth scorpion monster, a tiny round pebble-shaped body of ochre and brown stone, oversized head with big round curious eyes, two tiny stone pincers raised up, short stubby legs, a short tail curled over its back ending in a small round pebble, chubby and cute, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, gold, blue, purple, pink, green, metal, grey steel, cubes, long body, long legs --sref [LINK_SCORPIONE_2]
```

**Stadio 1 nuovo (2026-12-26):** generato da Davide col prompt qui sopra, al posto del vecchio `scorpione_1`: un sassolino tondo color terra con gli occhioni, le chele piccole, le zampette a ciottolo e la coda a segmenti con un sassolino a punta in cima. Da nero è un'altra creatura rispetto allo stadio 2. Grandezza 0,55.

---

## 19. Metallo → Corruzione — Pipistrello dalle dita di metallo (proposta, 2026-12-04)

### L'idea: l'ala è una mano, e le dita sono di metallo

Proposta di Claude, scelta da Davide il 2026-12-04. L'ala del pipistrello è **una mano** con le dita lunghissime e la pelle tesa in mezzo (*Chiroptera* vuol dire "mano-ala": [Animal Diversity Web](https://animaldiversity.org/collections/mammal_anatomy/bat_wings/), [UCMP Berkeley](https://ucmp.berkeley.edu/mammal/eutheria/chiromm.html)). Qui le dita sono **d'acciaio**. Allo stadio 3 arriva la Corruzione: la pelle delle ali si strappa e marcisce in rosa, e restano le dita di metallo, come le stecche di un ombrello rotto (l'ombrello è solo un paragone: nello sprite non c'è).

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un pipistrellino appollaiato, ali chiuse | Un pipistrello in volo, ali aperte | Un pipistrello grande, ali enormi e a brandelli |
| **Metallo** | Le dita delle ali sono d'acciaio lucido | Dita d'acciaio lunghe che tendono la pelle grigio scuro | Le dita d'acciaio restano intere |
| **Corruzione** | — | — | Idea di Davide (2026-12-04): ad ali aperte è una faccia. Le ali rosa acceso sono gli occhi, il loro bordo grigio le sopracciglia; le gambe aperte fanno una bocca con due zanne (gli artigli d'acciaio), rossa dentro |
| **Racconto** | Un cucciolo con le dita di ferro | Un aquilone d'acciaio | Ad ali aperte diventa una faccia mostruosa |

- **Postura in una direzione sola:** appollaiato, poi in volo, poi in volo con le ali spalancate.
- **Nel prompt non c'è la parola "ombrello"** (regola 3: prenderebbe il posto del pipistrello); è nei `--no`.
- **Rosa acceso, non viola né lilla**: il viola è dell'orda. Il rosso dentro la bocca è voluto (Davide, 2026-12-04), anche se il rosso è del Fuoco.
- **La faccia si legge meglio di fronte:** se di tre quarti non si vede, per questo stadio si prova `front view` al posto di `three-quarter view facing left`.
- **Somiglianze** (controllate il 2026-12-04, come sopra): nessuna vicina. Felbat di Palworld (pipistrello in piedi, ali-mantello nere col dentro rosso) e Gore Magala di Monster Hunter (ali sfrangiate nere, ma è un drago) solo per il tema. Lo scheletro di metallo nelle ali rotte sembra libero.
- **Il pelo grigio scuro** fa da Metallo assieme alle dita; se esce troppo nero, si chiede *slate grey*.
- **Grandezze (Davide, 2026-12-04):** lo stadio 1 rannicchiato riempie il riquadro, il 2 e il 3 ad ali aperte no: col 70/100/140% di tutti il 2 sembrava più piccolo dell'1. Davide ha chiesto l'1 più piccolo e il 2 più grande. Nel foglio `_linee.png` ora sono 50%, 130% e 160% (`stage_scale` in `tools/sprite_retouch.json`); nel gioco, quando la linea avrà i suoi dati, `sprite_size` degli stadi sarà **0,8, 2,1 e 2,5** (le altre linee: 1,1, 1,6 e 2,2).

**Stadio 1** (senza riferimenti)

```text
baby metal bat monster, small round bat with dark grey fur, big pointed ears, its wings folded at its sides, the long finger bones of its wings are shiny silver steel, big round eyes, perched on the ground, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, pink, red, green, umbrella --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young metal bat monster, bat with dark grey fur flying with its wings spread wide, long shiny silver steel finger bones stretching thin dark grey wing membranes, big pointed ears, big eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, pink, red, green, umbrella --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult metal corruption bat monster, large bat with dark grey fur, its spread wings and legs form a giant monstrous face, the wing membranes are bright hot pink like two huge eyes, the grey upper edges of the wings like frowning eyebrows, its two hind legs spread below like jaws with two big curved steel claws like fangs, dark red skin between its legs like the inside of a mouth, long silver steel finger bones, small head, large body, eerie, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, lavender, green, umbrella --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** le dita d'acciaio si vedono in tutti e tre? Allo stadio 3 le ali sono a brandelli ma le dita intere? Il rosa non vira al viola?

### Stadi 2 e 3 rifatti (Davide, 2026-12-26)

**Perché.** Davide: lo stadio 3 "deve essere fatto meglio" e il 2 "va migliorato", con lo stesso problema del clamidosauro: ogni stadio cambia troppo poco. Lo stadio 2 è lo stadio 1 con le ali aperte; lo stadio 3 è piccolo e la faccia sulle ali non si legge.

**Cosa cambia (scelto da Davide): più metallo, dal corpo del pipistrello.**

- **Stadio 2:** **orecchie enormi bordate d'acciaio**; la **foglia nasale** a ferro di cavallo dei rinolofi (il pipistrello vero la usa per mandare i suoni dell'ecolocalizzazione), qui d'acciaio; le dita diventano **lunghe come lame**, con l'**artiglio del pollice a uncino** sulla piega dell'ala (il pollice del pipistrello vero è libero e ha l'artiglio); artigli d'acciaio ai piedi. Più grande dello stadio 1.
- **Stadio 3:** la **faccia di Davide** resta (ali rosa come occhi, bordo grigio come sopracciglia, zampe aperte come bocca con le zanne d'acciaio, rosso dentro). In più: **molto più grande**, **visto di fronte** (la scheda lo diceva già: la faccia si legge meglio così), **membrane a brandelli** con le dita d'acciaio intere (era nella tabella, ma nel vecchio prompt si era perso) e tutto il metallo dello stadio 2.
- **Si aggiunge, non si toglie** (regola 14): restano pelo grigio scuro, dita d'acciaio lucido, orecchie a punta, occhi grandi, artigli d'acciaio ai piedi e la macchia rosso scuro sul petto del vecchio stadio 2.
- **Come si genera:** senza riferimenti; `--sref`: lo stadio 1 del pipistrello.

**Stadio 2, rifatto** (senza riferimenti; `--sref`: lo stadio 1 del pipistrello)

```text
young metal bat monster, bigger bat with dark grey fur flying with its wings spread wide, long blade-like shiny silver steel finger bones stretching thin dark grey wing membranes, a hooked steel thumb claw at the bend of each wing, huge pointed ears rimmed with shiny steel, a horseshoe-shaped steel nose leaf on its snout, sharp steel claws on its feet, a small dark red patch on its chest, big eyes, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, pink, green, umbrella, robot, armor, fine details, soft shading, painterly, thin outline --sref [LINK_PIPISTRELLO_1]
```

**Stadio 3, rifatto** (senza riferimenti; `--sref`: lo stadio 1 del pipistrello)

```text
adult metal corruption bat monster, huge bat with dark grey fur, its spread wings and legs form a giant monstrous face, the wing membranes are bright hot pink and torn into ragged tatters at the edges like two huge eyes, the long blade-like silver steel finger bones stay whole through the torn membranes, the grey upper edges of the wings like frowning eyebrows, its two hind legs spread below like jaws with two big curved steel claws like fangs, dark red skin between its legs like the inside of a mouth, hooked steel thumb claws, huge pointed ears rimmed with steel, a horseshoe-shaped steel nose leaf, small head, large body, eerie, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, front view, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, lavender, green, umbrella, robot, fine details, soft shading, painterly, thin outline --sref [LINK_PIPISTRELLO_1]
```

**Cosa guardare:** allo stadio 2 si vedono orecchie bordate d'acciaio, foglia nasale e artiglio del pollice? Allo stadio 3, visto di fronte, si legge la faccia (due occhi rosa, sopracciglia grigie, bocca con le zanne)? Le membrane sono a brandelli e le dita intere? Il rosa non vira al viola?

**Stadio 3 nuovo (2026-12-26):** generato da Davide col prompt qui sopra, al posto del vecchio `pipistrello_3`. Ali a brandelli con le dita d'acciaio intere e due fori ovali come occhi, orecchie d'acciaio, artigli a uncino, zanne. Il corpo era **rosso-arancio**, colore del Fuoco: su scelta di Davide lo script lo gira sul **rosa scuro** della Corruzione (`set_hue` 338, più scuro), le ali restano rosa acceso. Grandezza 1,6.

**Stadio 2, seconda versione (Davide, 2026-12-26).** Davide: "è semplicemente un pipistrello con le ali, non cresce in altro modo; serve che qualcosa anche della sua fisionomia cambi". Scelto da Davide fra tre strade (a quattro zampe come il vampiro, appeso a testa in giù, muso e testa): **cambiano la testa e il corpo**. Resta in volo, ma:

- **orecchie più grandi del corpo**, bordate d'acciaio (lo stadio 1 le ha grandi, lo stadio 3 d'acciaio: lo stadio 2 le porta all'eccesso);
- la **foglia nasale d'acciaio grande**, che occupa il muso;
- **muso lungo e appuntito**, bocca aperta con le zanne d'acciaio (le zanne dello stadio 3);
- **corpo lungo e magro**, zampe lunghe: non più la palla di pelo dello stadio 1 (nei `--no` *round body, chubby*).
- **Si aggiunge, non si toglie** (regola 14): dal prompt di prima restano pelo grigio scuro, ali aperte con le dita-lama d'acciaio e la pelle grigio scuro, l'artiglio del pollice a uncino, gli artigli d'acciaio ai piedi, la macchia rosso scuro sul petto, gli occhi grandi.

**Stadio 2, seconda versione** (senza riferimenti; `--sref`: lo stadio 1 del pipistrello)

```text
young metal bat monster, lean bat with a long slim body and long thin legs, dark grey fur, flying with its wings spread wide, long blade-like shiny silver steel finger bones stretching thin dark grey wing membranes, a hooked steel thumb claw at the bend of each wing, enormous pointed ears bigger than its body rimmed with shiny steel, a large horseshoe-shaped steel nose leaf covering its snout, a long pointed muzzle with an open mouth showing sharp steel fangs, sharp steel claws on its feet, a small dark red patch on its chest, big eyes, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, blue, purple, pink, green, umbrella, robot, armor, round body, chubby, fine details, soft shading, painterly, thin outline --sref [LINK_PIPISTRELLO_1]
```

**Cosa guardare:** le orecchie sono più grandi del corpo? Il muso è lungo, con la foglia nasale e le zanne d'acciaio? Il corpo è magro e allungato, non più tondo? Messo fra lo stadio 1 e il 3, il pipistrello cresce anche nella faccia e nel corpo, non solo nelle ali?

**Stadi 2 e 3 nuovi, seconda coppia (2026-12-26):** generati da Davide nello stesso stile, al posto del vecchio `pipistrello_2` e dello stadio 3 importato poco prima.
- **Stadio 2:** pelo grigio scuro, orecchie bordate d'acciaio, foglia nasale d'acciaio, bocca aperta con le zanne, dita d'acciaio con l'uncino del pollice, artigli d'acciaio ai piedi, petto rosso scuro. Le orecchie non sono più grandi del corpo e il corpo non è magro come chiedeva il prompt, ma la testa cambia rispetto allo stadio 1. Grandezza 1,3.
- **Stadio 3:** la faccia ora si legge: le due ali rosa con un occhio rosso ciascuna, le sopracciglia grigie scure, la foglia nasale d'acciaio in mezzo, la bocca larga con le zanne d'acciaio; membrane a brandelli, dita d'acciaio intere con le giunture. I riflessi arancio-salmone sono girati sul rosa (`set_hue` 348). Grandezza 1,6.

---

## 20. Corruzione → Acqua — Axolotl, rifatto come Xolotl (2026-12-26)

### L'idea: il mostro che non cresce mai

Proposta di Claude, scelta da Davide il 2026-12-04. L'axolotl vero **non fa la metamorfosi**: resta per sempre con le branchie da larva, e può avere **zampe in più** ([Northeastern](https://news.northeastern.edu/?p=95233), [PMC 2014](https://pmc.ncbi.nlm.nih.gov/articles/PMC4346137)). È **rosa**, il colore della Corruzione, e usa la sua deformità invece di subirla (come dice `DESIGN.md` degli alleati di Corruzione). Allo stadio 2 arriva l'Acqua, la memoria: **le branchie diventano acqua che scorre**.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un axolotl piccolo, basso, sei zampette | Un axolotl più lungo, coda con la pinna | Un axolotl grande con otto zampe e una corona di branchie |
| **Corruzione** | Corpo rosa acceso, sei zampe, sorriso largo | Sei zampe | Otto zampe |
| **Acqua** | — | Le branchie sono rivoli d'acqua blu | Branchie enormi d'acqua blu come una corona; coda d'acqua |
| **Racconto** | Carino, ma qualcosa non torna | Ricorda l'acqua | Il bambino che non è mai cresciuto, e non ne ha bisogno |

- **Postura:** sempre basso a terra, si allunga.
- **Rosa acceso** (la Corruzione), non rosa pallido: si perderebbe nello sfondo. Niente viola né lilla.
- **Somiglianze** (controllate il 2026-12-04, come sopra): Wooper e Quagsire (axolotl azzurro con branchie viola), Mudkip (branchie arancioni a stella), Toxolotl e Noxolotl di Temtem, Upamon di Digimon. Nessun axolotl rosa coi mostri dei giochi controllati; il più noto al pubblico è quello di Minecraft (non verificato con le ricerche). Zampe in più e branchie d'acqua sembrano libere.
- **Le zampe in più** devono sembrare sue, non attaccate: se escono storte in modo brutto, si toglie il numero e si scrive *extra legs*.

**Stadio 1** (senza riferimenti)

```text
baby corruption axolotl monster, small bright pink axolotl with six stubby legs, frilly feathery pink gills on both sides of its head, a wide smile, big dark eyes, standing low, oversized head, cute but slightly unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, lavender, blue, water, yellow, green, red --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young corruption water axolotl monster, bright pink axolotl with six legs, its feathery gills have become flowing streams of blue water, a long finned tail, big dark eyes, standing low, cute but slightly unsettling, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, lavender, yellow, green, red --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult corruption water axolotl monster, large bright pink axolotl with eight legs, huge flowing gills of blue water spreading like a crown around its head, a long finned tail of blue water, small head, large body, standing low, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, lavender, yellow, green, red --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** le zampe in più si contano? Allo stadio 2 le branchie sono d'acqua? È rosa acceso e non viola?


### Rifatta: Xolotl, il dio dei mostri nascosto nell'axolotl (Davide, 2026-12-26)

**Perché si rifà.** Davide: "va rifatto". Analisi di Claude sugli sprite: la sagoma è sempre la stessa (un axolotl basso a quattro zampe), lo stile cambia fra uno stadio e l'altro, le zampe in più quasi non si leggono; e il concetto "il mostro che non cresce mai" si scontra con la regola 9 (ogni stadio cambia la sagoma).

**La nuova idea** (proposta di Claude, scelta da Davide il 2026-12-26). Il mito vero: per gli Aztechi **Xolotl** era il dio dei mostri, delle deformità e della morte, spesso con la testa di cane; per non essere sacrificato fuggì trasformandosi in mais, poi in agave, e infine nell'**axolotl**, nell'acqua, dove fu preso ([World History Encyclopedia](https://www.worldhistory.org/Xolotl/), [Wikipedia](https://en.wikipedia.org/wiki/Xolotl), [History.com](https://www.history.com/articles/axolotl-ancient-aztec-mythology)). Il cane nudo messicano, lo *xoloitzcuintli*, porta il suo nome. Eccezione alla regola "niente folklore", come falena, sfinge, elefante e rana.

**Scelta di Davide: lo stadio 1 resta quello di prima** (l'axolotl rosa, `axolotl_1`). Il racconto si legge al contrario del mito: il piccolo axolotl è il dio nascosto; crescendo il dio viene fuori. La **Corruzione** è il dio dei mostri, la deformità di un cane su un corpo d'anfibio; l'**Acqua** arriva allo stadio 2 e prende le branchie (e allo stadio 3 la coda).

| | Stadio 1 (piccolo, già fatto) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Un axolotl rosa, carino: qualcosa non torna | Il dio comincia a vedersi | Il dio dei mostri, fiero |
| **Il corpo** | Axolotl rosa acceso, branchie piumate, occhi tondi, sorriso largo, coda con la pinna | Più lungo, a testa alta; spuntano **orecchie da cane** appuntite e il muso si allunga; zampe palmate | Grande, ritto sulle quattro zampe, testa alta: **testa da cane fiera** con orecchie alte e muso lungo, sul corpo d'axolotl |
| **Branchie** | Piumate, rosa | **Rivoli d'acqua blu** | Una **corona** di grandi branchie d'acqua dietro la testa |
| **Coda** | Rosa con la pinna | Rosa con la pinna | **Coda-pinna d'acqua** |
| **Sagoma da nera** | Un axolotl basso | Un axolotl con le orecchie da cane, testa alta | Un cane fiero con la corona di branchie e la coda lunga |
| **Acqua** | — | Le branchie | Le branchie e la coda |

- **Si aggiunge, non si toglie** (regola 14): rosa acceso, occhi tondi, sorriso largo, branchie, zampe e coda con la pinna dello stadio 1 restano in tutti e tre; a ogni stadio si aggiunge il cane.
- **Niente ornamenti aztechi** (copricapi, gioielli, oro): sono oggetti e porterebbero lontano dalla creatura (regola 3). Niente nomi del mito nel prompt.
- **Colori:** rosa acceso (Corruzione), mai viola né lilla; branchie e coda d'acqua blu dallo stadio 2; niente bianco grande.
- **Somiglianze:** Wooper e Quagsire (axolotl azzurri), Mudkip; il cane: Lycanroc, Houndoom. Un axolotl con la testa da cane e la corona d'acqua sembra libero.
- **Come si generano:** stadio 2 con **lo stadio 1 come riferimento** (Edit Model), così resta la stessa creatura; stadio 3 con **lo stadio 2 come riferimento**. Se uno stadio cambia troppo poco, si rifà senza riferimenti (punto 4 della procedura).

**Stadio 2** (riferimento: lo stadio 1)

```text
young corrupted water axolotl monster, long pointed dog ears growing from its head, a longer dog-like muzzle with a wide smile, its feathery gills turned into flowing streams of blue water, longer pink body, webbed paws, a pink finned tail, standing on four legs with its head raised, bright pink skin, big round eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, lilac, white, yellow, green, red, orange, fur, hair, collar, jewelry, ornaments --sref [LINK_STILE]
```

**Stadio 3** (riferimento: lo stadio 2)

```text
adult corrupted water axolotl monster, a proud dog head with tall pointed ears and a long muzzle on a big pink axolotl body, a crown of large blue water gills flowing behind its head, a long finned tail made of flowing blue water, webbed paws, standing tall on four strong legs with its head held high, wide smile, bright pink skin, fierce round eyes, large body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, lilac, white, yellow, green, red, orange, fur, hair, gold, jewelry, headdress, ornaments, skeleton --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** è ancora la stessa creatura dello stadio 1 (rosa, occhi tondi, sorriso)? Allo stadio 2 ci sono le orecchie da cane e le branchie d'acqua? Allo stadio 3 la testa è da cane fiero, con la corona di branchie e la coda d'acqua? Niente viola, niente ornamenti, niente pelo?


### Forme scelte (2026-12-26)

Davide ha generato due immagini e le tiene **così come sono** ("l'axotol va bene così com'è"): **senza il cane** di Xolotl. Il mito resta come racconto (il dio che si nasconde nell'axolotl e non si fa vedere del tutto); nello sprite la Corruzione si legge dal **ghigno** che cresce: sorriso carino allo stadio 1, bocca chiusa e occhi neri allo stadio 2, un ghigno pieno di denti allo stadio 3.

- **Stadio 1:** quello di prima (`axolotl_1`).
- **Stadio 2:** branchie fatte di rametti d'acqua blu, coda con la pinna d'acqua, rosa acceso (`axolotl_2`, nuovo).
- **Stadio 3:** una corona enorme di branchie d'acqua che scorre, coda tutta d'acqua, ghigno coi denti (`axolotl_3`, nuovo). Grandezza 1,45.
- Niente correzioni di colore: il rosa dei tre stadi è già vicino. Tolte le vecchie correzioni degli stadi 2 e 3, fatte per le immagini di prima.

---

## 21. Acqua → Natura — Cavalluccio marino (proposta, 2026-12-04)

**Stadio 3 ridisegnato (approvato da Davide il 2026-12-28, vale questo):** corpo di steli intrecciati attorno alle scaglie blu, fiore azzurro sul dorso, foglie lunghe e separate, stami in testa, coda a spirale ben visibile. Originale in `art/concept/bozze/restyling/`. Dove il testo sotto descrive il terzo stadio di prima, vale questa riga.

### L'idea: il cavalluccio diventa un'alga in fiore

Proposta di Claude, scelta da Davide il 2026-12-04. Il **drago foglia**, parente vero del cavalluccio, è coperto di appendici a foglia che servono solo a mimetizzarsi tra le alghe ([National Geographic](https://www.nationalgeographic.com/animals/fish/l/leafy-sea-dragon/), [Oceana](https://oceana.org/marine-life/leafy-seadragon/)). Il nostro cavalluccio fa lo stesso: allo stadio 2 arriva la Natura e **gli spuntano foglie dappertutto**; allo stadio 3 **è un'alga in fiore**.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un cavalluccio piccolo, coda arricciata | Un cavalluccio coperto di foglie | Un'alga in fiore a forma di cavalluccio |
| **Acqua** | Corpo blu, musetto tondo, pinna sulla schiena | Corpo blu sotto le foglie | Musetto e occhi blu |
| **Natura** | — | Fronde verdi su corpo e coda | Il corpo è alga verde, fronde lunghe che fluttuano, fiorellini azzurri e bianchi |
| **Racconto** | Un cavalluccio curioso | Si traveste da alga | È diventato il giardino in cui si nascondeva |

- **Postura in una direzione sola:** sempre dritto, a S, fluttua; cresce in altezza.
- **Nel prompt non c'è la parola *seadragon*** (regola 3: chiamerebbe un altro animale).
- **Somiglianze** (controllate il 2026-12-04, come sopra): **Skrelp e Dragalge**, il rischio più forte di questo giro: Dragalge è basato proprio sul drago foglia, viola con bordi neri e pinne da alga secca ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Dragalge_(Pok%C3%A9mon))). Poi Horsea, Seadra e Kingdra (cavallucci azzurri col ventre crema). Per questo nei prompt: blu intenso senza ventre crema, alghe verdi vive e fiorite, mai scure o marce (nei `--no`).
- **Fiori azzurri e bianchi, piccoli**: rosa, giallo e rosso sono di altri elementi.

**Stadio 1** (senza riferimenti)

```text
baby water seahorse monster, small deep blue seahorse with a curled tail, a little round snout, a small fin on its back, big round eyes, floating upright, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, green, leaves, yellow, purple, pink, red, cream belly --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young water nature seahorse monster, blue seahorse floating upright with a curled tail, bright green living leafy fronds sprouting all over its body and tail, big eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, red, cream belly, dark kelp, brown --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult water nature seahorse monster, large seahorse whose body has become flowering green seaweed, long leafy green fronds trailing from its body, small pale blue blossoms among the leaves, its blue snout and eyes still visible, floating upright, small head, large body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, red, big white flowers, dark kelp, brown --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** si legge ancora come cavalluccio allo stadio 3? Le foglie arrivano solo allo stadio 2? I fiori sono piccoli e non rosa?

---

## 22. Natura → Fulmine — Cervo (proposta, 2026-12-04)

### L'idea: sotto il velluto delle corna c'è il fulmine

Proposta di Claude, scelta da Davide il 2026-12-04. Le corna del cervo crescono coperte di **velluto**, che poi cade. Qui il velluto è muschio: allo stadio 3 **si stacca, e sotto le corna sono fulmini**, che si ramificano come corna.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Un cerbiatto sulle zampe sottili | Un cervo giovane e snello | Un cervo grande e fiero |
| **Natura** | Pelo verde muschio con macchie chiare, due bottoni di corna coperti di muschio | Corna ramificate tutte coperte di muschio e foglioline | Pelo verde muschio |
| **Fulmine** | — | Corna a saetta gialle e segni gialli sul petto (così è venuto lo sprite; tenuto da Davide il 2026-12-04) | Le corna sono di fulmine (prompt semplificato da Davide il 2026-12-04: la versione col muschio che si stacca veniva confusa) |
| **Racconto** | Un cucciolo nel sottobosco | Le corna crescono | Il velluto cade e si vede cosa c'era sotto |

- **Postura in una direzione sola:** incerto, attento, fiero.
- **Niente marrone** (è della Terra): pelo verde muschio.
- **Somiglianze** (controllate il 2026-12-04, come sopra): **Deerling e Sawsbuck**, cervi d'erba con piante sulle corna che cambiano con le stagioni (foglie, fiori rosa); Xerneas (corna ramificate che brillano a colori); Boltam e Plasmantler di Cassette Beasts (mostro del fulmine con testa e corna di metallo, aspetto non verificato). Per questo sulle corna solo muschio come velluto, niente foglie né fiori (nei `--no`); allo stadio 3 corna di fulmine gialle, non di metallo.
- **Il giallo solo allo stadio 3** (è nei `--no` dei primi due). *Cambiato il 2026-12-04 (Davide): il Fulmine arriva **allo stadio 2**, come nello sprite scelto (corna a saetta gialle, segni gialli sul petto); allo stadio 3 le corna diventano fulmini ramificati col muschio che pende.*

**Stadio 1** (senza riferimenti)

```text
baby nature fawn monster, small fawn with moss-green fur and pale green spots on its back, two tiny antler buds covered in soft green moss, big round eyes, standing on thin wobbly legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, brown, yellow, blue, purple, pink, red, lightning, flowers, leaves on antlers --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young nature deer monster, slim deer with moss-green fur, branching antlers fully covered in soft green moss like velvet, big eyes, standing alert on four legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, brown, yellow, blue, purple, pink, red, lightning, flowers, leaves on antlers --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult nature lightning stag monster, large stag with moss-green fur, its antlers are made of bright yellow lightning, small head, large body, proud stance, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, brown, blue, purple, pink, red --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** il muschio sulle corna nei primi due? Allo stadio 3 le corna sono fulmini e il muschio pende? Il pelo è verde e non marrone?

---

## 23. Fulmine → Aria — Scoiattolo volante (proposta, 2026-12-04)

### L'idea: l'elettricità statica lo solleva, poi impara a planare

Richiesta di Davide ("una cosa ispirata a Emolga"), forma proposta da Claude e scelta da Davide il 2026-12-04. Lo stesso animale di Emolga, lo scoiattolo volante ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Emolga_(Pok%C3%A9mon))), ma lontano dal suo aspetto: **niente corpo bianco con le guance gialle**. Allo stadio 1 non vola: ha il **pelo ritto per l'elettricità statica**. Allo stadio 2 arriva l'Aria e **la membrana per planare è una nuvola**; allo stadio 3 è un nuvolone.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Uno scoiattolo tondo seduto sulle zampe dietro | Uno scoiattolo ritto sulle zampe dietro, zampe davanti alzate, la membrana aperta come un mantello (posa cambiata da Davide il 2026-12-04: quella in volo a Midjourney non viene) | Uno scoiattolo grande dentro un nuvolone |
| **Fulmine** | Pelo grigio temporale tutto ritto, coda gonfia, scintille gialle | Scintille gialle nel pelo | Piccoli fulmini gialli dentro la nuvola |
| **Aria** | — | Membrana di nuvola sottile azzurrina tra le zampe | Membrana enorme di nuvolone azzurrino, cavalca il vento |
| **Racconto** | Un batuffolo carico di scosse | Il primo volo | Porta il temporale con sé |

- **Postura in una direzione sola:** seduto, poi ritto con la membrana aperta, poi in volo.
- **Per stare lontani da Emolga, Pachirisu e Pikachu:** pelo grigio scuro, niente bianco, niente guance colorate, niente corpo giallo (nei `--no`).
- **Somiglianze** (controllate il 2026-12-04, come sopra): Emolga (bianco, guance gialle, membrana nera sopra e gialla sotto, coda nera a zigzag), Pachirisu (bianco con una striscia azzurra, coda enorme a spuntoni, guance gialle), Thundurus (cavalca una nuvola), Altaria (ali di nuvola bianca come cotone). La nostra strada (grigio temporale, niente guance, nuvola temporalesca azzurrina) è lontana: va tenuta così.
- **La nuvola è azzurrina col contorno scuro**: bianca si perderebbe nello sfondo.

**Stadio 1** (senza riferimenti)

```text
baby lightning squirrel monster, small round squirrel with dark storm-grey fur standing on end with static electricity, a huge puffed-up tail, tiny yellow sparks crackling in its fur, big round eyes, sitting up on its hind legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, white body, yellow body, cheek pouches, red cheeks, yellow cheeks, wings, membrane, blue, purple, pink, green --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young lightning air flying squirrel monster, slim squirrel with dark storm-grey fur and small yellow sparks, standing up on its hind legs with its front paws raised, a gliding membrane of thin pale sky-blue cloud stretched from its arms to its legs like a cape, big eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, white body, yellow body, cheek pouches, red cheeks, yellow cheeks, feathered wings, purple, pink, green, white cotton cloud --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult lightning air flying squirrel monster, large squirrel with dark storm-grey fur, a huge gliding membrane of billowing pale sky-blue storm cloud with a thick dark outline, small yellow lightning bolts inside the cloud, riding the wind with its limbs spread, small head, large body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, white body, yellow body, cheek pouches, red cheeks, yellow cheeks, feathered wings, purple, pink, green, white cotton cloud --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** somiglia a Emolga, Pachirisu o Pikachu? Allo stadio 1 non ha la membrana? La nuvola si stacca dallo sfondo?

---

## 24. Aria → Fuoco — Clamidosauro (proposta, 2026-12-04)

### L'idea: il collare che fa vento prende fuoco

Proposta di Claude, scelta da Davide il 2026-12-04. Il clamidosauro vero apre il **collare** di colpo quando è minacciato e **scappa correndo sulle zampe dietro** ([Britannica](https://www.britannica.com/animal/frilled-lizard), [Sydney Zoo](https://sydneyzoo.com/animals/frilled-neck-lizard)). Qui il collare aperto è un **ventaglio che fa vento**; allo stadio 3 arriva il Fuoco e **il collare diventa un anello di fiamme**.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Sagoma** | Una lucertolina a quattro zampe, collare chiuso | Una lucertola che si alza, collare aperto | Una lucertola grande che corre ritta |
| **Aria** | Squame azzurrine, collare chiuso attorno al collo | Il collare aperto come un ventaglio, vortici di vento | Squame azzurrine |
| **Fuoco** | — | — | Il collare è un anello di fiamme rosse e arancio attorno alla testa |
| **Racconto** | Timida | Si fa grande e soffia | Corre col sole attorno alla testa |

- **Postura in una direzione sola:** a quattro zampe, poi si alza, poi corre sulle zampe dietro (come la vera).
- **Squame azzurrine** (l'Aria), col contorno scuro.
- **Somiglianze** (controllate il 2026-12-04, come sopra): Helioptile e Heliolisk (clamidosauro elettrico: giallo con testa nera e collare nero bordato d'arancio, come un sole), Elizamon di Digimon (collare che gira come un'elica), Pyroar (criniera di fuoco). Da evitare: giallo e nero, testa nera, collare che gira; l'anello di fiamme dev'essere fuoco vero, non un sole giallo e nero.
- **Il rosso solo allo stadio 3** (è nei `--no` dei primi due).

**Stadio 1** (senza riferimenti)

```text
baby air frilled lizard monster, small slim lizard with pale sky-blue scales, a large frill folded closed around its neck like a collar, a long thin tail, big round eyes, standing on four legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, red, orange, fire, yellow, purple, pink, green, wings, black head --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young air frilled lizard monster, slim lizard with pale sky-blue scales, its huge frill spread wide open around its head like a fan, swirls of pale wind blowing out from the frill, rearing up on its hind legs, big eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, red, orange, fire, yellow, purple, pink, green, wings, black head --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult air fire frilled lizard monster, large lizard with pale sky-blue scales running upright on its hind legs, its huge open frill is a blazing ring of red and orange flames around its head, long tail held high, small head, large body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow body, black head, black frill, purple, pink, green, wings --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** il collare è chiuso, poi aperto, poi di fuoco? Allo stadio 3 corre ritto? Il corpo resta azzurrino?

### Stadi 2 e 3 rifatti (Davide, 2026-12-26)

**Perché.** Davide: "il due si distingue solo per il collare dalla 1, è poco, e la tre ha lo stesso problema della 2". Negli sprite i tre stadi sono la stessa lucertolina della stessa grandezza: cambia solo il collare (chiuso, aperto, di fuoco).

**Cosa cambia (scelto da Davide): la massa.** Ogni stadio cambia proporzioni.

- **Stadio 2: snello e alto.** In piedi sulle zampe dietro lunghe e sottili, collo lungo, braccia lunghe con gli artigli, coda lunghissima a frusta: un adolescente tutto gambe.
- **Stadio 3: enorme e massiccio.** Zampe dietro grosse e muscolose, petto largo, braccia forti con **artigli grandi**, **testa corazzata** da placche d'osso, coda spessa: corre ritto, e pesa.
- **Si aggiunge, non si toglie** (regola 14): restano squame azzurrine, collare aperto a ventaglio con le stecche, vortici di vento, la macchia blu sotto la gola, mani e piedi blu più scuri; allo stadio 3 il collare di fuoco, la corsa ritta e la coda alta. **Il vento resta anche allo stadio 3, e soffia sulle fiamme**: è la linea Aria → Fuoco.
- **Corpo azzurrino allo stadio 3:** nel vecchio sprite era venuto bianco-rosa; nei `--no` *white body, pale pink body*.
- **Come si genera:** senza riferimenti (la sagoma deve cambiare); `--sref`: lo stadio 1 del clamidosauro.

**Stadio 2, rifatto** (senza riferimenti; `--sref`: lo stadio 1 del clamidosauro)

```text
young air frilled lizard monster, tall slim lanky lizard with pale sky-blue scales standing upright on long thin hind legs, long neck, long arms with small claws, darker blue hands and feet, a very long whip-like tail, its huge frill spread wide open around its head like a fan with pale ribs, swirls of pale wind blowing out from the frill, a small blue throat patch, big eyes, alert expression, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, red, orange, fire, yellow, purple, pink, green, wings, black head, chubby, four legs, fine details, soft shading, painterly, thin outline --sref [LINK_CLAMIDOSAURO_1]
```

**Stadio 3, rifatto** (senza riferimenti; `--sref`: lo stadio 1 del clamidosauro)

```text
adult air fire frilled lizard monster, enormous massive heavy lizard with pale sky-blue scales running upright on thick muscular hind legs, broad chest, big strong arms with large sharp claws, darker blue hands and feet, a small armored head with thick bony plates, a thick long tail held high, its huge open frill is a blazing ring of red and orange flames around its head, swirls of pale wind fanning the flames, a small blue throat patch, fierce eyes, huge heavy body, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow body, black head, black frill, white body, pale pink body, purple, pink, green, wings, slim, fine details, soft shading, painterly, thin outline --sref [LINK_CLAMIDOSAURO_1]
```

**Cosa guardare:** messi in fila, i tre stadi hanno proporzioni diverse (lucertolina, adolescente tutto gambe, bestione)? Allo stadio 3 corre, con la testa corazzata e gli artigli grandi? Il corpo è azzurrino? Il vento soffia ancora sul fuoco?

**Stadio 3 nuovo (2026-12-26):** generato da Davide col prompt dello stadio 3, al posto del vecchio `clamidosauro_3`. È un bestione muscoloso con la testa corazzata a placche, gli artigli grandi, la coda spessa e l'anello di fuoco, e il vento chiaro che soffia sulle fiamme. **Davide tiene il vecchio stadio 2**, quindi il prompt dello stadio 2 qui sopra resta solo come proposta. Nel ritaglio: ritaglio per colore (soglia 6) perché la testa grigio chiaro e i vortici chiari venivano tolti insieme allo sfondo; cancellata l'ombra verde sotto i piedi. Grandezza 1,45. Da sapere: il corpo è più bianco-lavanda che azzurrino, e l'occhio è chiaro e si vede poco.

---

## Il quarto giro: altre 8 linee che prendono il secondo elemento evolvendo (2026-12-06)

Chiesto da Davide il 2026-12-05 ("altre 8 linee"). Stesso tipo del terzo giro: si nasce con un elemento e si prende il secondo evolvendo; il secondo elemento **prende una parte sola del corpo** (Davide, 2026-12-06). Gli animali li ha scelti Davide fra le proposte di Claude (la 29 l'ha lasciata a Claude: "trova altre idee").

**Rifatte due volte, e si rifanno ancora (2026-12-07).** La prima stesura (provato l'ippopotamo) era "animale + elemento": stessa sagoma ingrandita, cambi senza logica ("è un semplice ippopotamo con del fuoco dentro, non è un'idea di design"). La seconda stesura (2026-12-06, scritta da Claude senza passare da Davide) ha fatto lo stesso errore in un altro modo: **ogni animale diventava un oggetto** (vaso, battello, lanterna, lama), un gioco di parole senza un motivo dentro la creatura. Davide l'ha bocciata tutta: "mancano completamente di logica". Da qui **le linee si fanno una alla volta insieme a Davide**: Claude spiega l'idea, perché e come cambia ogni stadio, Davide decide, e solo dopo si scrivono i prompt. Fatte: 25, 26b, 27, 29; rifatte dopo la bocciatura: 28, 30, 31, 32 (2026-12-07/08). **Il quarto giro è completo** (26a, l'ippopotamo, resta da parte). **Bocciate dopo averle generate (Davide, 2026-12-07): 28a, 28b, 30, 31, 32**, da rifare una alla volta; la 28 rifatta come formica corazzata (fatta il 2026-12-08, il bradipo non si rifà). La lucciola (32) perché partiva dalla larva allungata e poi diventava "un insetto innaturale senza senso, mezzo lombrico". Le due stesure sono nella storia di git (commit `c6fea3f` e `8ffe848`).

**Le coppie** (proposta di Claude, tenuta da Davide): delle 12 coppie mai usate se ne prendono 8, in due giri chiusi (Terra → Acqua → Fuoco → Natura → Terra; Corruzione → Aria → Metallo → Fulmine → Corruzione); ogni elemento fa da primo una volta e da secondo una volta. Restano libere Fuoco/Fulmine, Acqua/Aria, Terra/Corruzione, Natura/Metallo.

| # | Linea | L'idea in una frase | Nasce → prende | Quando | Parte che prende | Reazione |
| --- | --- | --- | --- | --- | --- | --- |
| 25 | Elefante d'argilla (fatta, 2026-12-07) | l'elefantino d'argilla che, tornando all'acqua, non si scioglie ma ne viene sostenuto | Terra → Acqua | stadio 3 | vestiti, zanne e terzo occhio, d'acqua (eccezione voluta da Davide) | Sabbie mobili |
| 26a | Ippopotamo a pelo d'acqua (approvata, 2026-12-07) | l'ippopotamo è la linea fra l'acqua e il sole: sotto è acqua, quello che esce brucia | Acqua → Fuoco | stadio 2 | la parte sopra la linea | Vapore |
| 26b | Pesce palla dagli aculei di fuoco (fatta, 2026-12-07) | il veleno nascosto è fuoco negli aculei: più si gonfia, più si alzano e bruciano | Acqua → Fuoco | stadio 2 (braci già allo stadio 1) | gli aculei | Vapore |
| 27 | Upupa (fatta, 2026-12-07) | la fiamma che sboccia | Fuoco → Natura | stadio 3 | la cresta | Incendio |
| 28 | Formica corazzata (fatta, 2026-12-08) | la natura che si indurisce in pietra: il guscio verde si fa corazza crescendo | Natura → Terra | stadio 2 | la corazza (schiena, spine, calotta della testa); allo stadio 3 anche le mandibole | Radici |
| 29 | Cuculo (fatta, 2026-12-07) | il pulcino impostore che si traveste da rapace | Corruzione → Aria | stadio 3 | le ali | Ritorno |
| 30 | Martin pescatore (fatta, 2026-12-08) | l'azzurro che non è un colore: dalle guaine all'azzurro, poi all'acciaio a specchio | Aria → Metallo | stadio 3 | schiena e ali | Affilatura |
| 31 | Istrice (fatta, 2026-12-08) | il mito che diventa vero: gli aculei induriti in acciaio, poi scagliati come saette | Metallo → Fulmine | stadio 3 | tutti gli aculei | Calamita |
| 32 | Lucciola (fatta, 2026-12-07) | la luce che impara a mentire: dal richiamo all'esca | Fulmine → Corruzione | stadio 3 | la luce dell'addome | Fermo immagine |

Per 26 e 28 Davide voleva vedere **tutte e due** le idee: per la 26 ha scelto il pesce palla; per la 28, rifatta, tiene solo la formica (2026-12-08).

**Per tutti i prompt:** il tratto che sporge (regola 13) sta subito dopo l'animale, con la misura; il colore del secondo elemento è nei `--no` fino al suo stadio; niente viola (è dell'orda); niente parti grandi bianche o grigio chiaro senza contorno scuro. L'idea ("vaso", "battello", "lanterna", "lama") **non si scrive mai nel prompt** (regola 3): si descrivono le parti del corpo che la fanno vedere. Le somiglianze sono controllate il 2026-12-06 su estratti di ricerca (le pagine dei wiki non si aprono da qui). Le zone e il resto della scheda si decidono dopo, in `MOSTRI.md`.

---

## 25. Terra → Acqua — Elefante d'argilla (fatta, 2026-12-07)

### L'idea: nato dall'argilla, torna all'acqua, e l'acqua lo regge

Idea di Davide ("e se l'ispirazione fosse più verso Ganesha? l'acqua potrebbe diventare ciò che compone un suo trono"), sviluppata con Claude e approvata il 2026-12-07. Al posto della seconda stesura (l'elefante che diventa un vaso), bocciata.

**Da dove viene la logica.** Nel racconto più diffuso Parvati modella un bambino con la pasta o la terra che si toglie dal corpo e gli dà vita (le versioni cambiano: curcuma, argilla, terra; [Britannica](https://www.britannica.com/topic/Ganesha), [Wikipedia](https://www.Wikipedia.com/wiki/Mythological_anecdotes_of_Ganesha)). Alla fine della festa di Ganesh Chaturthi la statua d'argilla viene immersa in un fiume o nel mare (*visarjan*) e torna all'acqua da cui veniva l'argilla ([Hindu Blog](https://www.hindu-blog.com/2018/09/symbolism-of-ganapati-visarjan-why-is.html), [Free Press Journal](https://www.freepressjournal.in/lifestyle/why-does-ganpati-bappa-return-on-anant-chaturdashi-know-the-significance-of-visarjan)). Ganesha è spesso seduto su un trono a forma di loto ([Met Museum](https://metmuseum.org/en/art/collection/search/39003)), e il loto nasce dall'acqua. Quindi Terra → Acqua è il ciclo di questa figura: nata dall'argilla, restituita all'acqua. Allo stadio 3 l'acqua non lo scioglie: lo sostiene, come un seggio.

**Quanto vicino a Ganesha** (deciso da Davide il 2026-12-07, su proposta di Claude): si prende la **struttura** (argilla che torna all'acqua, postura seduta e solenne, seggio a petali, pancia tonda), **non i segni che lo identificano**: niente quattro braccia, zanna spezzata, topo, corona, gioielli, dolcetti. Il motivo: è un dio venerato oggi, e nel gioco i mostri compaiono anche corrotti, come nemici dell'orda; ci sono precedenti di proteste per divinità indù nei videogiochi (SMITE, 2012: [PC Gamer](https://www.pcgamer.com/hindu-leader-requests-removal-of-dieties-from-smite-hi-rez-declines/), [Kotaku](https://kotaku.com/hindu-group-wants-religious-arena-combat-game-pulled-fr-5930588)).

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Appena modellato: un elefantino d'argilla nudo | La statua finita: vestita, con zanne e segno in fronte, tutto d'argilla | Torna all'acqua e ne esce più grande, vestito d'acqua |
| **Sagoma da nera** | Piccolo, in piedi su due zampe, pancia tonda, orecchie larghe quanto il corpo | Più alto e più grosso; il panno in vita lo allarga, davanti sporgono due zanne corte | Molto più grande e massiccio, seduto; davanti sporgono due zanne lunghe a spirale, addosso panneggi d'acqua che scendono |
| **Cosa cambia e perché** | — | Viene vestito: fascia, panno, zanne e il segno del terzo occhio, scolpiti nell'argilla (le statue di Ganesha hanno vestiti e segni modellati nell'argilla) | L'argilla torna all'acqua e non si scioglie: le stesse parti diventano d'acqua e crescono (il panno si allunga fino a terra, le zanne si allungano, l'occhio si apre) |
| **Acqua** | — | — | Vestiti e decorazioni, due zanne a trivella e un terzo occhio in fronte, tutti d'acqua (il seggio: due prove, vedi sotto) |

- **Tratto che sporge:** le orecchie enormi e tonde, larghe quanto il corpo, allo stadio 1. **Cambiato da Davide il 2026-12-26:** le orecchie si rimpiccioliscono fino a sparire mentre si apre il terzo occhio (vedi "Stadi 2 e 3 rifatti").
- **Argilla:** ocra-marrone liscia (la Terra), con lievi segni di pressione delle mani: è stato modellato. Non arancio terracotta, che è del Fuoco.
- **Postura:** in piedi su due zampe in tutti e tre gli stadi (Davide, 2026-12-07: lo stadio 1 è uscito in piedi e va bene così); cresce in altezza e in mole.
- **Lo stadio 2 prepara il 3** (idea di Claude, approvata da Davide il 2026-12-07): vestiti, zanne e terzo occhio ci sono già, ma d'argilla, corti e rigidi; allo stadio 3 diventano d'acqua. La forma resta, cambia la materia, come la lana dell'agnello (linea 17).
- **Prove del 2026-12-07:** stadio 1 (in piedi, marrone) e stadio 3 prova C (vestiti, zanne a uncino e terzo occhio d'acqua). Lo stadio 3 è uscito arancio-rosso, quasi terracotta, mentre lo stadio 1 è marrone: l'arancio è del Fuoco, il colore da tenere è ancora da decidere con Davide.
- **Zanne solo allo stadio 3, d'acqua e a spirale** (Davide, 2026-12-07): negli stadi 1 e 2 niente zanne. Allo stadio 3 due zanne intere (mai una spezzata, che è il segno di Ganesha), di acqua che gira a spirale e finisce a punta. Le zanne di Donphan, l'elefante di terra dei Pokémon, sono bianche e normali ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Phanpy_(Pok%C3%A9mon))).
- **Stadio 3 deciso da Davide il 2026-12-07:** "più grande, decorazioni di vestiti fatti d'acqua, zanne a trivella d'acqua e terzo occhio d'acqua". Qui l'Acqua prende **più parti** (vestiti, zanne, terzo occhio): un'eccezione alla regola "una parte sola", voluta da Davide.
- **Il seggio d'acqua** (domanda ancora aperta: Davide non l'ha nominato per lo stadio 3). Due prove: **C** senza seggio, solo le cose chieste da Davide; **D** con anche il seggio a petali. La D ha quattro dettagli: Midjourney ne tiene 2 o 3 (regola 2) e può perderne uno.
- **Terzo occhio:** nell'iconografia indù il terzo occhio in fronte è soprattutto di Shiva, il padre di Ganesha; a volte compare anche su Ganesha, ma non è un segno fisso ([Encyclopedia.com](https://encyclopedia.com/environment/encyclopedias-almanacs-transcripts-and-maps/iconography-hindu-iconography), [Wikipedia](https://www.wikipedia.com/wiki/Ganesh)). Qui è fatto d'acqua, come le zanne. Le vecchie prove A e B (seggio a parte, o parte bassa del corpo d'acqua) sono nella storia di git (commit `05770e7`).
- **Nei prompt** non si scrivono "trono", "loto", "fiore" (regola 3): si descrivono le onde arricciate come petali aperti.

**Stadio 1** (senza riferimenti)

```text
baby earth elephant monster, very large round ears as wide as its body, small round body of smooth ochre-brown clay with faint hand-pressed marks, short curled trunk, big round eyes, standing on four stubby legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, water, green, yellow, purple, pink, red, orange, grey, tusks, crown, jewelry, extra arms, mouse, rat, sweets --sref [LINK_STILE]
```

**Stadio 2** (Edit Model con lo stadio 1 come riferimento: è la stessa creatura, vestita)

Prima prova (2026-12-07): sagoma giusta (più grande, il panno allarga la vita, segno in fronte), ma fascia e panno sono usciti di stoffa giallo-arancio (colori di Fulmine e Fuoco) e le zanne quasi non si vedono. Prompt corretto qui sotto: i vestiti d'argilla vengono subito dopo l'animale. In alternativa si ridipingono solo i vestiti con l'editor di Midjourney.

```text
young earth elephant monster, its chest sash and short waist wrap are carved from the same dull brown clay as its skin, stiff with carved folds, not fabric, two short stubby clay tusks just sprouting from its mouth, a closed carved slit in the middle of its forehead, very large round ears, round belly, smooth brown clay body with faint hand-pressed marks, trunk curled to one side, big calm eyes, standing upright on two legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, water, green, yellow, purple, pink, red, orange, grey, crown, gold, jewelry, extra arms, mouse, rat, sweets, broken tusk, white tusks, colorful fabric, open third eye, saffron, cloth --sref [LINK_STILE]
```

**Stadio 3, prova C: senza seggio** (senza riferimenti)

```text
adult earth water elephant monster, huge and massive, a third eye of glowing blue water in the middle of its forehead, two long tusks of tightly spiraling blue water with sharp points, draped in flowing clothes made of blue water with a sash across its chest and a wrap around its waist, very large round ears, large round belly, smooth ochre-brown clay body, small head, small serene eyes, sitting upright, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, green, yellow, purple, pink, red, orange, grey, crown, gold, jewelry, extra arms, mouse, rat, sweets, broken tusk, white tusks --sref [LINK_STILE]
```

**Stadio 3, prova D: con il seggio d'acqua** (senza riferimenti)

```text
adult earth water elephant monster, huge and massive, a third eye of glowing blue water in the middle of its forehead, two long tusks of tightly spiraling blue water with sharp points, draped in flowing clothes made of blue water with a sash across its chest and a wrap around its waist, very large round ears, large round belly, smooth ochre-brown clay body, small head, small serene eyes, sitting upright on a wide round seat made of curling blue water waves shaped like big open petals, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, green, yellow, purple, pink, red, orange, grey, crown, gold, jewelry, extra arms, mouse, rat, sweets, broken tusk, white tusks, flower, lotus, cushion --sref [LINK_STILE]
```

### Forme scelte (2026-12-07)

Scelte da Davide il 2026-12-07: stadio 1 (in piedi, marrone caldo), stadio 2 (seconda prova, vestiti d'argilla dello stesso marrone, zanne corte, fessura in fronte), stadio 3 prova C (senza seggio; zanne d'acqua venute a uncino invece che a spirale: vanno bene così). Concept in `art/concept/elefante_1..3.png`, sprite in `art/sprites/`.

**Colori** (Davide, 2026-12-07: "marrone dello stadio 1"): i tre stadi erano usciti con tre marroni diversi (1 marrone caldo, 2 grigio-oliva, 3 arancio-rosso, quasi terracotta). Lo script (`tools/sprite_retouch.json`, voci `elefante_*`) porta l'argilla di 2 e 3 alla tinta dello stadio 1 e toglie i riflessi rosa-lilla e i bordini blu dello stadio 2 (rosa della Corruzione, lilla vicino al viola dell'orda), i bordini blu dello stadio 1 e le ombre viola-bordeaux sotto i vestiti dello stadio 3. L'acqua dello stadio 3 non si tocca.

**Cosa guardare nei risultati:** le tre sagome nere sono diverse (bassa a quattro zampe, pera seduta, figura grande e massiccia con le zanne davanti)? Le orecchie sono enormi in tutti e tre? L'argilla sembra argilla e non pelle grigia? Allo stadio 3 ci sono tutte e tre le cose d'acqua (vestiti, zanne a spirale, terzo occhio)? Se ne manca una, si rigenera mettendo quella all'inizio del prompt. Le zanne sono d'acqua e non d'avorio? Niente corona, gioielli d'oro o braccia in più?

### Stadi 2 e 3 rifatti (Davide, 2026-12-26)

**Perché.** Davide: "credo sia il caso di rifare meglio anche l'elefante". Negli sprite lo stadio 3 è grande quanto lo stadio 2, in piedi e non seduto come diceva la tabella, e l'acqua copre il corpo fino a confonderlo; lo stadio 2 è in uno stile più dettagliato degli altri due, con la faccia corrucciata.

**Cosa cambia (scelto da Davide): crescita e mole.** L'idea resta (argilla che torna all'acqua, la struttura di Ganesha senza i suoi segni).

- **Stadio 2:** più alto e **molto più pesante** dello stadio 1, spalle larghe, zampe grosse; occhi calmi e gentili (via la faccia corrucciata: *angry, frowning* nei `--no`). Nello stile dello stadio 1 (`--sref`).
- **Stadio 3:** **enorme, seduto** a zampe piegate, solenne; torna il **seggio d'acqua a petali** (la vecchia prova D), che allarga la sagoma in basso e dice "l'acqua lo regge"; la pancia e le braccia d'argilla **si vedono**, l'acqua le veste senza coprirle.
- **Si aggiunge, non si toglie** (regola 14): dallo stadio 2 di prima restano fascia e panno d'argilla scolpiti, zanne corte d'argilla, fessura chiusa in fronte, orecchie enormi, pancia tonda, segni delle mani, proboscide di lato, in piedi su due zampe. Dallo stadio 3 di prima restano terzo occhio d'acqua, zanne d'acqua a spirale (a uncino vanno bene, come aveva detto Davide), vestiti d'acqua con fascia e panno, orecchie enormi, pancia tonda, testa piccola, occhi sereni, seduto.
- **Il seggio è il quarto dettaglio d'acqua** (regola 2: Midjourney ne tiene 2 o 3): è messo per primo perché è quello che cambia la sagoma. Se si perde il terzo occhio o le zanne, si rimettono con l'editor.
- **Come si genera:** senza riferimenti (la sagoma deve cambiare); `--sref`: lo stadio 1 dell'elefante.

**Stadio 2, rifatto** (senza riferimenti; `--sref`: lo stadio 1 dell'elefante)

```text
young earth elephant monster, taller and much heavier than a baby, broad shoulders and thick sturdy legs, its chest sash and short waist wrap are carved from the same dull brown clay as its skin, stiff with carved folds, not fabric, two short stubby clay tusks just sprouting from its mouth, a closed carved slit in the middle of its forehead, very large round ears, big round belly, smooth brown clay body with faint hand-pressed marks, trunk curled to one side, big calm gentle eyes, standing upright on two legs, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, water, green, yellow, purple, pink, red, orange, grey, crown, gold, jewelry, extra arms, mouse, rat, sweets, broken tusk, white tusks, colorful fabric, open third eye, saffron, cloth, angry, frowning, fine details, soft shading, painterly, thin outline --sref [LINK_ELEFANTE_1]
```

**Stadio 3, rifatto** (senza riferimenti; `--sref`: lo stadio 1 dell'elefante)

```text
adult earth water elephant monster, enormous and massive, much bigger and heavier than before, sitting upright with its legs folded on a wide round seat made of curling blue water waves shaped like big open petals, a third eye of glowing blue water in the middle of its forehead, two long tusks of tightly spiraling blue water with sharp points, draped in flowing clothes made of blue water with a sash across its chest and a wrap around its waist, its large round smooth ochre-brown clay belly and arms clearly visible, very large round ears, small head, small serene eyes, solemn and calm, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, green, yellow, purple, pink, red, orange, grey, crown, gold, jewelry, extra arms, mouse, rat, sweets, broken tusk, white tusks, flower, lotus, cushion, standing, angry, frowning, fine details, soft shading, painterly, thin outline --sref [LINK_ELEFANTE_1]
```

**Cosa guardare:** messi in fila, i tre stadi crescono (piccolo, robusto, enorme)? Lo stadio 2 è nello stile dello stadio 1, con gli occhi calmi? Lo stadio 3 è seduto sul seggio d'acqua a petali, con la pancia d'argilla che si vede? Ci sono terzo occhio e zanne d'acqua? L'argilla è marrone, non arancio?

**Stadi 2 e 3 nuovi (2026-12-26):** generati da Davide, al posto dei vecchi `elefante_2` ed `elefante_3`.
- **Stadio 2:** un bestione d'argilla in piedi, spalle enormi, braccia lunghe, pancia tonda, zanne corte, panno in vita, proboscide alzata. Cresce davvero rispetto allo stadio 1. Era grigio-oliva: lo script lo porta al marrone (`set_hue` 20, più saturo), le zanne chiare non si toccano. **Rispetto al prompt mancano** le orecchie enormi (il tratto della linea), la fascia sul petto e la fessura in fronte; i pixel sono più grossi degli altri due.
- **Stadio 3:** enorme, seduto a gambe incrociate sul seggio d'acqua a onde arricciate, terzo occhio d'acqua acceso, zanne d'acqua a ricciolo, vestiti d'acqua con la fascia e il panno, pancia d'argilla ben visibile. Marrone portato alla tinta dello stadio 1 come il 2. Anche qui **le orecchie enormi quasi non si vedono**. Grandezza 1,45.

**Le orecchie che spariscono (idea di Davide, 2026-12-26).** Davide: "facciamo che si rimpiccioliscono le orecchie fino a sparire perché sbuca un altro occhio, come se per acquisire un senso ne avesse perso un altro". Stadio 1 orecchie enormi, stadio 2 orecchie più piccole e tonde, stadio 3 niente orecchie e il terzo occhio d'acqua aperto. Si lega anche al vero: l'elefante usa le grandi orecchie soprattutto per disperdere il calore, e una creatura che torna all'acqua non ne ha più bisogno. Il tratto della linea non sono più le orecchie in tutti gli stadi, ma il **passaggio dalle orecchie all'occhio**.

**Stadio 2, seconda immagine (2026-12-26):** la stessa di prima con due orecchie tonde di media grandezza aggiunte da Davide con l'editor; sostituisce quella senza orecchie. Stesso ritocco del colore. Facoltativo: la fessura chiusa in fronte (l'occhio che sta per spuntare) non c'è; si può aggiungere con l'editor (`a closed carved slit in the middle of its forehead`). Lo stadio 3 resta com'è: le orecchie che non si vedono ora sono volute.

---

## 26a. Acqua → Fuoco — Ippopotamo a pelo d'acqua (idea approvata da Davide, 2026-12-07)

### L'idea: l'ippopotamo è la linea fra l'acqua e il sole; quello che sta sotto è acqua, quello che esce brucia

Idea di Claude, approvata da Davide il 2026-12-07 ("sì, proviamo"). Prima erano state bocciate tre idee: il fuoco nella bocca, l'ippopotamo-battello, e il guardiano con la torcia ispirato a Taweret (Davide: "non mi piace, va ripensato un concept che fonda bene un ippopotamo, elemento acqua ed elemento fuoco").

**Da dove viene la logica.** L'ippopotamo passa il giorno in acqua con fuori solo occhi, orecchie, narici e un po' di schiena; la sua pelle al sole si secca e si screpola in fretta, e per proteggerla trasuda un liquido che all'aria diventa rosso ([National Geographic](https://www.nationalgeographic.com/animals/mammals/facts/hippopotamus), [San Diego Zoo](https://ielc.libguides.com/sdzg/factsheets/hippopotamus/behavior), [Nature](https://www.nature.com/articles/429363a)). Per lui l'acqua è dove sta bene e il sole è quello che lo brucia. Nel mostro quella **linea di galleggiamento** si vede sul corpo: sotto è acqua, quello che esce al sole diventa fuoco, e dove si toccano c'è una fascia di **vapore** (la sua reazione). Ogni stadio è il mostro che esce un po' di più dall'acqua.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Sott'acqua: spuntano solo occhi, orecchie e narici | Affiora: è fuori a metà | Al sole: la parte fuori dall'acqua brucia |
| **Sagoma da nera** | Una cupola su un mulinello (niente zampe), con tre coppie di bozzi in cima | In piedi su quattro zampe, più grande | Massiccio, con una cresta di fiamme che lo alza e una fascia di vapore che lo allarga a metà |
| **Cosa cambia e perché** | — | Esce a metà: le zampe si vedono (d'acqua); sopra la pelle si secca; le punte di orecchie e narici, le prime al sole, fanno brace | Esce del tutto: sopra la linea la schiena è fuoco, sotto resta acqua che scorre |
| **Fuoco** | — | Punte di brace su orecchie e narici | La parte sopra la linea: cresta di fiamme dalla testa alla coda, orecchie a lingua di fuoco |

- **Tratto che sporge:** occhi, orecchie e narici alti in cima alla testa, in tutti e tre gli stadi (allo stadio 3 le orecchie diventano fiamme).
- **Il secondo elemento prende una parte del corpo:** quella sopra la linea. Niente eccezioni alla regola.
- **Postura:** immerso (niente zampe), poi a quattro zampe, poi a quattro zampe più grande: esce dall'acqua, una direzione sola. Resta un animale, non una figura in piedi come l'elefante (linea 25).
- **Colori:** sotto la linea blu (l'Acqua), sopra blu scuro asciutto allo stadio 2 e rosso-arancio allo stadio 3; niente rosa in bocca e nelle orecchie (è della Corruzione). Il vapore è grigio chiaro: col contorno scuro, altrimenti si perde nello sfondo.
- **Somiglianze:** **Hippopotas e Hippowdon**, gli ippopotami di sabbia dei Pokémon ([bogleech](https://bogleech.com/pokemon/p449hippopotas)): qui niente sabbia, niente bocca spalancata. Scartata l'idea dell'isola vulcanica sulla schiena (bella nella logica: la lava che tocca il mare esplode in vapore, così è nata l'isola di Surtsey, [Wikipedia](https://en.wikipedia.org/wiki/Surtseyan_eruption)) perché un quadrupede col vulcano sulla schiena è **Camerupt** dei Pokémon ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Camerupt_(Pok%C3%A9mon))).
- **Il fuoco arriva allo stadio 2** (punte di brace), non al 3.
- **Gli stadi cambiano molto** (da senza zampe a quattro zampe; da pelle a fiamme): si generano **senza riferimenti**, solo con `--sref` (punto 4 della procedura).

**Stadio 1** (senza riferimenti)

```text
baby water hippo monster, eyes, two big round nostrils and little round ears all sticking up high on top of its head, small round dome-shaped body with smooth shiny deep blue skin, it has no legs and its body ends below in a swirling whirl of blue water, big round eyes, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red, orange, fire, legs, open mouth, sand --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young water fire hippo monster, its lower half is made of flowing blue water and its upper half is dry dark blue skin, the tips of its ears and nostrils glow with small orange embers, eyes, big round nostrils and ears sticking up on top of its head, round barrel body, big eyes, standing on four legs made of water, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, flames on back, open mouth, sand, splash --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult water fire hippo monster, its upper back is made of red and orange fire with a tall crest of flames running from its head to its tail, its ears are two tongues of flame, its legs and belly are made of flowing blue water, a belt of light grey steam with dark outline swirling around the middle of its body where water meets fire, nostrils on top of its head, heavy massive body, small fierce eyes, standing firmly on four short thick legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, open mouth, sand, red skin --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** le tre sagome nere sono diverse (cupola senza zampe sul mulinello, quadrupede, quadrupede massiccio con la cresta di fiamme e la fascia di vapore)? Occhi, orecchie e narici stanno in cima alla testa? Allo stadio 2 si vede che sotto è acqua e sopra pelle asciutta, con la brace solo sulle punte? Allo stadio 3 la linea fra acqua e fuoco passa a metà del corpo e il vapore sta proprio lì? Se Midjourney fa un ippopotamo blu con le fiamme sopra senza la linea, si rigenera mettendo all'inizio *its legs and belly are made of flowing blue water*.

---

## 26b. Acqua → Fuoco — Pesce palla dagli aculei di fuoco (approvata da Davide, 2026-12-07)

### L'idea: il pericolo nascosto che si mostra

Terza versione, approvata da Davide il 2026-12-07 ("sì, scrivi la scheda"). Riprende l'idea della prima stesura che a Davide piaceva, **gli aculei di fuoco** ("la prima forma andava bene, andava però ripensato tutto"), e le dà un motivo e tre sagome diverse. Bocciate prima di arrivarci: il pesce palla-lanterna (l'animale che diventa un oggetto), il "pesce palla che ribolle" con lo stadio 2 solo gonfio ("al secondo stadio non ha nessuna particolarità"), lo "spruzzatore" e la "pancia d'acqua" (vedi la terza lezione in `docs/STUDIO_MONSTER_DESIGN.md`).

**Da dove viene la logica.** Due fatti veri:

- Il pesce palla è **velenoso**, ma il veleno non si vede: la tetrodotossina sta soprattutto nel fegato e nelle ovaie, in alcune specie nella pelle, e nei giovani soprattutto nella pelle ([PMC, studio sulla tetrodotossina](https://pmc.ncbi.nlm.nih.gov/articles/PMC2525488); [Tokyo Food Safety Information Center](https://www.hokeniryo1.metro.tokyo.lg.jp/shokuhin/eng/hugu/index.html)).
- **Gli aculei stanno piatti contro il corpo e si rizzano quando si gonfia**: la pelle si tende e li tira su ([Discover Magazine](https://www.discovermagazine.com/how-the-pufferfish-got-its-puff-14350), [AMNH](https://www.amnh.org/content/download/109168/1987445/file/StepRead%20for%20Grade%204.pdf)). Attenzione: è netto nel pesce istrice (Diodontidi), parente stretto; nei pesci palla veri gli aculei sono più piccoli e in alcune specie si vedono solo da gonfi ([Wikipedia](https://en.wikipedia.org/wiki/Pufferfish), [Seattle Aquarium](https://www.seattleaquarium.org/blog/why-do-pufferfish-puff)). Il nostro mostro li ha come il pesce istrice.

Nel mostro **il veleno nascosto è il Fuoco**, e sta negli aculei: più il pesce si gonfia, più gli aculei si alzano e più bruciano. Il fuoco non arriva da fuori, c'era già, coperto: la stessa logica del cervo, dove il velluto cade e sotto c'è il fulmine. Il gonfiarsi è graduale anche nel pesce vero: lo stadio 2 è il pesce a metà.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Sembra innocuo | Comincia a mostrare il pericolo | Lo mostra tutto |
| **Il corpo** | Sgonfio e allungato, la coda a ventaglio grande quanto lui | **Gonfio solo davanti**: la parte davanti è una palla, quella dietro è ancora pesce, con la coda | Una palla perfetta; la coda piccola spunta dietro |
| **Gli aculei** | Piatti contro la pelle, le punte appena accese come braci | Rizzati solo sulla parte gonfia, con **una fiamma sulla punta**; dietro restano piatti | **Ogni aculeo è una lingua di fuoco**, tutto intorno |
| **Sagoma da nera** | Un pesciolino con la coda grande | **Una cometa**: testa tonda irta di punte, il corpo e la coda che seguono | **Un sole**: una palla con i raggi di fiamma tutto intorno |
| **Cosa cambia e perché** | — | Si gonfia a metà: dove la pelle si tende gli aculei si alzano e il fuoco nascosto si accende | Si gonfia del tutto: tutti gli aculei si alzano e bruciano interi |
| **Fuoco** | Le punte, braci appena accese | Le punte degli aculei rizzati, fiammelle | Gli aculei interi, lingue di fuoco |

- **Tratto che sporge:** la coda a ventaglio nello stadio 1 e 2, gli aculei dallo stadio 2 in poi, sempre più lunghi.
- **Il seme dello stadio 3 sta nello stadio 1:** le braci sulle punte degli aculei piatti.
- **Il secondo elemento prende una parte sola:** gli aculei. Il corpo resta blu in tutti e tre gli stadi.
- **Equilibrio (Sugimori):** allo stadio 3 restano la boccuccia a cuore e la codina dello stadio 1: è feroce, ma resta un pesce palla buffo.
- **Postura:** nuota (1), galleggia sbilanciato in avanti (2), galleggia tondo (3).
- **La reazione resta il Vapore** (nel gioco); nello sprite dello stadio 3 niente nuvole di vapore, per tenere pulita la sagoma (regola dello stadio 3 che non si affolla).
- **Somiglianze:** **Qwilfish e Overqwil**, i pesci palla dei Pokémon; Overqwil è descritto come "pesce palla più mina navale" ([Bulbapedia, discussione](https://bulbapedia.bulbagarden.net/wiki/Talk:Overqwil_(Pok%C3%A9mon))). Qui pelle blu, aculei di fuoco (non punte scure), niente aspetto di mina (nei `--no`). La sagoma a cometa dello stadio 2 non ha somiglianze note.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`), perché la forma cambia molto da uno stadio all'altro. Nei prompt non compaiono le parole "cometa" e "sole" (regola 3: Midjourney le disegnerebbe).

**Stadio 1** (senza riferimenti)

```text
baby water pufferfish monster, very wide fan-shaped tail fin as big as its body, small deflated slender fish, short spikes lying flat against its smooth blue skin, the tip of each spike is a tiny faint glowing orange ember, tiny puckered mouth, big round innocent eyes, swimming, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, flames, steam, round body, puffed up --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young water fire pufferfish monster, only the front half of its body is puffed up into a round ball covered in tall standing spikes, each standing spike has a small orange flame on its tip, its slim back half stays a normal fish body with flat spikes and a wide fan-shaped tail fin trailing behind, smooth deep blue skin, small fins, wary eyes, tiny puckered mouth, floating tilted forward, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, steam, fully round body, naval mine, metal --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult water fire pufferfish monster, huge perfectly round puffed-up fish, every spike all around its body is a long tongue of red and orange flame pointing outward, smooth deep blue skin between the flames, a small fan-shaped tail fin poking out behind, small fins, fierce eyes, tiny puckered mouth, floating, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, steam, smoke, naval mine, metal --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** lo stadio 1 è sgonfio e allungato, con la coda grande e gli aculei piatti (le braci sono solo puntini, non fiamme)? Lo stadio 2 è gonfio **solo davanti**, con le fiammelle solo sugli aculei rizzati, e il dietro ancora pesce con la coda? Allo stadio 3 la pelle resta blu e il fuoco sta solo negli aculei? Da nere, le tre sagome sono diverse (pesciolino, cometa, palla coi raggi)? Non sembra una mina? Allo stadio 3 c'è ancora la boccuccia?

### Forme scelte (2026-12-07)

Scelte da Davide fra le immagini generate ("io voglio usare loro"); concept in `art/concept/pescepalla_1..3.png`, sprite in `art/sprites/pescepalla_1..3.png`. Non seguono la scheda alla lettera, e va bene così:

- **Stadio 1:** palla già gonfia, azzurra, aculei bianchi rizzati, occhioni e boccuccia, coda a ventaglio grande. Niente braci.
- **Stadio 2:** palla gonfia blu scuro, arrabbiata, aculei con le punte accese, **occhi rossi**, due scie di vapore che salgono.
- **Stadio 3:** la cometa: palla davanti e corpo di pesce dietro, ogni aculeo una lingua di fuoco; coda verde-azzurra. Il corpo era viola scuro (il viola è dell'orda): portato al blu dello stadio 2 su richiesta di Davide (`tools/sprite_retouch.json`, `pescepalla_3`: tinte 225-335 a 222, saturazione ×1,6); fiamme e coda non toccate.
- **Occhi rossi:** Davide il 2026-12-07: "mi va bene che l'occhio sia rosso nei casi del fuoco". Da tenere presente: gli occhi rossi sono anche il segno dei nemici corrotti.
- **Sagome:** da nere lo stadio 1 e il 2 si somigliano (palla con la coda a ventaglio); il 2 si distingue per le scie di vapore. Lo stadio 3 è diverso da tutti e due.

### Stadi 2 e 3 rifatti (Davide, 2026-12-26)

**Perché.** Davide: "deve cambiare bene sia di forma che enfatizzare la cosa degli aculei". Negli sprite i tre stadi sono la stessa palla con la coda a ventaglio, della stessa grandezza: cambiano solo colore e fiamme (la nota "Sagome" qui sopra lo diceva già per l'1 e il 2).

**Cosa cambia (scelto da Davide): come la scheda, si gonfia un po' per stadio e gli aculei si alzano con lui.** Lo stadio 1 resta. **Un adattamento:** lo stadio 1 scelto è già una palla (non il pesciolino sgonfio della scheda), quindi lo stadio 2 "gonfio solo davanti" sembrerebbe sgonfiarsi. Al suo posto:

- **Stadio 2:** **più grande**, palla gonfia con gli **aculei lunghi e rizzati** dappertutto, ognuno con una **fiammella in punta**; la coda a ventaglio grande resta (il tratto della linea).
- **Stadio 3:** **enorme**, una palla perfetta con gli **aculei lunghissimi tutto intorno come raggi**, ognuno una lingua di fuoco; la coda diventa piccola. Da nero: un sole. Restano la boccuccia e la codina (l'equilibrio buffo della scheda).
- **Gli aculei crescono a ogni stadio:** corti e bianchi (1), lunghi con la fiammella (2), lunghissimi e tutti di fuoco (3).
- **Si aggiunge, non si toglie** (regola 14): dallo stadio 2 di prima restano pelle blu scuro, occhi rossi arrabbiati (Davide: "mi va bene che l'occhio sia rosso nei casi del fuoco"), le due scie di vapore, la boccuccia, le pinnette; dallo stadio 3 di prima restano gli aculei di fuoco, la pelle blu, la coda piccola, gli occhi feroci. Cambia solo la forma del 3: niente più metà di dietro da pesce.
- **Come si genera:** senza riferimenti (la sagoma deve cambiare); `--sref`: lo stadio 1 del pesce palla.

**Stadio 2, rifatto** (senza riferimenti; `--sref`: lo stadio 1 del pesce palla)

```text
young water fire pufferfish monster, bigger puffed-up round fish, long sharp spikes standing straight up all over its body, each spike tipped with a small bright orange flame, two thin wisps of steam rising from its back, smooth deep blue skin, big wide fan-shaped tail fin, small fins, angry glowing red eyes, tiny puckered mouth, floating, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, short spikes, flat spikes, naval mine, metal, fine details, soft shading, painterly, thin outline --sref [LINK_PESCEPALLA_1]
```

**Stadio 3, rifatto** (senza riferimenti; `--sref`: lo stadio 1 del pesce palla)

```text
adult water fire pufferfish monster, huge perfectly round puffed-up fish, much bigger than before, very long spikes radiating all around its body like rays, every spike is a long tongue of red and orange flame pointing outward, smooth deep blue skin between the flames, a small fan-shaped tail fin poking out behind, small fins, fierce eyes, tiny puckered mouth, floating, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, steam, smoke, naval mine, metal, long fish body, short spikes, fine details, soft shading, painterly, thin outline --sref [LINK_PESCEPALLA_1]
```

**Cosa guardare:** in fila, i tre stadi crescono di grandezza e gli aculei si allungano (corti, lunghi con la fiammella, raggi di fuoco)? Lo stadio 2 ha ancora la coda grande? Lo stadio 3, da nero, è una palla coi raggi? La pelle resta blu e il fuoco sta solo negli aculei? Non sembra una mina?

**Prima prova andata male (2026-12-26).** Davide ha generato lo stadio 2 col prompt qui sopra: dodici pesci blu notte quasi neri, tozzi e sgranati, con le fiammelle dritte in fila sulla schiena come candeline. Davide: "che schifo". Le cause, nel prompt:

1. **Le parole di stile "chunky low-resolution pixel art with big pixels, few colors, two tones"** spingono verso una pixel art grossolana. Lo stadio 1 del pesce palla non è così: è pulito e chiaro. Le parole contraddicevano il `--sref`. Tolte: si torna alla coda di prompt normale, con *clean shading*.
2. **"deep blue skin"** con gli occhi rossi ha dato un blu scurissimo, quasi nero. Ora **blu acceso con la pancia azzurra chiara**, come lo stadio 1; *navy blue, black body, dark colors* nei `--no`.
3. **"spikes standing straight up" + "a small flame on each tip"** ha dato le candeline: aculei tutti in su, ognuno con la sua fiammella. Ora gli aculei **escono in ogni direzione** e allo stadio 2 hanno **le punte roventi come braci** (il fuoco vero arriva allo stadio 3); *candles* nei `--no`.

**Come si genera, seconda prova:** lo stadio 2 è ancora una palla con la coda grande, quindi si usa **lo stadio 1 come immagine di riferimento** (tiene faccia e stile) più lo stadio 1 come `--sref`. Lo stadio 3 cambia sagoma: solo `--sref`, oppure lo stadio 2 scelto come immagine di riferimento, per tenerli uguali di stile.

**Stadio 2, seconda prova** (riferimento: lo stadio 1 del pesce palla; `--sref`: lo stadio 1)

```text
young water fire pufferfish monster, bigger and angrier puffed-up round pufferfish, bright blue skin with a pale blue belly, long sharp spikes sticking out in every direction all around its body, the tips of the spikes glowing red-hot orange like embers, two thin wisps of steam rising from its back, big wide fan-shaped tail fin, small fins, angry glowing red eyes, tiny puckered mouth, floating, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, clean shading, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, naval mine, metal, candles, navy blue, black body, dark colors, blurry, short spikes, flat spikes --sref [LINK_PESCEPALLA_1]
```

**Stadio 3, seconda prova** (`--sref`: lo stadio 1; facoltativo: lo stadio 2 scelto come riferimento)

```text
adult water fire pufferfish monster, huge perfectly round puffed-up pufferfish, much bigger than before, bright blue skin with a pale blue belly, very long spikes radiating outward in every direction all around its body, every spike is a long tongue of red and orange fire, a small fan-shaped tail fin poking out behind, small fins, fierce eyes, tiny puckered mouth, floating, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, clean shading, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, naval mine, metal, candles, navy blue, black body, dark colors, blurry, steam, smoke, long fish body, short spikes --sref [LINK_PESCEPALLA_1]
```

**Stadio 2 scelto (2026-12-26):** dalla seconda prova. Palla gonfia blu acceso con la pancia azzurra, aculei blu lunghi in ogni direzione con le punte roventi (rosso, arancio, bianco), due fili di fumo dalle punte, occhi rossi arrabbiati, labbra a bacio, coda a ventaglio, pinnette. Davide: "questa mi piace molto per l'intermedia". La parte bassa della pancia era lilla: lo script la gira sull'azzurro (`set_hue` 212).

**Rifare anche lo stadio 1 (Davide, 2026-12-26).** Con lo stadio 2 gonfio, lo stadio 1 torna come diceva la scheda: **sgonfio e allungato**, coda a ventaglio grande quanto lui, **aculei piatti contro la pelle con le punte appena accese come braci** (il seme degli aculei roventi dello stadio 2). Si aggiunge, non si toglie: dal vecchio stadio 1 restano occhioni innocenti, boccuccia, pinnette, pelle blu chiaro con la pancia chiara, coda grande. `--sref`: il **nuovo stadio 2**, perché lo stile da tenere è quello.

**Stadio 3: in piedi sulle pinne (scelto da Davide, 2026-12-26).** Davide: "bisogna fare qualcosa che gli cambi anche la posa e magari la forma proprio". Fra tre strade (in piedi sulle pinne, cometa all'attacco, sole di fronte) ha scelto la prima: il pesce palla cresce e **si alza ritto sulle due pinne di sotto**, corte come gambe; le pinne dei fianchi diventano **braccia grosse**; **pancia enorme in fuori**; gli **aculei lunghissimi di fuoco** su schiena, testa e braccia. Da nero: una figura in piedi, non più una palla.
- Si aggiunge, non si toglie: dallo stadio 2 restano pelle blu acceso e pancia azzurra, occhi rossi, labbra a bacio, fili di fumo, coda a ventaglio (piccola); gli aculei roventi diventano tutti di fuoco come nel vecchio stadio 3.
- *hands, fingers, human feet, human* nei `--no`: braccia e gambe restano pinne, non diventa un omino.
- Come si genera: senza riferimenti (la posa cambia del tutto); `--sref`: il nuovo stadio 2.

**Stadio 1, rifatto** (senza riferimenti; `--sref`: il nuovo stadio 2)

```text
baby water pufferfish monster, small deflated slender fish, a very wide fan-shaped tail fin as big as its body, short spikes lying flat against its bright light blue skin, the tip of each spike a tiny faint glowing orange ember, pale blue belly, small fins, big round innocent eyes, tiny puckered mouth, swimming, oversized head, cute, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, clean shading, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, naval mine, metal, candles, navy blue, black body, dark colors, blurry, flames, steam, smoke, round body, puffed up, angry --sref [LINK_PESCEPALLA_2]
```

**Stadio 3, in piedi sulle pinne** (senza riferimenti; `--sref`: il nuovo stadio 2)

```text
adult water fire pufferfish monster, huge heavy round pufferfish standing upright on its two lower fins like short stubby legs, its two side fins grown into thick strong arms, a huge round belly pushed out, proud powerful stance, very long spikes on its back, head and arms, every spike a long tongue of red and orange fire, thin wisps of smoke rising from the flames, bright blue skin with a pale blue belly, a small fan-shaped tail fin behind, angry glowing red eyes, tiny puckered mouth, much bigger than before, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, clean shading, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, naval mine, metal, candles, navy blue, black body, dark colors, blurry, hands, fingers, human feet, human, floating, swimming, short spikes --sref [LINK_PESCEPALLA_2]
```

**Cosa guardare:** lo stadio 1 è sgonfio e allungato, con gli aculei piatti e le braci solo come puntini? Lo stadio 3 sta in piedi sulle pinne, con le braccia-pinne e la pancia in fuori? Gli aculei sono lingue di fuoco? Braccia e gambe sono pinne, non mani e piedi? La pelle resta blu acceso?

**Stadio 3 cambiato: la balena col fuoco nella pancia (idea di Davide, 2026-12-26).** Davide: "e se da pesce palla lo facessimo diventare come una balena che però ha il fuoco contenuto nella pancia?". Prende il posto dello stadio 3 in piedi sulle pinne (mai generato). Scelte di Davide: **pancia trasparente** con il fuoco che si vede dentro, **forma di balena vera** (muso arrotondato, pinne pettorali lunghe, coda orizzontale), **file di aculei con le punte di fuoco** su schiena e fianchi.
- **La logica:** il veleno del pesce palla vero sta dentro (fegato e ovaie), e qui il veleno è il fuoco; il pesce palla si gonfia inghiottendo acqua, e questo lo fa diventare enorme come una balena.
- **Da sapere:** è vicino alle idee "pancia d'acqua" e "pesce palla-lanterna" bocciate su questa linea, e alla regola del corpo-contenitore. Claude l'ha fatto notare; la scelta della pancia trasparente è di Davide. Nel prompt non ci sono parole come vetro o lanterna (sono nei `--no`), perché la pancia resti pelle e non diventi un barattolo.
- **Si aggiunge, non si toglie:** dallo stadio 2 restano pelle blu acceso, occhi rossi arrabbiati, boccuccia, aculei (ora in file, con le punte di fuoco), fili di fumo.
- **Come si genera:** senza riferimenti; `--sref`: il nuovo stadio 2.

**Stadio 3, la balena** (senza riferimenti; `--sref`: il nuovo stadio 2)

```text
adult water fire whale monster, huge long whale with a big rounded head, long pectoral fins and wide horizontal tail flukes, its huge belly is translucent and full of roaring red and orange fire glowing inside, rows of long sharp spikes along its back and sides with tips of fire, thin wisps of smoke rising from the flaming spike tips, bright blue skin, angry glowing red eyes, small puckered mouth, floating in the air, much bigger than before, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, clean shading, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, pink, green, brown, red skin, naval mine, metal, candles, navy blue, black body, dark colors, blurry, glass, jar, bottle, lantern, round ball body, legs, hands --sref [LINK_PESCEPALLA_2]
```

**Cosa guardare:** è una balena (muso, pinne lunghe, coda orizzontale)? Il fuoco si vede dentro la pancia, ma la pancia resta parte del corpo e non un barattolo? Ci sono le file di aculei con le punte di fuoco? La pelle è blu acceso e gli occhi rossi, così si capisce che viene dal pesce palla?

**Stadio 3 nuovo, la balena (2026-12-26):** generato da Davide, al posto del vecchio `pescepalla_3`. Testa grande e tonda con la pancia azzurra a solchi da balena, zanne corte e occhi rossi, corpo lungo che finisce in una coda grande e appuntita, aculei lunghi sulla schiena con le membrane accese e i fili di fumo, pinne con i bordi di fuoco, e sul fianco una **chiazza di fuoco rosso e giallo** che si vede attraverso la pelle. Le ombre viola-lilla (aculei, pancia bassa) sono girate sul blu (`set_hue` 215). Grandezza 1,45. Ora la sagoma è tutta diversa dagli stadi 1 e 2. Resta da fare lo stadio 1 sgonfio (prompt qui sopra).

---

## 27. Fuoco → Natura — Upupa (fatta, 2026-12-07)

### L'idea: la fiamma che sboccia

Idea di Claude sull'upupa scelta da Davide. La cresta dell'upupa sta chiusa, piatta all'indietro, e allora la testa ha il profilo di un **piccone**; quando si apre a ventaglio forma una **corona a mezzo cerchio** e "la testa sembra in fiamme" ([Country Life](https://www.pressreader.com/uk/country-life/20170517/282480003721290), [eBird](https://ebird.org/species/hoopoe)). Qui la cresta è una fiamma che si apre poco alla volta: chiusa come la capocchia di un fiammifero, mezza aperta come un falò, e allo stadio 3 si apre del tutto attorno alla faccia e **diventa petali**: è sbocciata. Il fuoco che fa fiorire: dopo un incendio il prato rinasce.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | La fiamma chiusa: una scintilla | La fiamma si apre: la testa brucia | La fiamma è sbocciata in un fiore |
| **Sagoma da nera** | Un pulcino tondo e basso; la testa a piccone (becco lungo davanti, fiamma lunga dietro) | Un uccello in piedi con un ventaglio a mezzo cerchio sulla testa | Un uccello alto e dritto, con un cerchio intero di petali attorno alla faccia e le ali aperte |
| **Cosa cambia e perché** | — | La cresta si apre a mezzo cerchio, come fa l'upupa quando si allarma | La cresta si chiude in un cerchio intero attorno alla faccia: la faccia è il centro del fiore |
| **Natura** | — | — | La cresta: un cerchio di grandi petali verdi |

- **Tratto che sporge:** la cresta in tutti e tre gli stadi, sempre più grande; e il becco lungo e curvo.
- **Il secondo elemento prende una parte sola:** la cresta. Il corpo resta color cannella (il Fuoco), con le ali a strisce nere e crema.
- **Postura:** accucciato a terra (l'upupa cerca il cibo per terra), poi in piedi, poi dritto e fiero con le ali aperte: sale.
- **Somiglianze:** nessuna upupa trovata fra i Pokémon. Da evitare i fiori-faccia come Sunflora: il corpo resta un uccello, il fiore è solo la cresta.

**Stadio 1** (senza riferimenti)

```text
baby fire hoopoe monster, its crest is folded flat backwards into one long pointed flame sticking out behind its head as long as its beak, long thin curved beak, small round fluffy cinnamon-orange body, black and cream striped wings, big round eyes, crouching on the ground, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, purple, pink, green, grey, leaves, open crest --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young fire hoopoe monster, its crest is fanned open into a tall half-circle crown of red and orange flames on its head, long thin curved beak, slim cinnamon-orange body, black and cream striped wings, big eyes, standing upright on the ground, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, purple, pink, green, grey, leaves, petals --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult fire nature hoopoe monster, its crest has opened into a full ring of big green petals all around its face, long thin curved beak, tall slim cinnamon-orange body, black and cream striped wings spread open, fierce eyes, standing proud and upright, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, purple, pink, grey, flaming crest, flower on body --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** allo stadio 1 la testa ha il profilo a piccone (becco davanti, fiamma dietro)? Allo stadio 2 il ventaglio è a mezzo cerchio, allo stadio 3 un cerchio intero attorno alla faccia? I petali stanno solo sulla cresta?


### Forme scelte (2026-12-07)

Davide ha generato le tre forme coi prompt di questa scheda e le ha scelte ("ecco l'upupa"): con questo l'idea della fiamma che sboccia, scritta nella seconda stesura, è approvata. Concept in `art/concept/upupa_1..3.png`, sprite in `art/sprites/upupa_1..3.png`.

- **Stadio 1:** cresta chiusa in una fiamma lunga all'indietro, becco lungo; in piedi invece che accucciato.
- **Stadio 2:** cresta aperta in una chioma di fuoco folta (più che un ventaglio a mezzo cerchio). Aveva un bordo blu attorno a tutto il contorno: tolto (`sprite_retouch.json`, `upupa_2`).
- **Stadio 3:** cerchio di petali verdi attorno alla faccia con il fuoco dietro, ali aperte. Correzioni chieste da Davide: il bordo viola attorno a tutto reso scuro come il contorno, le strisce lilla di ali e coda rese crema, e lo sprite reso a pixel come gli altri due (`pixelate`, 97 quadretti: i pixel sullo schermo grandi circa come quelli dello stadio 2).
---

## 28. Natura → Terra — Formica corazzata (fatta, 2026-12-08)

### L'idea: la natura che si indurisce in pietra

Terza versione, approvata da Davide il 2026-12-08 ("1, solo la formica, scrivi la scheda"). Prima bocciate dopo averle generate (2026-12-07): la formica tagliafoglie che diventava il formicaio (28a: l'animale che diventa un posto) e il bradipo che scendeva dall'albero (28b). Il bradipo non si rifà: Davide tiene solo la formica.

**Da dove viene la logica.** Un fatto vero: le operaie grandi della formica tagliafoglie *Acromyrmex echinatior* si fanno da sole una crosta di minerale sul guscio, un calcare ricco di magnesio, cioè pietra: mai visto prima su un insetto. Le appena nate non ce l'hanno; la crosta si forma in fretta mentre l'operaia matura, copre quasi tutto il corpo, la indurisce e la protegge negli scontri con altre formiche e dai funghi che le attaccano ([Nature Communications, 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC7686325/), [National Geographic](https://www.nationalgeographic.com/animals/2020/11/leaf-cutter-ants-have-strong-mineral-armor.html)).

La **Natura** è il guscio verde della formica appena nata, tenero come una foglia fresca; la **Terra** arriva da dentro, crescendo: il guscio si indurisce in pietra, prima sulla corazza e poi anche sulle mandibole. Come se si corazzasse (Davide).

Indicazioni di Davide (2026-12-08): **niente foglia** in bocca o sulla schiena; il tratto della linea sono **le mandibole**, che crescono da uno stadio all'altro; fra gli stadi si deve vedere la natura che si indurisce. **La pietra arriva allo stadio 2 sulla corazza, e allo stadio 3 prende anche le mandibole** (Davide, 2026-12-08, scelta A: prima si era detto pietra solo allo stadio 3 e mandibole verdi).

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Appena nata: morbida, tonda, verde chiaro | Cresce e il guscio si fa corazza di pietra | Il soldato che minaccia: testa enorme, alzata, la pietra fino alle mandibole |
| **Il corpo** | Testa grossa, corpo tondo e liscio verde foglia, zampe corte | Più lunga e snella, vita stretta; corazza di pietra marrone ruvida su schiena, spine e calotta della testa; due paia di spine corte sul dorso (questa formica le ha davvero, sul torace); zampe, pancia e mandibole verdi | La testa è enorme, a forma di cuore, più larga del corpo: una calotta di pietra. Il corpo dietro resta piccolo. Si alza sulle quattro zampe di dietro, le zampe davanti sollevate, la testa in alto, mentre l'addome resta giù. Spine di pietra più grosse; zampe e pancia restano verdi |
| **Mandibole** | Piccole e curve, verdi, già aperte e ben visibili | Lunghe come la testa, a pinza, coi denti a sega, verdi, tenute in avanti | Enormi, di pietra marrone, spalancate verso l'alto: la prima cosa che si vede |
| **Sagoma da nera** | Una pallina con due pinzette davanti | Una formica lunga e spinosa con le pinze in avanti | Una testa enorme alzata in diagonale, con le mandibole aperte in alto, su un corpo piccolo: quasi tutta testa |
| **Cosa cambia e perché** | — | Il guscio tenero si indurisce in pietra sulla corazza, come la crosta vera che si forma mentre l'operaia matura | La crosta cresce ancora e copre anche le mandibole (quella vera copre quasi tutto il corpo). La testa cresce più del resto, come nelle operaie più grandi vere, e il soldato si alza per minacciare |
| **Terra** | — | La corazza: schiena, spine e calotta della testa | La corazza e le mandibole |

- **Tratto che sporge:** le mandibole, in tutti e tre gli stadi, sempre più grandi.
- **Il secondo elemento:** allo stadio 2 una parte sola, la corazza (schiena, spine, calotta della testa); allo stadio 3 anche le mandibole (eccezione voluta da Davide, come i vestiti d'acqua dell'elefante). Zampe e pancia restano verdi in tutti gli stadi: la Natura non sparisce.
- **Postura:** stadi 1 e 2 su sei zampe, orizzontali; lo stadio 3 si alza sulle quattro zampe di dietro in posa di minaccia, con l'addome a terra: è inclinato, non in piedi come un umanoide.
- **Perché lo stadio 3 cambia sagoma** (Davide, 2026-12-08: "lo stadio 3 ha la forma un po' debole"; scelte A e C). A: nelle tagliafoglie le operaie più grandi hanno la testa che cresce più del corpo, e la forza del morso cresce più in fretta della taglia ([studio su *Atta vollenweideri*](https://pmc.ncbi.nlm.nih.gov/articles/PMC10357016), [Imirzian e altri, 2024](https://spiral.imperial.ac.uk/entities/publication/731b6dff-7366-4e9b-8e7c-daca22f69511)). C: la posa di minaccia, alzata con le mandibole aperte. Lo stadio 2 è lungo e snello, il 3 è quasi tutto testa e alzato: le proporzioni si ribaltano. Scartata la testa-porta (B, le formiche che chiudono il nido con la testa: è un'altra formica e le mandibole quasi spariscono).
- **Equilibrio (Sugimori):** allo stadio 3 restano le antenne lunghe e gli occhi; la corazza non copre la faccia.
- **Differenza dallo stadio 1:** anche il piccolo ha la testa grande, ma tonda, liscia e verde; quella dello stadio 3 è a cuore, di pietra, larga il doppio del corpo e alzata.
- **Niente foglia, niente funghi:** la foglia l'ha tolta Davide; i funghi addosso a un insetto sono **Paras/Parasect** dei Pokémon. Niente ali (le formiche alate sono le regine).
- **Differenza dallo scorpione-calamita** (linea 18, anche lui con placche di pietra e pinze davanti): niente coda e niente chele; qui sei zampe, vita stretta, antenne e mandibole che escono dalla testa.
- **Differenza dagli altri insetti del gioco** (scarabeo, linea 10; lucciola, linea 32): la formica ha la vita stretta fra torace e addome e niente elitre.
- **Somiglianze:** **Durant**, la formica d'acciaio dei Pokémon, con mandibole grandi e corazza grigia liscia ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Durant_(Pok%C3%A9mon))): qui corazza e mandibole sono pietra marrone ruvida e zampe e pancia restano verdi, niente grigio e niente metallo (nei `--no`). **Pinsir**, il coleottero con le pinze: le sue pinze stanno sopra la testa, qui le mandibole stanno davanti alla bocca.
- **Colori:** stadio 1 verde chiaro; stadio 2 verde con la corazza marrone; stadio 3 verde con corazza e mandibole marroni. Il marrone è nei `--no` solo allo stadio 1.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`).

**Stadio 1** (senza riferimenti)

```text
baby nature ant monster, a pair of small curved mandibles open in front of its big round head, soft smooth round body of pale leaf green, short antennae, big round eyes, standing on six short legs, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, purple, pink, red, orange, brown, grey, leaf, mushrooms, wings, spikes --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young nature earth ant monster, long green pincer mandibles with saw teeth held forward, as long as its head, its back, two pairs of short spines and the top of its head covered in rough brown stone armor plates, green legs and green belly, slim longer body with a narrow waist, long antennae, alert eyes, standing firmly on six legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, purple, pink, red, orange, grey, metal, leaf, mushrooms, wings, tail --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult nature earth ant monster, two huge curved mandibles of rough brown stone open like pincers in front of its face, enormous heart-shaped head of rough brown stone wider than its body, head held high, front of its body lifted, two short stone spines behind its head, narrow waist, small round dark green abdomen resting on the ground, six thin dark green legs all touching the ground, dark green body, long antennae, sharp eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, lime, purple, pink, red, orange, grey, metal, leaf, mushrooms, wings, tail, arms, fists, hands, shell, crab claw, horn, beetle --sref [LINK_STILE]
```

**Prompt dello stadio 3 corretto (2026-12-08):** la prima versione faceva uscire una chela unica alzata ("mandibles opened wide upward"), braccia coi pugni ("front legs raised"), un guscio da tartaruga con le spine sull'addome, niente vita stretta e pancia arancione. Ora: due mandibole aperte a pinza davanti, sei zampe a terra, due spine corte dietro la testa, vita stretta, tutto verde scuro, e nei `--no` *lime, arms, fists, hands, shell, crab claw, horn, beetle*.

**Cosa guardare nei risultati:** le mandibole crescono da uno stadio all'altro e si vedono subito? Lo stadio 1 è tenero e tutto verde chiaro? Allo stadio 2 la pietra sta solo sulla corazza, con mandibole, zampe e pancia verdi? Allo stadio 3 la testa è enorme, più larga del corpo, ed è alzata con le mandibole aperte (inclinata, non in piedi come un umanoide)? Sono di pietra corazza e mandibole, mentre zampe e pancia restano verdi? Ci sono sei zampe e la vita stretta? Niente foglia, niente ali, niente grigio (Durant)?

### Forme scelte (2026-12-08)

Generate da Davide coi prompt qui sopra, senza riferimenti (lo stadio 3 col prompt corretto). Concept in `art/concept/formica_1..3.png`, sprite in `art/sprites/formica_1..3.png`.

- **Stadio 1:** formichina tonda verde chiaro, testa grossa, mandibole piccole.
- **Stadio 2:** scelta da Davide fra due immagini. Tenuta quella con le **mandibole verdi** lunghe coi denti a sega e la corazza di pietra su testa e schiena, con le spine corte; scartata quella con le mandibole già di pietra (la pietra sulle mandibole arriva allo stadio 3). Gli occhi tondi la legano allo stadio 1.
- **Stadio 3:** testa enorme di pietra a cuore, alzata, mandibole di pietra aperte, spine dietro la testa, corpo verde scuro con l'addome tondo a terra.
- **Correzioni** (`sprite_retouch.json`): mandibole rosate dello stadio 1 rese verdi (il rosa è della Corruzione); allo stadio 2 corazza rosso ruggine portata al marrone dello stadio 3 (il rosso è del Fuoco), corpo giallo-oliva reso verde, e pixelata (`pixelate`, 120 celle) perché era più liscia degli altri due stadi; allo stadio 3 faccia e antenne gialle rese verdi (il giallo è del Fulmine), pietra malva portata al marrone dello stadio 2.
- **Grandezze:** `stage_scale` 0,55 / 1,0 / 1,45 nel foglio delle linee; nel gioco `sprite_size` circa 0,9 / 1,6 / 2,3 quando la linea avrà i dati.

---

## 29. Corruzione → Aria — Cuculo (fatta, 2026-12-07)

**Stadi 2 e 3 ridisegnati (approvati da Davide il 2026-12-28, "Sostituisci il cuculo": valgono questi):** il 2 è tozzo, in piedi con le ali chiuse e la coda alzata, becco scuro spalancato, cresta a punta e due lunghi filamenti rosa che pendono dal becco; occhio azzurro cerchiato di rosa. Il 3 è in volo, becco lungo e curvo, collare di piume a fiore bianche e blu notte, guancia e filamenti rosa acceso, ali e coda azzurre, zampe raccolte. Originali in `art/concept/bozze/restyling/`. Dove il testo sotto descrive gli stadi di prima (occhi rossi compresi), vale questa riga.

### L'idea: il pulcino impostore che si traveste da rapace

Idea di Claude (Davide: "trova altre idee"). Il cuculo è l'inganno fatto uccello: depone l'uovo nel nido di altri, e il pulcino, più grande dei fratelli, li butta fuori e si fa nutrire dai genitori adottivi con una **bocca enorme spalancata** ([Cambridge](https://www.cam.ac.uk/research/news/cheating-birds-mimic-host-nestlings-to-deceive-foster-parents)). Da adulto ha il petto a strisce e le ali a punta dello sparviero: gli uccellini lo scambiano per un rapace (esperimento di Davies e Welbergen, 2008: [PMC](https://pmc.ncbi.nlm.nih.gov/articles/PMC2587796), [National Geographic](https://www.nationalgeographic.com/science/article/cuckoos-mimic-hawks-to-fool-small-birds)). La Corruzione è l'inganno (il rosa della bocca che chiede); l'Aria arriva con le ali da rapace. Il Ritorno: il cuculo migra e torna ogni primavera.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il pulcino: tutto bocca | L'impostore troppo grande, che chiede sempre | Travestito da rapace, vola via |
| **Sagoma da nera** | Una pallina con un becco spalancato più grande della testa, a V | Una pera enorme e arruffata, larga, con le ali aperte ai lati che tremano | Un uccello lungo e affilato, ali a punta spalancate e coda lunga |
| **Cosa cambia e perché** | — | Cresce troppo (più grande dei suoi genitori adottivi) e sbatte le ali per chiedere | Smette di chiedere: si affina e si traveste, le ali diventano a punta |
| **Aria** | — | — | Le ali: lunghe, a punta, di piume azzurro cielo come raffiche di vento |

- **Tratto che sporge:** la bocca spalancata rosa acceso, che allo stadio 3 resta solo come interno del becco e anello attorno all'occhio.
- **Il secondo elemento prende una parte sola:** le ali.
- **Postura:** seduto (1), accucciato in avanti (2), in volo (3).
- **Colori:** piume rosa polvere (la Corruzione); il petto a strisce allo stadio 3 è azzurro e blu, non bianco e grigio (grigio è del Metallo, bianco si perde nello sfondo).
- **Somiglianze:** nessun cuculo ufficiale fra i Pokémon trovato (solo un mostro fatto da un fan, Cuckopy). Il rischio è che lo stadio 3 sembri un falco qualsiasi: per questo il rosa resta nella bocca e attorno all'occhio, e il becco è piccolo e dritto, non a uncino.

**Stadio 1** (senza riferimenti)

```text
baby corruption cuckoo monster, beak opened enormously wide showing a huge bright pink mouth bigger than its head, small round fluffy chick with dusty pink down, stubby wings, big round eyes, sitting on the ground, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, purple, green, red, orange, brown, grey, nest, eggshell --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young corruption cuckoo monster, huge fluffed-up fledgling with ruffled dusty pink feathers, beak wide open showing a huge bright pink mouth, wings flared out to the sides and trembling, short tail, big eyes, crouching forward, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, yellow, purple, green, red, orange, brown, grey, nest --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult corruption air cuckoo monster, long pointed wings spread wide made of sky-blue feathers sharp like gusts of wind, sleek slim body with dusty pink back and a pale blue and dark blue barred chest, long barred tail, small straight beak with a bright pink mouth, bright pink ring around its fierce eyes, flying, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, purple, green, red, orange, brown, grey, hooked beak, white --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** allo stadio 1 la bocca è più grande della testa? Lo stadio 2 è grosso e arruffato, non solo più grande? Allo stadio 3 si capisce che è lo stesso uccello (il rosa in bocca e attorno all'occhio) anche se è diventato affilato? Le strisce sul petto si vedono?


### Forme scelte (2026-12-07)

Davide ha generato le tre forme coi prompt di questa scheda e le ha scelte, confermando l'ordine (idea approvata). Concept in `art/concept/cuculo_1..3.png`, sprite in `art/sprites/cuculo_1..3.png`, senza ritocchi.

- **Stadio 1:** pulcino rosa paffuto, la bocca spalancata più grande della testa.
- **Stadio 2:** uccello grosso e arruffato, ali aperte, bocca rosa aperta, occhio rosso acceso.
- **Stadio 3:** in volo, ali azzurre a punta, petto a strisce blu, alone rosso-rosa attorno all'occhio, coda lunga.
- **Grandezze** (chieste da Davide il 2026-12-07): il pulcino riempie il riquadro e sembrava grande quanto gli altri, il cuculo in volo ha il corpo sottile in mezzo alle ali. Nel foglio delle linee `stage_scale` 0,45 / 1,0 / 1,7 (`sprite_retouch.json`); nel gioco, quando la linea avrà i dati, `sprite_size` in proporzione: circa 0,72 / 1,6 / 2,7.
- **Occhi rossi:** Davide il 2026-12-07: "occhi lasciali così", anche se la linea è di Corruzione (Claude gli ha ricordato che gli occhi rossi sono il segno dei nemici corrotti).
---

## 30. Aria → Metallo — Martin pescatore (fatta, 2026-12-08)

**Stadio 3 ridisegnato (approvato da Davide il 2026-12-28, vale questo):** blu acciaio, collo lungo con la gola bianca, cresta di piume lucide, un'ala di piume d'acciaio blu sovrapposte al posto del mantello di lame grigie. Originale in `art/concept/bozze/restyling/`. Dove il testo sotto descrive il terzo stadio di prima, vale questa riga.

### L'idea: l'azzurro che non è un colore

Terza versione, approvata da Davide il 2026-12-08 ("sì, la b, scrivi la scheda"). Prima bocciate: il "becco d'acciaio" (prima stesura, troppo vicino al colibrì) e "il tuffo che diventa una lama" (seconda stesura: l'animale che diventa un oggetto; bocciato da Davide dopo averlo generato il 2026-12-07).

**Da dove viene la logica.** Due fatti veri:

- **L'azzurro del martin pescatore non è un pigmento:** le sue piume azzurre non contengono pigmenti; il colore nasce da minuscole strutture spugnose della piuma che riflettono la luce, e nessun vertebrato ha un pigmento blu ([Università di Cambridge](https://www.cam.ac.uk/research/news/why-does-the-kingfisher-have-blue-feathers), [Oxford](https://ox.ac.uk/node/14614)).
- **I pulcini crescono dentro le guaine:** le piume restano chiuse nelle loro guaine fino a due settimane, e il pulcino sembra irto di aghi; poi si aprono tutte insieme, nell'ultimo tratto prima di lasciare il nido ([National Park Service](https://www.nps.gov/yose/blogs/An-Uncharacteristic-Aerial-Fisherman.htm), [BBC Wildlife](https://www.pressreader.com/uk/bbc-wildlife-magazine/20200507/283188675544328)). Le fonti non concordano sui giorni esatti.

L'**Aria** è l'azzurro del cielo nelle piume; il **Metallo** arriva perché quell'azzurro è già una struttura che riflette la luce come una superficie lucidata: allo stadio 3 la struttura si indurisce e diventa metallo a specchio. La causa sta dentro la piuma.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Nel nido, le piume ancora chiuse nelle guaine | Le guaine si aprono: esplode l'azzurro | L'azzurro si indurisce in acciaio lucido |
| **Il corpo** | Pallina coperta di aghi grigi, becco lunghissimo, occhioni | Piume azzurro cielo, ali alzate, qualche guaina rotta che cade | Posato e fiero: schiena e ali chiuse come un mantello di piastre d'acciaio blu a specchio; testa e petto restano piume azzurre |
| **Sagoma da nera** | Una pallina irta di aghi con un becco lungo quanto lei | Un uccello con le ali alzate a V | Un uccello alto e dritto, col mantello di piastre che scende dietro e il becco in avanti |
| **Cosa cambia e perché** | — | Le guaine si aprono tutte insieme, come nel pulcino vero | La struttura che fa l'azzurro si indurisce in metallo |
| **Metallo** | — | — | Schiena e ali chiuse: piastre sovrapposte d'acciaio blu |

- **Tratto che sporge:** il becco lunghissimo e dritto, in tutti e tre gli stadi.
- **Il secondo elemento prende una parte sola:** schiena e ali, le piume che fanno l'azzurro. Testa e petto restano piume.
- **Postura:** seduto nel nido, sporto in avanti con le ali alzate, dritto e fiero: sale.
- **Equilibrio (Sugimori):** allo stadio 3 restano la gola bianca e gli occhi tondi.
- **Differenza dall'istrice** (linea 31, anche lui pallina irta da piccolo): da nero il pulcino si distingue per il becco lungo quanto il corpo.
- **Differenza dal colibrì** (linea 5): niente volo da fermo né vortici.
- **Somiglianze:** **Corviknight**, l'uccello corazzato dei Pokémon (nero e blu scuro, con le piastre), e **Skarmory** (ali-lame) ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Skarmory)). Qui testa e petto azzurro cielo, becco lunghissimo e dritto, niente nero e niente ali aperte a lama (nei `--no`).
- **Colori:** niente arancio sul petto (il martin pescatore vero ce l'ha, ma è il colore del Fuoco).
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`).

**Stadio 1** (senza riferimenti)

```text
baby air kingfisher monster, very long straight pointed beak as long as its body, small round body covered in short grey pin feathers still closed in thin sheaths sticking out like little spikes, big round eyes, tiny feet, sitting, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, orange, red, yellow, purple, pink, green, brown, metal, open feathers, hedgehog --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young air kingfisher monster, bright sky blue feathers just burst open, a few broken grey feather sheaths falling off its body, wings raised up in a V, very long straight pointed beak, white throat, slim body, alert eyes, perched leaning forward, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, orange, red, yellow, purple, pink, green, brown, metal, hovering --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult air metal kingfisher monster, its back and folded wings are overlapping polished blue steel plates hanging down behind it like a cloak, its head and chest keep soft sky blue feathers, very long straight pointed beak held forward, white throat, round sharp eyes, standing tall and proud, perched, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, orange, red, yellow, purple, pink, green, brown, black feathers, open wings, helmet --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** lo stadio 1 è una pallina con gli aghi grigi e il becco lunghissimo? Lo stadio 2 è azzurro, con le ali alzate e qualche guaina che cade? Allo stadio 3 il metallo sta solo su schiena e ali chiuse, mentre testa e petto restano piume azzurre? Non sembra Corviknight (niente nero)?

### Forme scelte (2026-12-08)

Generate da Davide coi prompt qui sopra, senza riferimenti. Concept in `art/concept/martin_1..3.png`, sprite in `art/sprites/martin_1..3.png`.

- **Stadio 1:** pulcino tondo grigio coperto di guaine a spuntone, testa azzurra, becco lunghissimo; Midjourney gli ha dato un collo lungo che il prompt non chiedeva (tenuto).
- **Stadio 2:** azzurro, ali alzate a V, gola chiara. Le piume che volavano via dietro sono state tolte (Davide).
- **Stadio 3:** in piedi, mantello di piastre su schiena e ali, testa e corpo azzurri, petto azzurro chiaro. Le piastre uscivano azzurre, più cristallo che acciaio: portate al grigio acciaio (scelta di Davide), e anche il becco. Il grigio tocca solo piastre e becco: il resto tiene il suo colore (Davide, 2026-12-08, dopo un primo tentativo che ingrigiva tutto il corpo).
- **Correzioni** (`sprite_retouch.json`): zampe arancioni dello stadio 2 rese grigie (arancione = Fuoco); nello stadio 3 pancia lilla resa azzurro chiaro, linee interne bordeaux rese scure, zampe viola rese grigie, scarabocchi attorno ai piedi e sulla punta della coda tolti senza riquadri, togliendo solo le righe nere lontane dalle zampe e dalla coda (opzione `away`), così i piedi tengono la loro forma, piastre e becco grigio acciaio. Le piastre si prendono intere, una per una, chiuse dal loro contorno (opzione `share` della pipeline), e il becco con la sua zona (`seed`): niente riquadri, così il grigio non sborda sul viso o sul corpo.
- **Grandezze:** `stage_scale` 0,55 / 1,0 / 1,5 nel foglio delle linee; nel gioco `sprite_size` circa 0,9 / 1,6 / 2,4 quando la linea avrà i dati.

---

## 31. Metallo → Fulmine — Istrice (fatta, 2026-12-08)

### L'idea: il mito che diventa vero

Terza versione, approvata da Davide il 2026-12-08 ("sì, scrivi la scheda"). Prima bocciate: l'istrice-calamita (2026-12-01, sostituito dalla tartaruga alligatore), i "tre aculei parafulmine" (prima stesura del quarto giro) e il "sonaglio che tuona" (seconda stesura, bocciato da Davide dopo averlo generato il 2026-12-07; il motivo non è stato detto).

**Da dove viene la logica.** Due fatti:

- **Il mito:** fin dall'antichità si crede che l'istrice spari gli aculei; a Plinio il Vecchio è attribuita la frase "li scaglia come tanti proiettili" (citazione di seconda mano, il passo latino non è stato verificato). È falso: quando l'istrice si scuote gli cadono aculei già allentati, e da lì viene la leggenda ([Johns Hopkins Press](https://press.jhu.edu/newsroom/wild-thing-how-do-quills-work), [Outdoor Nebraska](https://digital.outdoornebraska.gov/nebraskaland-magazine/animal-myths-separating-fact-from-fiction), [Snopes](https://www.snopes.com/critters/wild/porcupine.asp)).
- **Il cucciolo:** nasce con gli aculei morbidi, che si induriscono all'aria in poche ore ([WCS, Bronx Zoo](https://newsroom.wcs.org/News-Releases/articleType/ArticleView/articleId/9028/North-American-Porcupine-Born-at-WCSs-Bronx-Zoo.aspx), [Smithsonian](https://nationalzoo.si.edu/animals/news/curious-about-quills)).

Il **Metallo** è l'indurirsi degli aculei; il **Fulmine** è il mito che si avvera: l'aculeo scagliato come un dardo, veloce come un fulmine, come la saetta che Zeus lancia. Come per l'elefante, la causa viene da un mito, non da fuori.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Appena nato: aculei ancora morbidi | Gli aculei si sono induriti in acciaio | Il mito si avvera: li scaglia |
| **Il corpo** | Pallina tonda e bassa, aculei corti argento chiaro, morbidi come pelo | Cresta altissima di aghi d'acciaio dritti verso l'alto | Accucciato in avanti, pronto al lancio, la cresta **piegata in avanti sopra la testa** |
| **Sagoma da nera** | Una pallina arruffata | Un ventaglio dritto verso l'alto | Un'onda che si piega in avanti, sul punto di rompersi |
| **Cosa cambia e perché** | — | Gli aculei si induriscono e si rizzano, come fa l'istrice vero quando ha paura | La cresta si carica e si piega in avanti per scagliare |
| **Fulmine** | — | — | **Tutti gli aculei** diventano saette gialle (deciso da Davide il 2026-12-08); la cresta lunga resta piegata in avanti |

- **Tratto che sporge:** la cresta sulla testa e sulla schiena, in tutti e tre gli stadi: un ciuffetto, poi un ventaglio dritto, poi l'onda piegata in avanti.
- **Il secondo elemento prende gli aculei, tutti:** eccezione voluta da Davide il 2026-12-08 ("trasforma tutti gli aculei in saette"), dopo aver provato lo stadio 3 con le saette solo sulla cresta. Il corpo resta grigio acciaio.
- **Postura:** sempre su quattro zampe; raccolto, poi impettito, poi proteso in avanti verso il bersaglio.
- **Equilibrio (Sugimori):** allo stadio 3 restano gli occhi grandi e il nasino dello stadio 1.
- **Somiglianze:** **Jolthog** di Palworld, un riccio con gli aculei a forma di fulmine ([Sportskeeda](https://sportskeeda.com/mmo/5-palworld-pal-designs-similar-popular-pokemon)); il Porquillion di Pikmin 4. Con tutti gli aculei a saetta la somiglianza con Jolthog cresce: lo distinguono il corpo da istrice (cresta lunga, non un riccio: nei `--no` *hedgehog*), la cresta piegata in avanti e il corpo d'acciaio.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`).

**Stadio 1** (senza riferimenti)

```text
baby metal porcupine monster, a small tuft of slightly longer quills sticking up on top of its head, short soft fluffy pale silver quills all over its back like fur, tiny round body, small dark nose, big round eyes, short stubby legs, sitting curled up, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, lightning, blue, purple, pink, green, red, orange, brown, sharp spikes, hedgehog --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young metal porcupine monster, a very tall crest of long straight steel needle quills standing straight up on its head and back, shorter steel quills on its sides, dark grey body, small dark nose, big alert eyes, standing proudly on four legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, lightning, blue, purple, pink, green, red, orange, brown, hedgehog --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult metal lightning porcupine monster, every quill on its body is a bright yellow zig-zag lightning bolt, its crest of very long lightning quills bends forward over its head ready to be thrown, heavy dark steel grey body, crouching forward on four legs ready to pounce, big fierce eyes, small dark nose, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, purple, pink, green, red, orange, brown, hedgehog, grey quills, wings, humanoid --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** lo stadio 1 è una pallina con gli aculei morbidi (non punte)? Lo stadio 2 ha la cresta altissima e dritta, tutta grigia? Allo stadio 3 tutti gli aculei sono saette gialle, il corpo resta grigio e la cresta è piegata in avanti sopra la testa? Sembra un istrice e non un riccio?

### Forme scelte (2026-12-08)

Generate da Davide coi prompt qui sopra (stadio 3 con tutti gli aculei a saetta) e mandate in ordine. Concept in `art/concept/istrice_1..3.png`, sprite in `art/sprites/istrice_1..3.png`.

- **Stadio 1:** pallina seduta, aculei bianchi morbidi come pelo, ciuffo sulla testa.
- **Stadio 2:** cresta altissima di aghi grigio-blu dritti, corpo scuro.
- **Stadio 3:** accucciato in avanti, tutti gli aculei sono saette gialle (la cresta non è piegata in avanti), artigli rossi.
- **Colori:** i corpi sono marrone-prugna scuro, non grigio acciaio come voleva la scheda: Davide li tiene così. Correzioni chieste da Davide il 2026-12-08 (`sprite_retouch.json`): il contorno blu scuro degli stadi 1 e 2 reso scuro neutro, gli artigli rossi dello stadio 3 resi grigi.
- **Grandezze:** `stage_scale` 0,55 / 1,0 / 1,5 nel foglio delle linee; nel gioco `sprite_size` circa 0,9 / 1,6 / 2,4 quando la linea avrà i dati.

---

## 32. Fulmine → Corruzione — Lucciola (fatta, 2026-12-07)

### L'idea: la luce che impara a mentire

Terza versione, approvata da Davide il 2026-12-07 ("sì, scrivi la scheda"). La seconda stesura partiva dalla **larva** (corpo lungo, piatto, a segmenti) e Davide, provandola, l'ha bocciata: dalla larva all'adulta il salto non si capiva, e ne veniva "un insetto innaturale senza senso, mezzo lombrico". Qui **resta sempre un coleottero riconoscibile**: testa, scudo dietro la testa, le due ali dure (elitre), l'addome con la luce. Cambiano postura, zampe e luce.

**Da dove viene la logica.** Le lucciole usano i lampi per corteggiarsi; le femmine del genere *Photuris*, le "femme fatale", **copiano i lampi di altre specie** per attirare i maschi e mangiarseli ([Wikipedia](https://en.wikipedia.org/wiki/Photuris), [KQED](https://www.kqed.org/science/1919946/so-sometimes-fireflies-eat-other-fireflies)). La luce nasce come richiamo (Fulmine) e finisce come inganno (Corruzione): il cambiamento viene dal comportamento dell'animale, non da fuori.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Non vola ancora: posato a terra, la luce già accesa | Vola e lampeggia per chiamare | Imita la luce degli altri per cacciarli |
| **Il corpo** | Coleotterino tondo, ali chiuse, testa grande, occhioni | Elitre alzate e ali trasparenti aperte, in volo orizzontale | Dritto in aria, le zampe davanti lunghe e protese per afferrare |
| **La luce** | Una grossa goccia gialla accesa in fondo al corpo | Più grande, con zig-zag di scintille attorno: il lampo | **Rosa, con un grande occhio disegnato**: una luce finta |
| **Sagoma da nera** | Una cupoletta bassa posata a terra | Un insetto orizzontale con le ali aperte | Un insetto verticale con le zampe protese e l'addome che pende sotto |
| **Cosa cambia e perché** | — | Apre le ali e impara a lampeggiare, come le lucciole adulte | Impara a imitare: la luce diventa un'esca e le zampe si allungano per afferrare |
| **Corruzione** | — | — | La luce dell'addome |

- **Tratto che sporge:** la luce in fondo al corpo, sempre più grande in tutti e tre gli stadi.
- **Il secondo elemento prende una parte sola:** la luce dell'addome. Il corpo resta scuro con i bordi gialli.
- **Postura:** posato, in volo orizzontale, dritto in volo: sale.
- **Equilibrio (Sugimori):** allo stadio 3 restano gli occhioni dello stadio 1.
- **Differenza dal lombrico** (linea 15): niente larva, niente corpo lungo (nei `--no`: *worm, larva, long body*).
- **Somiglianze:** **Volbeat e Illumise**, le lucciole dei Pokémon, in piedi come persone, con la coda che brilla ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Volbeat)). Qui resta un insetto (niente figura umana) e la luce finale è rosa con l'occhio. Attenzione anche alla falena (linea 9), che ha già un insetto con le ali: la lucciola si distingue per le elitre e la luce in fondo.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`), perché la postura cambia molto da uno stadio all'altro.

**Stadio 1** (senza riferimenti)

```text
baby lightning firefly beetle monster, the big round end of its body glows bright yellow, small round beetle with its dark wing covers closed, yellow edges on its wing covers and head shield, small round head with two long antennae, six short legs, big round eyes, sitting on the ground, oversized head, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, purple, pink, green, red, orange, brown, grey, open wings, worm, larva, long body, humanoid --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young lightning firefly beetle monster, the round end of its body is big and glows bright yellow with small zig-zag yellow sparks around it, flying level with its dark wing covers raised and two clear wings open, dark beetle body with yellow edges, head shield, two long antennae, six thin legs tucked under, big eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, purple, pink, green, red, orange, brown, grey, worm, larva, long body, humanoid, standing upright --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult lightning corruption firefly beetle monster, the huge round end of its body hangs below it and glows bright pink with a big eye pattern on it, long thin front legs reaching forward to grab, dark beetle body with yellow edges, head shield, dark wing covers raised and two clear wings open, two long antennae, big eyes, hovering upright, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, purple, green, red, orange, brown, grey, worm, larva, long body, humanoid, standing on legs --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** in tutti e tre si riconosce lo stesso coleottero (scudo dietro la testa, elitre, luce in fondo)? Lo stadio 1 è tondo e posato, con le ali chiuse? Lo stadio 2 vola orizzontale con le scintille a zig-zag attorno alla luce? Allo stadio 3 l'occhio rosa sta sull'addome, non sulla testa, e le zampe davanti sono protese? Non sembra una figura umana, né un verme?

### Forme scelte (2026-12-07)

Generate da Davide coi prompt qui sopra e mandate in ordine. Concept in `art/concept/lucciola_1..3.png`, sprite in `art/sprites/lucciola_1..3.png`.

- **Stadio 1:** coleotterino tondo posato, elitre chiuse, luce gialla in fondo.
- **Stadio 2:** in volo, elitre alzate e ali trasparenti, grande luce gialla. Il contorno era in parte rosso scuro: reso scuro come gli altri (`sprite_retouch.json`, `lucciola_2`). Le scintille a zig-zag staccate dal corpo e l'alone attorno alla luce si perdono col ritaglio dello sfondo.
- **Stadio 3:** zampe davanti protese ad artiglio, luce rosa-rossa con l'occhio che pende sotto, venature arancio sulle elitre; anche qui le scintille staccate si perdono.
- **Grandezze:** lo stadio 1 riempie il riquadro e il corpo dello stadio 3 è piccolo fra ali e luce: `stage_scale` 0,5 / 0,9 / 1,6 nel foglio delle linee; nel gioco `sprite_size` circa 0,8 / 1,45 / 2,55 quando la linea avrà i dati.

---

## Il quinto giro: le ultime 4 coppie (2026-12-26)

Chiesto da Davide ("passiamo a nuove 8 linee"). Contando le linee fatte, le combinazioni di elementi sono 36 (8 a un elemento e 28 coppie) e ne mancavano solo 4: Fuoco/Fulmine, Acqua/Aria, Terra/Corruzione, Natura/Metallo. Deciso da Davide il 2026-12-26: **solo 4 linee, una per coppia**, così il roster ha **un mostro per ogni combinazione** (36). L'ordine degli elementi non fa una combinazione nuova (per debolezze e resistenze conta la coppia); cambia solo quale elemento ha l'attacco base e quale arriva evolvendo, e si sceglie con l'idea di ogni linea. Il secondo elemento si prende evolvendo, come nel terzo e quarto giro. Scartato il primo piano di Claude (le 4 coppie nei due versi, 8 linee: due mostri per coppia). **Le 4 linee sono generate (2026-12-26): con la 36 ogni combinazione di elementi ha il suo mostro.**

**Metodo:** una linea alla volta; per ognuna Claude propone 3 idee (concetto, perché cambia, le tre sagome), Davide sceglie, poi scheda e prompt. Valgono le regole del quarto giro e le tre lezioni di `STUDIO_MONSTER_DESIGN.md` (niente "animale + elemento", niente animale che diventa un oggetto, niente mostro che fa da contenitore).

| # | Linea | Coppia (verso da scegliere con l'idea) | Quando | Parte che prende | Reazione |
| --- | --- | --- | --- | --- | --- |
| 33 | Ghepardo (fatta, 2026-12-26) | Fuoco → Fulmine | stadio 2 | le lacrime; allo stadio 3 anche sciabole, punta della coda e macchie a zig-zag | Detonazione |
| 34 | Rana che medita (fatta, 2026-12-26) | Acqua → Aria | stadio 3 | anelli di vento attorno al corpo (i veli chiesti non sono usciti) | Risacca |
| 35 | Gipeto armato d'ossa (fatta, 2026-12-26) | Corruzione → Terra | stadio 3 | l'armatura d'ossa (ocra) | Spolpato |
| 36 | Bruco di ferro (fatta, 2026-12-26) | Natura → Metallo | stadio 2 | il guscio della crisalide; allo stadio 3 corazza, lame, mandibole e ali | Innesto |

Animali già usati o scartati, da non riproporre: i 32 delle linee fatte, più cammello, rana pescatrice, pangolino, cinghiale, marmotta, granchio eremita, capibara, ragno, nibbio, rondine, gatto, ganga, torpedine, bradipo, ippopotamo (26a, da parte).

---

## 33. Fuoco → Fulmine — Ghepardo (fatta, 2026-12-26)

### L'idea: il fuoco che impara la fretta

Idea di Claude, scelta da Davide il 2026-12-26 fra tre (scartati il gamberetto pistola, troppo vicino a Clawitzer, e lo yak col temporale di fumo). Il verso è Fuoco → Fulmine: nasce di Fuoco, il Fulmine arriva evolvendo.

**Da dove viene la logica.** Due fatti veri del ghepardo:

- **La criniera del cucciolo.** I cuccioli hanno lungo schiena e collo una criniera di pelo lungo grigio-argento, che sparisce crescendo (fra i 3 e i 6 mesi, le fonti non concordano). Forse li fa sembrare un tasso del miele da lontano, ma è un'ipotesi non provata ([IFLScience](https://www.iflscience.com/why-do-cheetah-cubs-look-so-dramatically-different-from-mom-it-could-be-a-clever-costume-82157), [Nat Hab](https://nathab.com/blog/cheetah-adaptation-survival-of-the-fastest-on-international-cheetah-day)).
- **Le "lacrime".** Due strisce nere dagli occhi alla bocca. La spiegazione più citata: assorbono la luce e riducono il riverbero negli occhi durante la caccia, come il nero sotto gli occhi degli atleti; ma la funzione non è certa ([National Zoo](https://www.nationalzoo.si.edu/node/6886), [GBIF](https://www.gbif.org/species/113275759)).

Da noi la criniera del cucciolo è **di fuoco** (Fuoco, la trasformazione): un fuoco in cui il piccolo si nasconde. Crescendo, la criniera si consuma e il fuoco smette di essere una cosa da mostrare: diventa la corsa. Lo scatto del ghepardo è l'istante (Fulmine), e il fulmine si vede proprio dove il ghepardo vero ha il segno della caccia: **le lacrime**.

**Superato in parte dopo le prime prove (Davide, 2026-12-26):** la corsa è diventata lo stadio 2 e lo stadio 3 è nuovo. Vedi "Lo stadio 3 rifatto", più sotto.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il cucciolo nascosto nel fuoco | Il fuoco si ritira: cresce per correre | Lo scatto: il fuoco è diventato fulmine |
| **Il corpo** | Testa grande, occhi grandi, corpo tondo, zampe corte; pelo rosso-arancio a macchie scure | Zampe lunghe e corpo più snello, testa più piccola; la criniera si è ritirata sul collo | Corpo lungo e basso, testa piccola (come il ghepardo vero), zampe lunghe, coda lunga tesa dietro; in piena corsa, a metà falcata |
| **La criniera di fuoco** | Alta, dalla testa alla base della coda: è la cosa che sporge | Corta, solo sulla nuca | Una cresta corta sulla nuca, piegata indietro dalla corsa |
| **Le lacrime** | Strisce scure normali | Due piccoli fulmini gialli sotto gli occhi | Due fulmini gialli lunghi che partono dagli occhi e corrono indietro lungo il collo |
| **Sagoma da nera** | Una pallina con una cresta di fiamme alta sulla schiena | Un felino magro a zampe lunghe con un ciuffo sulla nuca | Una linea lunga e bassa in volo, zampe allungate avanti e indietro |
| **Cosa cambia e perché** | — | Il cucciolo perde la criniera come il ghepardo vero; il corpo si allunga per correre, e nelle lacrime si accende il primo fulmine | Il fuoco non si mostra più: è nella corsa, e la corsa è l'istante; il fulmine delle lacrime si allunga con la velocità |
| **Fulmine** | — | Le lacrime, piccole | Le lacrime, lunghe lungo il collo |

- **Tratto che sporge:** allo stadio 1 la criniera di fuoco alta; agli stadi 2 e 3 le zampe lunghe e la coda lunga. Da verificare nelle prove che lo stadio 3 resti riconoscibile con la sola cresta corta.
- **Il secondo elemento:** una parte sola, le lacrime, dallo stadio 2 (scelta di Davide, 2026-12-26).
- **Postura:** sempre a quattro zampe; da uno stadio all'altro si allunga e si abbassa, mai il contrario. Stadio 3 in piena corsa (scelta di Davide, 2026-12-26: la sagoma più forte; da tenere d'occhio quando si anima, perché il mostro è sempre "in volo").
- **Colori:** il ghepardo vero è giallo-fulvo, ma il giallo è del Fulmine: il pelo va **rosso-arancio**, con macchie marrone scuro e pancia crema (col contorno scuro). Il giallo compare solo nelle lacrime (dallo stadio 2) ed è nei `--no` allo stadio 1; dopo, nei `--no` c'è il pelo dorato.
- **Equilibrio (Sugimori):** allo stadio 3 restano gli occhi grandi e alti (il ghepardo vero li ha alti sulla testa) e la cresta di fiamme sulla nuca, ultimo pezzo della criniera del cucciolo (scelta di Davide, 2026-12-26).
- **Somiglianze:** **Litleo e Pyroar**, i leoni di fuoco dei Pokémon, con la criniera di fiamme attorno alla testa ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Pyroar_(Pok%C3%A9mon))): la nostra criniera corre lungo la schiena, non attorno al muso, e allo stadio 3 ne resta solo una cresta corta sulla nuca. **Raikou**, la tigre del fulmine, ha come base la tigre ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Raikou_(Pokemon))): niente strisce, niente nuvola sulla schiena. Gli altri felini del gioco: il leone dente di leone (linea 14), grosso e con la criniera di semi; qui magro, lungo e basso.
- **Differenza dal furetto mascherato** (linea 1, Fuoco, anche lui lungo con il fuoco attorno agli occhi): il furetto è basso con zampe corte e la maschera di fuoco; il ghepardo ha zampe lunghe, macchie e il fulmine nelle lacrime. Da controllare nelle prove che lo stadio 3 non ricordi il furetto.

Decisioni di Davide (2026-12-26): **il Fulmine arriva allo stadio 2** (lacrime piccole, poi lunghe allo stadio 3); **stadio 3 in piena corsa**; **allo stadio 3 resta una cresta corta di fiamme sulla nuca**.

- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`), come la formica: la sagoma cambia molto e i riferimenti la terrebbero ferma. Se fra gli stadi cambiano troppo colori o macchie, si rifanno lo stadio 2 e il 3 con lo stadio 1 come riferimento.

**Stadio 1** (senza riferimenti)

```text
baby fire cheetah monster, tall crest of orange flames running along its back from its head to the base of its tail, red-orange fur with small dark brown spots, cream belly, dark tear marks under its eyes, oversized round head, big round eyes, short legs, small round body, standing on four legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, golden fur, tan fur, blue, purple, pink, green, grey, mane around the head, stripes, wings, cloud, lightning --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young fire electric cheetah monster, two small yellow lightning bolt tear marks running down from its eyes, short crest of orange flames on the back of its neck only, long thin legs, slim body, smaller head, red-orange fur with dark brown spots, cream belly, long tail, alert eyes, standing on four legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, golden fur, tan fur, yellow fur, blue, purple, pink, green, grey, mane around the head, flames on its back, stripes, wings, cloud --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult fire electric cheetah monster in full sprint, long low body stretched forward mid-stride, front legs reaching forward and back legs stretched behind, two long yellow lightning bolt tear marks running from its eyes back along its neck, short crest of orange flames on the back of its neck swept backward, small head, big eyes set high, red-orange fur with dark brown spots, cream belly, long tail held straight behind, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, golden fur, tan fur, yellow fur, blue, purple, pink, green, grey, mane around the head, flames on its back, stripes, wings, cloud, lightning around its body, sitting, standing still --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** lo stadio 1 è un cucciolo tondo con la cresta di fiamme alta lungo tutta la schiena? Il pelo è rosso-arancio, non giallo-fulvo, in tutti e tre? Allo stadio 2 le zampe sono lunghe, la cresta è solo sulla nuca e le lacrime sono due piccoli fulmini gialli? Allo stadio 3 è in corsa, lungo e basso, con le lacrime-fulmine lunghe lungo il collo e la cresta corta piegata indietro? Il giallo sta solo nelle lacrime? Niente criniera attorno alla testa (Pyroar), niente strisce (Raikou), niente fulmini sparsi attorno al corpo? Lo stadio 3 non sembra il furetto (linea 1)?

### Lo stadio 3 rifatto (Davide, 2026-12-26)

Davide ha generato stadio 1 e stadio 2. **Lo stadio 2 è l'immagine uscita col prompt della corsa** (scritto per lo stadio 3): ghepardo in piena corsa con la cresta corta e le lacrime-fulmine che corrono sul collo. Per lo stadio 3 Davide chiede una forma nuova: **coda elettrica, denti a sciabola, una lunga criniera di fuoco, in posa fiera da gatto in piedi**. Scelte di Davide: la criniera parte **dalla nuca e scende lungo la schiena** (non attorno al muso, che sarebbe Pyroar); il Fulmine prende **le lacrime e la coda** (due parti, eccezione voluta da Davide come per elefante e formica).

- **Il racconto:** il cucciolo si nasconde nel fuoco; il giovane lo spende tutto nella corsa; l'adulto non deve più né nascondersi né scappare. Il fuoco ricresce lungo come una criniera da re, i denti si fanno sciabole e il fulmine, dopo le lacrime, carica anche la coda.
- **Sagoma da nera:** un felino alto e snello in piedi, testa alta, con la criniera lunga che scende dalla nuca sulla schiena, la coda alzata e piegata in alto, le sciabole sotto il muso. Dallo stadio 2 cambia tutto: da linea lunga e bassa a figura alta e fiera.
- **Postura:** dalla corsa in avanti alla posa in piedi, fiera; quattro zampe a terra.
- **Coda elettrica, diversa dal lemure** (linea 6, la coda ad anelli che si accende come una batteria): qui niente anelli accesi e niente coda a forma di fulmine (Pikachu e Raichu); la coda è di pelo, e la sua punta crepita di elettricità gialla.
- **Somiglianze:** Pyroar (criniera di fuoco attorno al muso): qui la criniera sta dietro, su nuca e schiena; nei `--no` "mane around the face" e "mane on the chest". Denti a sciabola: lo smilodonte vero, che però non è un ghepardo; per Raikou (anche lui con le sciabole) niente strisce e niente nuvola. Il gatto in piedi fiero è una posa comune, non un mostro preciso; il nome del gioco a cui pensava Davide non va nel prompt.
- **Come si genera:** senza riferimenti (solo `--sref`); se i colori si allontanano troppo dallo stadio 2, si rifà con lo stadio 2 come riferimento.

**Stadio 3** (senza riferimenti)

```text
adult fire electric cheetah monster, long flowing mane of orange flames from the back of its head down along its neck and back, two long saber fangs hanging from its upper jaw, two yellow lightning bolt tear marks running from its eyes, long tail curled up high with its end crackling with jagged yellow electricity, standing tall and proud on four long straight legs, head held high, chest out, slim elegant body, small head, red-orange fur with dark brown spots, cream belly, sharp eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, golden fur, tan fur, yellow fur, blue, purple, pink, green, grey, mane around the face, mane on the chest, stripes, wings, cloud, sitting, running, crouching --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** è in piedi, alto e fiero, con la testa alta? La criniera di fuoco parte dalla nuca e scende lunga sulla schiena, senza girare attorno al muso? Le sciabole si vedono sotto il muso? Ci sono le lacrime-fulmine e la punta della coda che crepita di giallo, senza che la coda sia a forma di fulmine? Il pelo è rosso-arancio a macchie come negli stadi 1 e 2?

**Prima prova dello stadio 3 (Davide, 2026-12-26):** "mi piace ma mi sembra ancora poco": è lo stadio 2 messo in piedi. Della prima prova vanno bene posa fiera, sciabole, lacrime e coda che crepita; la criniera è uscita corta e non lunga sulla schiena. Davide chiede: **più muscoloso**, e **le macchie nere a forma di fulmine**. Così il Fulmine si legge anche dalla forma (regola 9 di `STUDIO_MONSTER_DESIGN.md`) e prende anche le macchie: terza parte, voluta da Davide.

- **Sagoma:** dal corpo snello dello stadio 2 a un corpo grosso, petto largo, spalle pesanti e zampe spesse: lo stadio 3 si distingue dal 2 già da nero.
- **Le macchie:** fulmini piccoli e separati, neri, non strisce lunghe (le strisce sarebbero tigre, cioè Raikou).
- **Come si genera:** con l'Edit Model e **la prima prova come riferimento**, così restano posa, sciabole e coda che a Davide piacciono. Se cambia troppo poco (corpo ancora snello, macchie tonde), si rifà senza riferimenti.

**Stadio 3, seconda prova** (riferimento: la prima prova)

```text
adult fire electric cheetah monster, big muscular body with broad chest and heavy shoulders, thick powerful legs, black spots shaped like small lightning bolts all over its red-orange fur, huge long mane of orange flames flowing from the back of its head down to the middle of its back, two long saber fangs hanging from its upper jaw, two yellow lightning bolt tear marks running from its eyes, long tail curled up high with its end crackling with yellow electricity, standing tall and proud on four legs, head held high, cream belly, sharp eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, golden fur, tan fur, yellow fur, round spots, blue, purple, pink, green, grey, mane around the face, mane on the chest, stripes, thin legs, skinny body, wings, cloud, sitting, running, crouching --sref [LINK_STILE]
```

**Cosa guardare:** da nero è più grosso dello stadio 2 (petto, spalle, zampe)? Le macchie sono fulmini piccoli e neri, non tonde e non strisce? La criniera scende lunga sulla schiena? Restano posa fiera, sciabole, lacrime e punta della coda gialla?

**Seconda prova (Davide, 2026-12-26):** "troppo, così non sembra più un ghepardo". Corpo da leone o da orso, testa grossa, macchie tonde fitte con dentro un fulmine giallo disegnato come un'icona. La criniera lunga sulla schiena invece è venuta bene. Analisi di Claude: "big muscular, broad chest, heavy shoulders, thick legs" ha spinto troppo; "spots shaped like lightning bolts" ha dato icone dentro cerchi.

**Terza prova: la via di mezzo.** I muscoli si dicono con il corpo vero del ghepardo: **petto profondo e vita stretta**, zampe lunghe coi muscoli segnati, testa piccola e tonda: atletico, non massiccio. Le macchie: **poche, piccole, nere, a zig-zag**, senza giallo dentro; cerchi, icone e macchie fitte nei `--no`. Riferimento: **la prima prova** (quella snella in piedi), non la seconda.

**Aggiunta di Davide (2026-12-26), prima di generare la terza prova:** **la punta della coda e le sciabole a forma di saetta**, gialle a zig-zag. Il Fulmine prende così lacrime, sciabole, punta della coda e macchie. Rischio da guardare: Raichu ha la coda che finisce in un fulmine; qui la coda è lunga, maculata e alzata ad arco, e solo la punta è una saetta.

**Stadio 3, terza prova** (riferimento: la prima prova)

```text
adult fire electric cheetah monster, lean athletic muscular body, deep chest and narrow waist, long legs with defined muscles, small round head, sparse small black zigzag spots on its red-orange fur, long mane of orange flames flowing from the back of its head down to the middle of its back, two long saber fangs shaped like jagged yellow lightning bolts hanging from its upper jaw, two yellow lightning bolt tear marks running from its eyes, long thin tail curled up high, the tip of its tail is a jagged yellow lightning bolt, standing tall and proud on four legs, head held high, cream belly, sharp eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, golden fur, tan fur, yellow fur, yellow spots, round spots, circles, icons, dense spots, big head, heavy body, bulky, lion, bear, blue, purple, pink, green, grey, mane around the face, mane on the chest, stripes, wings, cloud, sitting, running, crouching --sref [LINK_STILE]
```

**Cosa guardare:** le sciabole e la punta della coda sono saette gialle a zig-zag? Si riconosce un ghepardo (testa piccola, zampe lunghe, vita stretta)? È più robusto dello stadio 2 senza essere massiccio? Le macchie sono poche, nere, a zig-zag, senza giallo dentro? La criniera lunga sulla schiena resta come nella seconda prova?

**Terza prova (Davide, 2026-12-26):** "questa mi piace", con le sciabole a saetta, le macchie nere a zig-zag e la criniera lunga sulla schiena. Ma la coda: Davide preferiva quella della **prima prova**, e la punta non è venuta a saetta (è una corona di scariche). Si sistema solo la coda, **nell'editor di Midjourney**: col pennello Erase si cancella la coda (meglio un pennello piccolo, così il resto non cambia) e si rigenera la zona con un prompt che descrive solo la coda ([documentazione di Midjourney](https://docs.midjourney.com/docs/the-web-editor)). Se la punta a saetta non esce nemmeno così, la disegna Claude sullo sprite.

**Prompt per la zona cancellata (solo la coda)**

```text
thick long red-orange tail with small black zigzag spots curled up high, its pale tip shaped like a single jagged yellow lightning bolt, soft glowing yellow sparks around the tip, pixel art monster sprite, thick dark outline, flat saturated colors, plain light grey background --no text, shadow, purple, crown of sparks, ring of lightning --sref [LINK_STILE]
```

### Forme scelte (2026-12-26)

Generate da Davide. Concept in `art/concept/ghepardo_1..3.png`, sprite in `art/sprites/ghepardo_1..3.png`.

- **Stadio 1:** il cucciolo con la cresta di fiamme alta dalla testa alla coda, col prompt dello stadio 1.
- **Stadio 2:** l'immagine in piena corsa, uscita col prompt scritto per lo stadio 3: cresta corta sulla nuca, lacrime-fulmine che corrono sul collo.
- **Stadio 3:** la terza prova, in piedi e fiero, con le sciabole a saetta, le macchie nere a zig-zag e la criniera lunga sulla schiena; la coda rifatta da Davide nell'editor di Midjourney, con la punta a saetta.
- **Correzioni** (`tools/sprite_retouch.json`): stadio 1, bianco degli occhi e ombre della pancia da lilla a grigio caldo; stadi 2 e 3, ombre di pancia e zampe da grigio-verde e grigio-azzurro a bruno rossiccio (grigio e azzurro sono di Metallo e Acqua); stadio 3, tolti gli aloni gialli sfumati attorno alla punta della coda (cancellazione con `away`, che lascia stare la saetta). Grandezze: stadio 1 a 0,55 e stadio 3 a 1,45, come la formica.

---

## 34. Acqua → Aria — Rana che medita (fatta, 2026-12-26)

### L'idea: la rana che medita finché si alza nel vento

Idea di Davide (2026-12-26) sulla rana volante proposta da Claude: **ispirata al Buddha**, una rana che **levita**, un po' buddhista, col **gozzo da rospo**. Scartate le altre due proposte (libellula e pinguino: sarebbero stati il quinto insetto e il quinto uccello).

**Da dove viene la logica.** Tre cose vere:

- **La rana volante di Wallace:** depone le uova in un nido di schiuma sui rami sopra l'acqua; quando il nido si sfalda, i girini cadono in acqua. Da adulta si lancia dai rami e plana aprendo le zampe palmate come vele ([AmphibiaWeb](https://amphibiaweb.org/species/4524), [Animal Diversity Web](https://animaldiversity.org/accounts/Rhacophorus_nigropalmatus)). È il passaggio dall'acqua all'aria.
- **La rana zen di Sengai:** il monaco zen Sengai (1750-1837) dipinse una rana seduta in meditazione con la scritta "Se meditando si diventasse Buddha…": la rana sta già seduta come in zazen ([Daruma Museum](https://darumamuseumgallery.blogspot.jp/2007/10/sengai-gibon.html)). Le traduzioni dell'iscrizione non concordano del tutto; il senso della battuta sì.
- **Il gozzo:** il sacco vocale si gonfia d'aria e fa risuonare il canto, che arriva molto più lontano ([Wikipedia](https://en.wikipedia.org/wiki/Vocal_sac)).

L'**Acqua** è il girino e la pelle della rana (Acqua, la memoria); meditando, la rana si alza: la pelle fra le dita, quella con cui la rana volante vera plana, diventa **veli di vento** su cui resta sospesa (Aria, ciò che passa).

Scelte di Davide (2026-12-26): l'Aria prende **la palmatura delle zampe**; i tratti del Buddha sono **pancia tonda, bozzo in cima alla testa, puntino sulla fronte** (niente vesti né oggetti: solo il corpo); lo stadio 1 è un **girino**.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il girino caduto in acqua | La rana seduta che medita | La rana sospesa nel vento |
| **Il corpo** | Girino tondo blu, testa enorme, coda lunga ondulata, due zampette dietro che spuntano; già un bozzetto sulla testa | Rana tozza da rospo, pelle a bozzi, pancia grande e tonda, gozzo gonfio sotto il mento, seduta a gambe incrociate con le mani palmate sulle ginocchia; bozzo in cima alla testa, puntino sulla fronte; della coda resta un moncherino | La stessa posa, sollevata da terra; più grande, il gozzo più gonfio; la pelle fra le dita di mani e piedi si allunga in veli larghi di vento |
| **Sagoma da nera** | Una goccia con la coda | Una pera seduta, larga in basso, col gozzo | Una pera seduta con quattro veli larghi che si aprono ai lati: un rombo |
| **Cosa cambia e perché** | — | Il girino diventa rana (la metamorfosi vera) e si siede come la rana di Sengai | Meditando si alza: la pelle palmata con cui la rana volante vera plana diventa vento |
| **Aria** | — | — | La palmatura di mani e piedi |

- **Tratto che sporge:** allo stadio 1 la coda lunga; agli stadi 2 e 3 il gozzo e le mani palmate larghe (i veli allo stadio 3).
- **Il secondo elemento:** una parte sola, la palmatura, allo stadio 3.
- **Postura:** dal girino che nuota alla rana seduta, poi seduta e sospesa: sempre più in alto, mai indietro. La sospensione si legge dai veli e da un piccolo vortice sotto; lo script appoggia comunque lo sprite in basso.
- **Occhi:** aperti e calmi, mai chiusi né socchiusi come nelle statue (regola 10: niente pose addormentate). Nei `--no` anche "half-closed eyes".
- **Colori:** pelle blu (Acqua), pancia crema col contorno scuro; i veli di vento azzurrino chiaro con righe di vento, col contorno scuro (lo sfondo è grigio chiaro). Acqua e Aria hanno colori vicini: i veli si devono leggere dalla forma (sbuffi e righe che girano), non solo dal colore. L'azzurrino è nei `--no` fino allo stadio 3.
- **Rispetto:** è una rana ispirata alla meditazione, non una statua del Buddha: niente vesti, collane, fiori di loto, aureole (fiori e aureole nei `--no`; vesti e collane tolte dai `--no` perché facevano bloccare il prompt, vedi sotto).
- **Somiglianze:** **Poliwag**, il girino dei Pokémon con la spirale sulla pancia: qui niente spirale (nei `--no`). **Croagunk e Toxicroak**, rane con le sacche gonfie sulle guance: qui un gozzo solo sotto il mento, e la posa seduta. **Politoed e Seismitoad** (rane e rospi coi bozzi): da controllare la sagoma seduta. I rospi saggi che meditano esistono anche in altri giochi e cartoni: la nostra si distingue per i veli di vento e il girino. Fra le nostre linee: l'axolotl (linea 20) è un anfibio, ma con le branchie e in piedi.
- **Come si generano:** stadio 1 e stadio 2 senza riferimenti (solo `--sref`): la sagoma cambia tutta. **Stadio 3 con lo stadio 2 come riferimento** (Edit Model): la posa è la stessa, cambiano grandezza, sospensione e veli.

**Stadio 1** (senza riferimenti)

```text
baby water tadpole monster, long wavy tail, round blue body, oversized round head, big round eyes, a tiny bump on top of its head, two tiny back legs just starting to grow, pale cream belly, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, light blue, sky blue, white, grey, purple, pink, yellow, green, red, orange, spiral belly, arms, wings, wind --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young water frog monster, big puffed-up throat pouch under its chin, sitting cross-legged in a calm meditation pose, big round belly, wide webbed hands resting on its knees, big webbed feet, a round bump on top of its head, a small round dot on its forehead, bumpy toad body, blue body, pale cream belly, short tail, calm open eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, light blue, sky blue, white, grey, purple, pink, yellow, green, red, orange, spiral belly, lotus flower, lily pad, halo, wings, wind --sref [LINK_STILE]
```

**Prompt bloccato (2026-12-26):** Midjourney blocca il prompt dello stadio 2 qualunque cosa succeda. Claude non può provarlo da qui. Ipotesi: "robe, clothes, necklace, beads" nei `--no`, insieme a pancia, pelle e posa seduta, fanno pensare al filtro a una figura svestita. Tolti dai `--no` degli stadi 2 e 3 (una rana non li mette comunque) e "skin" diventato "body"; il "Rispetto" qui sopra resta l'intenzione, controllata a occhio sui risultati. Se è ancora bloccato, si prova la versione più corta qui sotto, che toglie anche gozzo, ginocchia e moncherino.

**Stadio 2, versione corta** (se anche quella sopra è bloccata)

```text
young water frog monster, big round throat sac under its chin, sitting with crossed legs in a calm pose, big round belly, wide webbed hands, big webbed feet, a round bump on top of its head, a small round dot on its forehead, bumpy blue body, pale cream belly, calm open eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, light blue, sky blue, white, grey, purple, pink, yellow, green, red, orange, spiral belly, flower, halo, wings, wind --sref [LINK_STILE]
```

**Stadio 3** (riferimento: lo stadio 2)

```text
adult water air frog monster, levitating in the air in a cross-legged meditation pose, the webbing between its fingers and toes stretched out into wide flowing veils of pale sky-blue wind with swirling lines, big puffed-up throat pouch under its chin, big round belly, a round bump on top of its head, a small round dot on its forehead, bumpy toad body, dark blue body, pale cream belly, calm open eyes, a small swirl of wind under it, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, white, grey, purple, pink, yellow, green, red, orange, spiral belly, lotus flower, lily pad, halo, wings, feathers, cloud, sitting on the ground --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** lo stadio 1 è un girino (non una rana) con la coda lunga e gli occhi grandi? Allo stadio 2 è seduta a gambe incrociate, col gozzo gonfio, la pancia tonda, il bozzo in testa e il puntino sulla fronte, e gli occhi aperti? Allo stadio 3 la posa è la stessa ma sospesa, e i veli escono dalle dita di mani e piedi, larghi e con le righe di vento? L'azzurrino sta solo nei veli? Niente vesti, collane, fiori, aureole; niente spirale sulla pancia?

**Stadi 1 e 2 generati, stadio 3 bloccato (2026-12-26).** Davide ha generato il girino e la rana seduta (con la versione corta dello stadio 2, l'unica passata). Anche il prompt dello stadio 3 viene bloccato: aveva "levitating", "meditation pose", "cross-legged" e "puffed-up throat pouch", come il primo prompt dello stadio 2. Il nuovo prompt usa **solo le parole della versione corta che è passata**, più i veli di vento: "floating in the air" al posto di "levitating", niente "meditation", "cross-legged", "puffed-up", "pouch".

**Stadio 3, versione senza parole bloccate** (riferimento: lo stadio 2 generato)

```text
adult water air frog monster, wide flowing veils of pale sky-blue wind with swirling lines stretched out from the webbing of its hands and feet, floating in the air, sitting with crossed legs in a calm pose, big round throat sac under its chin, big round belly, a round bump on top of its head, a small round dot on its forehead, bumpy dark blue body, pale cream belly, calm open eyes, a small swirl of wind under it, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, white, grey, purple, pink, yellow, green, red, orange, spiral belly, flower, halo, wings, feathers, cloud, ground --sref [LINK_STILE]
```

- **Sprite degli stadi 1 e 2** (`rana_1`, `rana_2`): lo stadio 2 è uscito dipinto, non in pixel art, e con le ombre rosa su gola e pancia (rosa = Corruzione): ombre portate al grigio-blu e immagine ridotta a quadretti (`pixelate`, 120 celle), come la formica 2. Lo stadio 2 ha ancora la coda lunga da girino: va bene, è la rana appena trasformata.

### Lo stadio 3 rifatto (Davide, 2026-12-26)

La prova coi veli di vento sulle zampe non va: "è uguale ma con le ali sulle braccia". Davide: **la rana deve diventare più grossa, più Buddha, e il vento deve manifestarsi attorno a lei o in lei**. Scelta di Davide fra tre: **anelli di vento che le girano attorno** al corpo, inclinati, con un vortice sotto che la tiene sospesa. Scartati il vento che sale dalle spalle come un'aura e il vento dentro la pancia (vicino al corpo-contenitore già bocciato).

- **L'Aria non prende più una parte del corpo** ma le gira attorno: eccezione voluta da Davide alla regola "una parte sola". La palmatura torna normale.
- **Più grossa e più Buddha:** corpo enorme e pesante, pancia enorme, faccia larga con un sorriso calmo, gozzo grande, mani sulla pancia; il bozzo in testa più grande. Allo stadio 2 è una rana seduta, allo stadio 3 una figura larga e pesante sospesa dentro un'orbita di vento.
- **Sagoma da nera:** una grossa forma tonda e larga dentro due o tre anelli inclinati: diversa dallo stadio 2 anche senza colore.
- **Parole:** solo quelle già passate (niente "meditation", "cross-legged", "puffed-up", "pouch", "levitating"); niente "toad", che era nel primo prompt bloccato. "halo" tolto dai `--no`, perché potrebbe frenare gli anelli.
- **Come si genera:** **senza riferimenti**: col riferimento dello stadio 2 Midjourney rifà la stessa rana.

**Stadio 3, rifatto** (senza riferimenti)

```text
adult water air frog monster, huge heavy round body, enormous round belly, wide fat face with a gentle smile, two tilted rings of pale sky-blue wind circling around its body, a swirl of wind under it, floating in the air, sitting with crossed legs in a calm pose, wide webbed hands resting on its belly, big round throat sac under its chin, a big round bump on top of its head, a small round dot on its forehead, bumpy dark blue body, pale cream belly, calm open eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, white, grey, purple, pink, yellow, green, red, orange, spiral belly, flower, wings, feathers, cloud, ground, veils, slim body, long tail --sref [LINK_STILE]
```

**Cosa guardare:** è molto più grossa e larga dello stadio 2, con la pancia enorme e il sorriso calmo? Gli anelli di vento le girano attorno (non sono ali né veli sulle braccia)? Il bozzo in testa e il puntino sulla fronte ci sono? Gli occhi sono aperti?

**Errore di Claude, corretto (Davide, 2026-12-26):** il prompt qui sopra toglieva i veli invece di tenerli. "Devi aggiungere dettagli, non toglierli": un'evoluzione aggiunge (regola 14). Lo stadio 3 ha **tutto**: i veli di vento che escono dalle dita di mani e piedi, **in più** gli anelli di vento attorno, il corpo più grosso e più Buddha. Anche la coda dello stadio 2 non è più nei `--no`. L'Aria prende quindi la palmatura (i veli) e in più le gira attorno (gli anelli).

**Stadio 3, con tutto** (senza riferimenti; se i veli escono male, si rifà con la prova coi veli come riferimento)

```text
adult water air frog monster, huge heavy round body, enormous round belly, wide fat face with a gentle smile, the webbing between its fingers and toes stretched out into wide flowing veils of pale sky-blue wind with swirling lines, two tilted rings of pale sky-blue wind circling around its body, a swirl of wind under it, floating in the air, sitting with crossed legs in a calm pose, big round throat sac under its chin, a big round bump on top of its head, a small round dot on its forehead, bumpy dark blue body, pale cream belly, calm open eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, white, grey, purple, pink, yellow, green, red, orange, spiral belly, flower, wings, feathers, cloud, ground, slim body --sref [LINK_STILE]
```

**Cosa guardare:** ci sono insieme i veli dalle dita, gli anelli attorno e il vortice sotto? È molto più grossa dello stadio 2, con la pancia enorme e il sorriso calmo? Bozzo, puntino, gozzo e occhi aperti ci sono ancora?

**Posa più buddhista (Davide, 2026-12-26):** "fagli anche un'altra posa buddhista". Scelta di Claude: **una mano alzata all'altezza della spalla col palmo in avanti, l'altra appoggiata in grembo col palmo in su**, la posa più riconoscibile delle statue del Buddha; il braccio alzato cambia anche la sagoma. Tutto il resto resta (regola 14): veli dalle dita, anelli, vortice, corpo grosso, gozzo, bozzo, puntino, occhi aperti. Altre pose possibili, se questa non convince: le due braccia alzate sopra la testa come il Buddha che ride; le mani unite in grembo coi pollici che si toccano. Le parole sono descrizioni del corpo, senza nomi religiosi (per non far bloccare il prompt).

**Stadio 3, con la posa** (senza riferimenti)

```text
adult water air frog monster, huge heavy round body, enormous round belly, wide fat face with a gentle smile, one webbed hand raised at shoulder height with the palm facing forward, the other webbed hand resting palm up in its lap, the webbing between its fingers and toes stretched out into wide flowing veils of pale sky-blue wind with swirling lines, two tilted rings of pale sky-blue wind circling around its body, a swirl of wind under it, floating in the air, sitting with crossed legs in a calm pose, big round throat sac under its chin, a big round bump on top of its head, a small round dot on its forehead, bumpy dark blue body, pale cream belly, calm open eyes, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, half-closed eyes, white, grey, purple, pink, yellow, green, red, orange, spiral belly, flower, wings, feathers, cloud, ground, slim body --sref [LINK_STILE]
```

### Forme scelte (2026-12-26)

Generate da Davide. Concept in `art/concept/rana_1..3.png`, sprite in `art/sprites/rana_1..3.png`.

- **Stadio 1:** il girino blu con la coda alzata e il bozzetto in testa.
- **Stadio 2:** la rana seduta con le mani sulle ginocchia, la versione corta del prompt (l'unica che Midjourney non bloccava); ancora la coda da girino.
- **Stadio 3:** il rospo enorme sospeso con la mano alzata col palmo in avanti, l'altra in grembo, e gli anelli di vento attorno, col prompt "con la posa". Midjourney **non ha fatto i veli** dalle dita e ha fatto gli **occhi socchiusi**: Davide ha guardato e ha scelto di sistemare solo i colori, quindi restano così (gli occhi socchiusi sono un'eccezione alla regola 10, voluta da Davide).
- **Correzioni** (`tools/sprite_retouch.json`): stadio 2, ombre rosa di gola e pancia portate al grigio-blu e immagine ridotta a quadretti (era dipinta); stadio 3, corpo blu notte schiarito al blu dello stadio 2 (le verruche poco, per non farle azzurrine), anelli di vento portati all'azzurrino chiaro, così Acqua e Aria si distinguono. Grandezze: stadio 1 a 0,55, stadio 3 a 1,45.

---

## 35. Corruzione → Terra — Gipeto armato d'ossa (fatta, 2026-12-26)

**Stadio 3 ridisegnato (approvato da Davide il 2026-12-28, vale questo):** avvoltoio massiccio in piedi, piume nere, becco d'osso ricurvo e aperto, cresta di lunghe spine ossee all'indietro, costole chiare sul petto rosa, ala vicina alzata col gomito d'osso, coda di penne lunghe. Originale in `art/concept/bozze/restyling/`. Dove il testo sotto descrive il terzo stadio di prima, vale questa riga.

### L'idea: il mangiatore d'ossa che si arma di ciò che resta

Davide ha scelto il gipeto fra tre proposte (scartate la cicala col fungo e il basilisco), chiedendo un concetto che leghi bene, "altrimenti è solo un uccello". Idea di Davide (2026-12-26): **armato di ossa**, prima con qualche osso come accessorio, poi con l'armatura completa, e **la testa che sembra una spada**.

**Da dove viene la logica.** Due fatti veri del gipeto:

- **Mangia ossa:** fra il 70 e il 90% della sua dieta sono ossa, che i succhi gastrici riescono a sciogliere ([National Wildlife Federation](https://www.nwf.org/Magazines/National-Wildlife/2006/A-Vulture-with-Style)).
- **Si tinge di terra:** è l'unico uccello che si colora apposta le piume, facendo il bagno in fonti e fanghi ricchi di ferro; senza quei fanghi resta bianco ([PeerJ, 2019](https://peerj.com/articles/6783), [National Wildlife Federation](https://www.nwf.org/Magazines/National-Wildlife/2006/A-Vulture-with-Style)).

La **Corruzione** è il mangiatore di morti, l'uccello scuro col petto rosa (ciò che non dovrebbe succedere). La **Terra** è "ciò che resta" (`DESIGN.md`, Cosa sono gli elementi): le ossa. Il gipeto si arma dei resti che mangia, e allo stadio 3, come il gipeto vero, si immerge nei fanghi di ferro: l'armatura d'ossa diventa ocra, di Terra.

Scelte di Davide (2026-12-26): **la Terra arriva allo stadio 3** (prima le ossa sono bianche); **la testa a spada viene dal becco che cresce** (non da un teschio indossato).

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il pulcino coi primi ossi | Il giovane che si arma | L'armatura completa, tinta nella terra |
| **Il corpo** | Pulcino arruffato grigio scuro, petto e faccia rosa, testa grande, occhi grandi cerchiati di rosa | Giovane scuro, più alto, la "barba" nera sotto il becco, ali lunghe semiaperte, petto rosa | Adulto ad ali aperte, grande; petto rosa sotto l'armatura |
| **Le ossa** | Un paio di ossa bianche come accessori (un osso fra le piume della testa, un anello d'osso a una zampa) | Spallacci d'osso e un collare di costole, bianchi | Armatura d'ossa completa (elmo, petto, spalle, zampe), ocra e ruggine |
| **Il becco** | Piccolo, a uncino | Più lungo e più dritto | Lungo, dritto, piatto e appuntito come una lama d'osso; le piume ai lati della testa fanno da elsa |
| **Sagoma da nera** | Una palla arruffata con due spuntoni | Un uccello in piedi con le spalle larghe e il collare | Due grandi ali aperte, un corpo corazzato e una testa lunga e appuntita come una lama |
| **Cosa cambia e perché** | — | Si arma di quello che mangia: le ossa | Si immerge nei fanghi di ferro come il gipeto vero: le ossa diventano terra; il becco cresce fino a sembrare una spada |
| **Terra** | — | — | L'armatura d'ossa (ocra) |

- **Tratto che sporge:** allo stadio 1 le ossa-accessorio e il becco a uncino; poi spallacci e collare; allo stadio 3 la testa a lama e le ali aperte.
- **Il secondo elemento:** una parte sola, l'armatura d'ossa, allo stadio 3.
- **Si aggiunge, non si toglie** (regola 14): ogni stadio tiene le ossa del precedente e ne aggiunge.
- **Postura:** in piedi in tutti e tre; le ali si aprono un po' di più a ogni stadio.
- **Colori:** corpo grigio scuro quasi nero, petto e faccia **rosa** (Corruzione), barba nera, cerchio rosa attorno agli occhi; ossa bianco avorio col contorno scuro agli stadi 1 e 2 (lo sfondo è grigio chiaro); allo stadio 3 ossa ocra e ruggine (Terra). Ocra e marrone nei `--no` fino allo stadio 3; niente viola.
- **Becco, non oggetto:** la "spada" è il becco cresciuto; la parola non va nel prompt (regola 3).
- **Somiglianze:** **Mandibuzz**, l'avvoltoio dei Pokémon che porta ossa addosso ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Mandibuzz_(Pok%C3%A9mon))): le sue ossa sono un pannolino e un ornamento sulla testa; qui è un'armatura vera, ocra, e il becco a lama. **Cubone e Marowak** portano un teschio come elmo: qui niente teschio sulla faccia (nei `--no`). **Skarmory**, l'uccello d'acciaio con le ali a lama: qui niente metallo né grigio acciaio. Fra le nostre linee: il cuculo (29) e il martin pescatore (30) sono uccelli, ma il gipeto è il più grande e l'unico corazzato.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`). Se fra gli stadi cambiano troppo i colori, si rifanno 2 e 3 col precedente come riferimento.

**Stadio 1** (senza riferimenti)

```text
baby corrupted vulture monster, a small hooked beak, two small white bones worn as accessories, one bone tucked in the feathers on its head and a bone ring on one leg, fluffy dark grey down, pink chest and pink face, pink rings around its big round eyes, oversized head, short legs, standing, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, blue, green, yellow, orange, red, brown, ochre, skull, armor --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young corrupted vulture monster, white bone shoulder pads and a collar made of white ribs, a bone tucked in the feathers on its head and a bone ring on one leg, a longer straighter beak, black bristly beard under its beak, dark grey feathers, pink chest and pink face, pink rings around its eyes, long wings half open, standing tall, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, blue, green, yellow, orange, red, brown, ochre, skull, skull mask, metal --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult corrupted earth vulture monster, a very long straight flat pointed beak of bone, feathers flaring at the sides of its head, full armor made of ochre and rust-brown bones covering its head, chest, shoulders and legs, a collar of ochre ribs, huge dark grey wings spread wide, black bristly beard, pink face and pink chest under the armor, pink rings around its fierce eyes, standing tall, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, blue, green, yellow, white bones, skull mask, metal, steel, sword, weapon --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** a ogni stadio le ossa aumentano (accessori, poi spallacci e collare, poi armatura completa)? Le ossa sono bianche agli stadi 1 e 2 e ocra allo stadio 3? Il becco cresce fino a diventare lungo, dritto e appuntito? Il rosa (petto, faccia, occhi) resta in tutti e tre? Niente teschio sulla faccia, niente metallo, niente viola?

### Forme scelte (2026-12-26)

Generate da Davide coi prompt qui sopra. Concept in `art/concept/gipeto_1..3.png`, sprite in `art/sprites/gipeto_1..3.png`.

- **Stadio 1:** pulcino grigio scuro col petto e la faccia rosa, un osso fra le piume della testa e uno alla zampa.
- **Stadio 2:** giovane in piedi con spallacci e collare di costole bianchi, petto rosa, un osso in testa, l'anello d'osso alla zampa, ali semiaperte.
- **Stadio 3:** armatura d'ossa ocra su petto, spalle e zampe, una cresta di ossa appuntite sulla testa, il becco lunghissimo d'osso ocra (curvo come una sciabola più che dritto), ali aperte grigio-brune.
- **Correzioni** (`tools/sprite_retouch.json`): stadio 1, il rosa lilla (vicino al viola dell'orda) portato al rosa dello stadio 2; stadi 2 e 3, tolti i puntini chiari di sfondo rimasti chiusi fra le penne. Grandezze: stadio 1 a 0,55, stadio 3 a 1,45.

---

## 36. Natura → Metallo — Bruco di ferro (fatta, 2026-12-26)

### L'idea: il bruco che si chiude nel metallo ed esce guerriero

Davide ha scelto il bruco fra tre proposte (scartati il castoro dai denti di ferro e il panda mangiaferro): "un bruco che diventa una crisalide corazzata e che poi si trasforma in un insettazzo di ferro incredibile".

**Da dove viene la logica.** Un fatto vero: la crisalide di alcune farfalle, come *Mechanitis polymnia*, sembra cromata, lucida come uno specchio; la lucentezza viene da strati sottilissimi del guscio, non da un colore. Perché lo sia non si sa con certezza (forse si mimetizza riflettendo quello che ha attorno) ([Chicago Botanic Garden](https://www.chicagobotanic.org/blog/wildlife/why-do-butterflies-have-metallic-markings), [Ask an Entomologist](https://askentomologists.com/2016/12/08/striking-gold/)).

La **Natura** è il bruco verde che mangia foglie e cresce (Natura, la crescita). Il **Metallo** arriva con la crisalide: il bruco si ferma e si chiude in un guscio di metallo a specchio (Metallo, ciò che è fissato). Da lì esce un insetto guerriero di ferro (Metallo, l'arma).

Scelte di Davide (2026-12-26): allo stadio 3 un **insetto guerriero di ferro** (in piedi, zampe davanti a lama, mandibole, corazza, ali di metallo chiuse), non una falena; allo stadio 2 una **crisalide immobile**, come quella vera.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il bruco che mangia e cresce | La crisalide chiusa nel metallo | Il guerriero di ferro che ne esce |
| **Il corpo** | Bruco verde tondo a segmenti, testa grande, occhi grandi, zampette, un corno ricurvo in fondo alla schiena | Crisalide ritta di metallo a specchio, immobile; in rilievo si vedono le ali ripiegate e la testa dell'insetto; due grandi occhi; il corno in fondo; qualche venatura verde | In piedi sulle quattro zampe dietro; zampe davanti a lama di ferro; mandibole di ferro; corazza di ferro su testa, petto e schiena; due paia di ali di metallo chiuse sulla schiena; un corno sulla testa; sotto la corazza corpo e zampe verdi; occhi grandi |
| **Sagoma da nera** | Un salsicciotto a segmenti col corno | Una goccia ritta e liscia col corno in basso | Una figura alta in piedi, con le lame davanti, le ali chiuse e il corno |
| **Cosa cambia e perché** | — | Il bruco smette di mangiare e si chiude: la crisalide vera a specchio, qui di metallo vero | Dentro la crisalide il bruco è diventato un'arma: tutto quello che era morbido ora è ferro |
| **Metallo** | — | Il guscio della crisalide | La corazza, le lame, le mandibole e le ali |

- **Tratto che sporge:** il corno, in tutti e tre gli stadi (in fondo alla schiena, poi in fondo alla crisalide, poi sulla testa); allo stadio 3 anche le lame.
- **Si aggiunge, non si toglie** (regola 14): occhi grandi, corno e verde restano in tutti e tre.
- **Il secondo elemento:** allo stadio 2 il guscio intero (eccezione: la crisalide è tutta guscio), allo stadio 3 la corazza e le armi; corpo e zampe sotto restano verdi, la Natura non sparisce.
- **Postura:** dal bruco a terra alla crisalide ritta, poi l'insetto in piedi: sempre più in alto.
- **Lo stadio 2 è immobile** (scelta di Davide): nel gioco si anima solo con piccoli movimenti (dondolio, riflessi sul guscio).
- **Colori:** verde (Natura) e grigio acciaio lucido (Metallo). Niente rosso (Scizor), viola, rosa, blu.
- **Somiglianze:** **Caterpie e Weedle**, bruchi dei Pokémon (Weedle ha un corno): il nostro è tondo e tozzo, col corno ricurvo solo in fondo. **Metapod e Kakuna**, i bozzoli duri e immobili: qui guscio a specchio, ritto, con le ali in rilievo e gli occhi grandi. **Scyther** (mantide verde con le falci) e **Scizor** (insetto d'acciaio rosso con le pinze): qui un guerriero tozzo e corazzato, con mandibole, corno e ali chiuse, niente pinze e niente rosso. Fra le nostre linee: lo scarabeo (10) e la formica (28) sono insetti corazzati; il bruco di ferro si distingue per le lame, il corno e il grigio.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`).

**Stadio 1** (senza riferimenti)

```text
baby nature caterpillar monster, a curved horn on the end of its back, round plump green body with soft segments, oversized round head, big round eyes, many tiny stubby legs, pale green belly, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, grey, metal, purple, pink, red, blue, yellow, orange, wings --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young nature metal chrysalis monster, an upright chrysalis with a shiny mirror-polished steel shell, the shape of folded wings and an insect head raised on the shell, two big round eyes on the front, a curved horn at the bottom tip, a few thin green veins on the shell, standing still, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, pink, red, blue, yellow, orange, open wings, legs, arms --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult nature metal warrior insect monster, standing upright on four back legs, two front legs ending in long curved iron blades, big iron mandibles, thick iron armor plates on its head, chest and back, two pairs of metal wings folded on its back, a curved horn on its head, green body and green legs under the armor, big fierce eyes, bulky armored body, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, purple, pink, red, blue, yellow, orange, pincers, claws, mantis, slim body --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** il corno c'è in tutti e tre? Lo stadio 1 è un bruco tondo e verde (non lungo e sottile)? Lo stadio 2 è una crisalide ritta di metallo a specchio, con gli occhi, le ali in rilievo e un po' di verde? Lo stadio 3 è in piedi, tozzo e corazzato, con lame, mandibole, ali chiuse e il verde sotto la corazza? Niente rosso, niente pinze?

### Forme scelte (2026-12-26)

Generate da Davide coi prompt qui sopra. Concept in `art/concept/bruco_1..3.png`, sprite in `art/sprites/bruco_1..3.png`.

- **Stadio 1:** bruco verde tondo a segmenti, occhi grandi, il corno ricurvo in fondo alla schiena.
- **Stadio 2:** crisalide di metallo a specchio, col corno (in cima), un occhio, le placche in rilievo e due venature verdi.
- **Stadio 3:** guerriero in piedi con le lame ricurve, le mandibole, il corno in testa, la corazza grigia, le elitre di metallo e un'ala verde, zampe e corpo verdi.
- **Correzioni** (`tools/sprite_retouch.json`): stadio 2, il guscio color kaki portato al grigio acciaio; stadio 3, gli occhi rosati (rosa = Corruzione) resi verdi. Grandezze: stadio 1 a 0,55, stadio 3 a 1,45.

---

## Il sesto giro: una seconda linea per ogni elemento (2026-12-27)

Chiesto da Davide ("vorrei creare nuovi mostri"). Con le 36 linee ogni combinazione di elementi ha già il suo mostro (8 a un elemento e 28 coppie, ogni elemento 8 volte), quindi un mostro nuovo non porta una combinazione nuova. Deciso da Davide il 2026-12-27, fra quattro strade proposte da Claude: **una seconda linea a un elemento per ogni elemento** (8 linee, 37-44). Oggi le 8 linee a un elemento sono il roster della scelta della squadra, una per elemento: una seconda darebbe una scelta vera già alla partenza e più varietà all'orda. Se entrano nel roster della scelta lo decide Davide più avanti.

**Il criterio** (proposta di Claude, tenuta da Davide): ogni linea nuova è diversa dalla prima del suo elemento per **corpo, zona e modo di combattere**, e preferisce i corpi poco usati nel roster (ci sono già circa 13 quadrupedi a pelo; pochi senza zampe, piantati, uccelli, nuotatori). Le zone si decidono con la scheda in `MOSTRI.md`; qui c'è solo la direzione, per bilanciare (oggi fra le 8 a un elemento 4 sono nel Campo, 2 Attorno e 2 sul Perimetro).

| Elemento | La prima linea | Direzione per la seconda |
| --- | --- | --- |
| Fuoco | Furetto, Campo, duellista corpo a corpo | Attorno o Perimetro, corpo non a quattro zampe |
| Acqua | Medusa, Attorno, paralizza | Campo o Perimetro |
| Terra | Talpa, Perimetro, imboscata | Campo o Attorno |
| Natura | Lumaca, Campo, rovi | Attorno o Perimetro |
| Aria | Colibrì, Perimetro, cecchino | Campo o Attorno |
| Fulmine | Lemure, Attorno, batteria | Campo o Perimetro |
| Metallo | Tartaruga, Campo, esca e morso | Attorno o Perimetro |
| Corruzione | Tasso, Campo, sbrana | Attorno o Perimetro |

**Regola nata dalla canocchia (2026-12-27):** per gli stadi 2 e 3 lo stadio 1 si dà **solo come `--sref`** (lo stile), mai come immagine di riferimento, che fa copiare corpo e posa; **la posa e la sagoma nuove vanno all'inizio del prompt**; e nei `--no` non si vieta mai la posa che si chiede (si vieta quella vecchia). **Metodo:** come il quinto giro, una linea alla volta; per ognuna Claude propone 3 idee (concetto, perché cambia, le tre sagome), Davide sceglie, poi scheda e prompt. Valgono tutte le regole qui sopra e le lezioni di `STUDIO_MONSTER_DESIGN.md`. Animali da non riproporre: quelli delle 36 linee e la lista del quinto giro.

---

## 37. Fuoco — Grillo lottatore (tre stadi scelti, 2026-12-27)

### L'idea: il lottatore che canta le scintille

Idea di Claude, scelta da Davide il 2026-12-27 fra tre (scartati il fenicottero della palude caustica, troppo vicino a Flamigo, e la ballerina di mare, la lumaca di mare rossa che balla). Un elemento solo, il Fuoco.

**Da dove viene la logica.** Due fatti veri del grillo:

- **Il canto è uno sfregamento.** Il maschio alza le ali davanti e le sfrega: il raschietto di un'ala passa sul pettine di denti dell'altra, e il suono nasce a ogni chiusura ([Wikipedia](https://www.wikipedia.com/wiki/Crickets), [KQED](https://www.kqed.org/science/1952589/crickets-chirp-to-flirt)).
- **Il cucciolo non ha ali.** Le ninfe hanno solo gli abbozzi delle ali, che crescono muta dopo muta e diventano ali vere all'ultima, quando il grillo è adulto; gli studiosi distinguono le età proprio dagli abbozzi ([preprint sullo sviluppo di *Gryllus bimaculatus*](https://www.biorxiv.org/content/10.1101/2021.02.24.432775.full.pdf); per le grillotalpe lo dice [l'Università della Florida](https://entnemdept.ufl.edu/molecrickets/mcri000a.htm)).

Da noi lo sfregamento scalda come due legnetti: il fuoco nasce dal corpo stesso del grillo. Il cucciolo non può ancora cantare, e il fuoco lo fanno i salti: le **ginocchia** delle grosse zampe da salto sono roventi (scelta di Davide). Crescendo spuntano gli abbozzi delle ali, già caldi; da adulto alza le ali per cantare, e il canto fa le scintille.

### Prima prova: cresceva solo di grandezza (Davide, 2026-12-27)

La prima stesura (sotto, superata) dava al grillo **la stessa sagoma ingrandita**: ginocchia in fiamme dallo stadio 1, poi abbozzi d'ala minuscoli, poi ali sottili alzate. Davide, guardando le prove: "non c'è una vera particolarità, qualcosa che si evolve, semplicemente la creatura diventa più grossa"; le linee riuscite **aggiungono una cosa nuova a ogni stadio, aggiornano le vecchie, e a volte cambiano posa e forma**. Di quelle prove tiene **lo stadio 1** (il cucciolo tondo con l'occhio grande, le zampe scure e le fiammelle sulle ginocchia). Indicazione di Davide per tutte le linee: **design semplici ma intelligenti**; Claude può chiedergli di fondere concetti e idee insieme.

**La storia rifatta: il lottatore** (proposta di Claude, scelta da Davide fra il lottatore e la corona di spine dei weta). Un fatto vero in più: in Cina da più di mille anni si fanno combattere i grilli maschi; i migliori hanno **mandibole forti e collo grosso**, e chi perde scappa e **smette di cantare** ([Wikipedia](https://en.wikipedia.com/wiki/Cricket_fighting), [NPR](https://www.npr.org/2021/10/23/1045988512/china-cricket-fighting)). Da noi il fuoco dello sfregamento diventa la grinta del lottatore: il cucciolo salta, il giovane combatte, il campione canta, e il suo canto incendia le ali.

| | Stadio 1 (piccolo, scelto) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il saltatore: il fuoco è nei salti | Il giovane lottatore in guardia | Il campione che canta |
| **Cosa c'è di nuovo** | — | Testa grande con **due mandibole ricurve roventi** e un **collare grosso** dietro la testa | Le **ali cresciute, aperte dietro come un ventaglio di fiamme** |
| **Cosa si aggiorna** | — | Corpo più lungo; abbozzi d'ala sul dorso; ginocchia in fiamme più alte | Mandibole più grosse; il collare prende una cresta di brace; ginocchia e antenne restano |
| **Posa** | Basso, accucciato | Davanti alzato, testa in avanti: in guardia | Davanti alzato e petto in fuori: fiero, mentre canta |
| **Sagoma da nera** | Una pallina con due ginocchia a punta e le antenne | Una testa grossa con le tenaglie, il davanti alzato | Un ventaglio alto dietro un lottatore a testa alta |
| **Cosa cambia e perché** | — | Il grillo che combatte ha mandibole forti e collo grosso, come quelli veri; la grinta scalda le mandibole | Il campione canta: le ali, finalmente intere, sfregate si incendiano |

- **Una cosa nuova per stadio** (indicazione di Davide): allo stadio 2 mandibole e collare, allo stadio 3 il ventaglio di fiamme. Niente altro, perché la sagoma resti pulita (regola 11 di `STUDIO_MONSTER_DESIGN.md`).
- **Si aggiunge, non si toglie** (regola 14): ginocchia in fiamme, antenne lunghissime, occhio grande, zampe scure, corpo rosso-arancio e pancia crema restano in tutti e tre.
- **Postura:** sei zampe a terra in tutti e tre; si alza solo il davanti, sempre di più (accucciato, in guardia, fiero). Mai in piedi su due zampe.
- **Somiglianze da guardare:** **Kricketune** (in piedi, baffi, braccia a lama): qui sei zampe a terra e niente baffi. Lo **scarabeo** (linea 10) apre le ali di lato col giglio di fuoco in mezzo: il grillo le apre **dietro**, come un ventaglio alto. Mandibole a tenaglia: anche lo scarabeo cervo, che non abbiamo.
- **Come si generano:** lo stadio 1 scelto è in pixel grossi, come furetto e barracuda: stadi 2 e 3 hanno la stessa coda di stile "chunky" e **lo stadio 1 come `--sref`** (`[LINK_GRILLO_1]`, il suo link Midjourney) e come immagine di riferimento, per tenere colori, occhio e zampe scure. Se la sagoma resta troppo simile allo stadio 1, si toglie l'immagine di riferimento e si tiene solo `--sref`.
- **Lo stadio 1** (`art/concept/grillo_1.png`, sprite `art/sprites/grillo_1.png`): le fiamme delle ginocchia hanno il cuore giallo nonostante il `--no yellow`; per ora restano, come le fiamme delle altre linee di Fuoco.

**Stadio 2** (riferimento: lo stadio 1 scelto)

```text
young fire cricket monster in a fighting stance, big head with two large curved mandibles glowing red-hot at the tips, thick armored collar behind its head, front of its body raised and head pushed forward, two short wing buds on its back, huge jumping hind legs with the knees sticking up high above its back, flames rising from its knees, very long thin dark antennae curving backward, big round eyes, red-orange body, dark brown legs and antennae, cream belly, six legs on the ground, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, full wings, open wings, yellow, green, blue, purple, pink, grey, standing upright on two legs, arms, mustache, fine details, soft shading, painterly, thin outline --sref [LINK_GRILLO_1]
```

**Stadio 3** (riferimento: lo stadio 1 scelto)

```text
adult fire cricket champion monster singing, its grown front wings spread wide behind it like a big fan of flames, the wing veins burning orange, sparks flying where the wings rub together, big head with two huge curved red-hot mandibles, thick armored collar with a glowing ember crest, front of its body raised proudly with its chest out, huge jumping hind legs with the knees sticking up high, flames rising from its knees, very long thin dark antennae swept backward, big round eyes, red-orange body, dark brown legs, cream belly, six legs on the ground, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, yellow sparks, lightning, green, blue, purple, pink, grey, beetle shell, wings spread to the sides, standing upright on two legs, arms, mustache, blade arms, fine details, soft shading, painterly, thin outline --sref [LINK_GRILLO_1]
```

**Cosa guardare nei risultati:** lo stadio 2 ha la testa grossa con due mandibole roventi e il davanti alzato in guardia, non è lo stadio 1 ingrandito? Allo stadio 3 le ali sono un ventaglio di fiamme **dietro**, alto, non aperte di lato come lo scarabeo? Le ginocchia in fiamme, le antenne lunghe e l'occhio grande ci sono in tutti e tre? Sei zampe a terra, niente baffi né braccia?

### Stadio 2 scelto, stadio 3 da rifare (Davide, 2026-12-27)

**Stadio 2:** tenuto (`art/concept/grillo_2.png`, sprite `art/sprites/grillo_2.png`): testa con le mandibole a tenaglia roventi, davanti alzato, ginocchia in fiamme, zampe con le punte arancio. Accanto allo stadio 1 si legge come la stessa creatura cresciuta.

**Stadio 3, prima prova:** "non mi convince troppo, devi cambiare prompt e dobbiamo enfatizzare di più anche le gambe". Analisi di Claude: il "ventaglio di fiamme" è diventato fuoco su tutto il dorso, e da nero la sagoma è una macchia (regola 11 di `STUDIO_MONSTER_DESIGN.md`); "singing" ha dato una bocca spalancata che urla; le zampe da salto, il tratto più forte delle prime due, sono sparite sotto il fuoco.

**Cosa cambia nel prompt:**

- **Le zampe da salto sono le protagoniste:** enormi, muscolose, ripiegate alte; lungo gli stinchi le **file di spine** che i grilli veri hanno sulle zampe di dietro; le ginocchia accese come torce, con fiamme più alte.
- **Le ali sono ali, non fuoco:** un ventaglio di piastre solide rosso-arancio con le venature scure, alzato dietro; brucia **solo il bordo**. Nei `--no` "wings made of fire" e "fire covering the body".
- **Bocca chiusa**; nei `--no` "open mouth" e "screaming".
- Riferimento: **lo stadio 2** come immagine (per faccia, mandibole e colori), lo stadio 1 come `--sref` (per lo stile a pixel grossi).

**Stadio 3, seconda prova** (riferimento: lo stadio 2; `--sref` lo stadio 1)

```text
adult fire cricket champion monster, two enormous thick muscular jumping hind legs folded high above its back, rows of sharp spines along its hind shins, its big knees burning like torches with tall flames, front of its body raised proudly with its chest out, big head with two huge curved red-hot mandibles, mouth closed, thick armored collar with a glowing ember crest, its front wings raised behind it as a big solid fan of red-orange wing plates with dark brown veins, only the edges of the wings burning, very long thin dark antennae swept backward, big round eyes, red-orange body, dark brown legs, cream belly, six legs on the ground, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, open mouth, screaming, wings made of fire, fire covering the body, smoke, yellow, lightning, green, blue, purple, pink, grey, beetle shell, wings spread to the sides, standing upright on two legs, arms, mustache, blade arms, fine details, soft shading, painterly, thin outline --sref [LINK_GRILLO_1]
```

**Cosa guardare:** le zampe da salto sono la cosa più grossa della sagoma, con le spine sugli stinchi e le ginocchia come torce? Le ali sono piastre solide col bordo in fiamme, non fuoco? Bocca chiusa? Da nero si legge un lottatore col ventaglio dietro, non una macchia?

**Seconda prova dello stadio 3 (Davide, 2026-12-27):** le zampe da salto sono protagoniste (lunghe, spinose, ginocchia come torce), sul collare è nata una **cresta di fiamme**, bocca chiusa; da nero è la sagoma più forte delle tre. Mancano però **le ali**, e le punte roventi delle mandibole dello stadio 2 sono diventate rosse e basta (regola 14). Scelta di Davide: si tiene questa prova, **si aggiungono le ali nell'editor di Midjourney**, poi Claude riaccende le punte delle mandibole sullo sprite (ritocco di colore, `tools/sprite_retouch.json`).

**Come si aggiungono le ali:** nell'editor, col pennello Erase piccolo si cancella il dorso fra la cresta del collare e l'attacco delle zampe di dietro, più l'aria sopra il dorso fino all'altezza delle fiamme delle ginocchia (dove andrà il ventaglio). Zampe, cresta, testa e antenne non si toccano. Poi si rigenera la zona col prompt qui sotto, che descrive solo le ali ([documentazione di Midjourney](https://docs.midjourney.com/docs/the-web-editor)).

**Prompt per la zona cancellata (solo le ali)**

```text
two front wings raised high behind its back like a solid fan, red-orange wing plates with dark brown veins, only the edges of the wings burning with small flames, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, plain light grey background --no text, shadow, yellow, purple, wings made of fire, fire covering the body, smoke, transparent wings --sref [LINK_GRILLO_1]
```

**Cosa guardare:** le ali sono piastre solide che salgono dietro il dorso a ventaglio, col bordo in fiamme e le venature scure? Non coprono le zampe spinose e la cresta? Il contorno resta grosso come nel resto del grillo?

**Stadio 3 scelto (2026-12-27):** la seconda prova con le ali aggiunte nell'editor (`art/concept/grillo_3.png`, sprite `art/sprites/grillo_3.png`). Due correzioni di Claude:

- **i colori:** passando dall'editor tutto il grillo era cambiato di tinta (zampe quasi nere, pancia grigia, testa più spenta). Il `concept` è già corretto: i colori sono riportati a quelli della seconda prova, contati sulle parti che l'editor non doveva toccare (scarto medio da 18 a 5 su 255). Le ali restano come le ha fatte l'editor;
- **i ritocchi dello sprite** (`grillo_3` in `tools/sprite_retouch.json`): le punte delle mandibole tornano arancio acceso come allo stadio 2 (regola 14), e il riflesso dell'occhio, venuto verde acqua, diventa bianco caldo.

Da nero: stadio 1 pallina con le ginocchia a punta, stadio 2 testa con le tenaglie, stadio 3 ventaglio alto dietro un lottatore con le zampe spinose.

### La prima stesura (superata il 2026-12-27)

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il saltatore muto: il fuoco è nei salti | Spuntano le ali, già calde | Il canto: le ali si sfregano e fanno le scintille |
| **Il corpo** | Testa grande e tonda, occhi grandi, corpo corto e tondo senza ali, due grosse zampe da salto con le ginocchia alte sopra la schiena, antenne lunghissime | Corpo più lungo, testa più piccola, zampe più lunghe; sul dorso due abbozzi d'ala corti | Corpo lungo, testa piccola, ali davanti alzate sopra il dorso come una tenda, zampe da salto grandi |
| **Il fuoco** | Fiammelle sulle ginocchia | Ginocchia in fiamme; gli abbozzi d'ala roventi | Ginocchia in fiamme; i bordi delle ali incandescenti, scintille e fiammelle dove si sfregano |
| **Sagoma da nera** | Una pallina con due ginocchia a punta sopra la schiena e due antenne lunghe | Un corpo allungato con due pennette sul dorso e le ginocchia alte | Una tenda alta sopra il dorso (le ali), le ginocchia ai lati, le antenne lunghe all'indietro |
| **Cosa cambia e perché** | — | Il grillo cresce come quello vero: muta dopo muta spuntano le ali, e il calore dei salti sale sul dorso | All'ultima muta le ali sono vere: le alza per cantare, e lo sfregamento le fa ardere |

- **Tratto che sporge:** le ginocchia delle zampe da salto, alte sopra la schiena, con le fiammelle, in tutti e tre gli stadi; e le antenne lunghissime.
- **Si aggiunge, non si toglie** (regola 14): ginocchia in fiamme, antenne lunghe e occhi grandi restano in tutti e tre.
- **Postura:** sempre basso, su sei zampe; da uno stadio all'altro si allunga, e allo stadio 3 alza solo le ali. Mai in piedi su due zampe.
- **Colori (scelta di Davide):** corpo **rosso-arancio**, zampe e antenne marrone scuro, pancia crema (col contorno scuro). Niente giallo (Fulmine: le scintille sono arancio e rosse, non gialle), niente verde (Natura: i grilli veri spesso lo sono). Da guardare nelle prove: con lo stesso colore del furetto (linea 1) e dello scarabeo (linea 10) il grillo si deve riconoscere dalla sagoma.
- **Equilibrio (Sugimori):** allo stadio 3 restano occhi grandi e antenne lunghissime, ciò che lo stadio 1 ha di tenero.
- **Somiglianze:** **Kricketot e Kricketune**, i grilli dei Pokémon, stanno in piedi su due zampe, rossi, coi baffi e le braccia a lama ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Kricketune_(Pok%C3%A9mon))): il nostro resta basso a sei zampe, senza baffi né braccia. **Nymble e Lokix**, le cavallette ([Bulbapedia](https://m.bulbapedia.bulbagarden.net/wiki/Nymble), [Bogleech](https://bogleech.com/pokemon/p919nymble)): grigie, e Lokix in piedi con l'armatura; qui nessuna delle due cose. Nel nostro roster: lo **scarabeo** (linea 10) apre le ali di lato allo stadio 3; il grillo le alza insieme sopra il dorso, a tenda. Da controllare nelle prove che le due sagome non si confondano, come già falena e scarabeo.
- **Come si generano:** tutti e tre **senza riferimenti** (solo `--sref`): la sagoma cambia molto e i riferimenti la terrebbero ferma. Se fra gli stadi cambiano troppo i colori, si rifanno lo stadio 2 e il 3 con lo stadio 1 come riferimento.

**Stadio 1** (senza riferimenti)

```text
baby fire cricket monster, two huge thick jumping hind legs folded with the knees sticking up high above its back, small flames rising from its knees, very long thin dark antennae curving backward, oversized round head, big round eyes, short round wingless body, red-orange body, dark brown legs and antennae, cream belly, standing low on six legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, wings, wing buds, yellow, green, blue, purple, pink, grey, flames on its back, standing upright, arms, mustache --sref [LINK_STILE]
```

**Stadio 2** (senza riferimenti)

```text
young fire cricket monster, two short wing buds on its back glowing red-hot, huge jumping hind legs with the knees sticking up high above its back, flames rising from its knees, longer body, longer legs, smaller head, very long thin dark antennae curving backward, big eyes, red-orange body, dark brown legs and antennae, cream belly, standing low on six legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, full wings, open wings, yellow, green, blue, purple, pink, grey, standing upright, arms, mustache --sref [LINK_STILE]
```

**Stadio 3** (senza riferimenti)

```text
adult fire cricket monster singing, both front wings raised high above its back like a tall tent, the edges of its wings glowing red-hot, orange sparks and small flames flying where the wings rub together, huge jumping hind legs with the knees sticking up high, flames rising from its knees, very long thin dark antennae swept backward, long body, small head, big eyes, red-orange body, dark brown veins on the wings, dark brown legs, cream belly, standing low on six legs, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, yellow, yellow sparks, lightning, green, blue, purple, pink, grey, wings spread to the sides, beetle shell, standing upright, arms, mustache --sref [LINK_STILE]
```

**Cosa guardare nei risultati:** lo stadio 1 è una pallina tonda senza ali, con le ginocchia delle zampe da salto alte sopra la schiena e le fiammelle sopra? Le antenne sono lunghissime in tutti e tre? Allo stadio 2 gli abbozzi d'ala sono corti e roventi, non ali intere? Allo stadio 3 le ali sono alzate insieme sopra il dorso a tenda, non aperte di lato come lo scarabeo, con le scintille arancio dove si sfregano? Il corpo resta rosso-arancio in tutti e tre, senza giallo e senza verde? È sempre basso a sei zampe, mai in piedi come Kricketune?

---

## 38. Acqua — Canocchia dal pugno che fa bollire l'acqua (tre stadi scelti, 2026-12-27)

### L'idea: il pugno che fa scoppiare l'acqua

Idea di Claude, scelta da Davide il 2026-12-27 fra tre: l'anguilla che torna a casa (Perimetro) e il tardigrado che si chiude a barilotto (Campo, protettore), consigliato da Claude, sono rimasti fuori. Un elemento solo, l'Acqua. Zona proposta: **Campo**, picchiatore (la medusa sta Attorno e paralizza).

**Da dove viene la logica.** Un fatto vero della canocchia (stomatopode):

- **Il pugno più veloce del mondo animale.** Colpisce con due clave a circa 23 metri al secondo (circa 80 km/h). Il colpo abbassa così tanto la pressione dell'acqua davanti alla clava che l'acqua si apre in bolle di vapore; le bolle scoppiano con calore, suono e **un lampo di luce**. Ogni pugno colpisce quindi **due volte**: la clava, poi la bolla ([National Geographic](https://www.nationalgeographic.com/science/article/the-mantis-shrimp-has-the-worlds-fastest-punch), [laboratorio di Sheila Patek, Duke](https://pateklab.biology.duke.edu/research/mechanics-of-ultrafast-movement/mechanics-of-movement-mantis-shrimp/), [Patek e altri, Nature 2004](https://doi.org/10.1038%2F428819a)).

Da noi è **l'Acqua come forza pura**: ogni colpo arriva due volte, e il secondo è una bolla che scoppia. Gli occhi sugli steli con la fascia chiara in mezzo e la coda a ventaglio sono dell'animale vero.

**Le scelte di Davide (2026-12-27):** corpo **blu e turchese con le clave rosso corallo**, come guantoni da pugile; allo stadio 3 arrivano **tutte e due** le cose nuove proposte, le bolle luminose attorno alle clave e il ventaglio della coda con le macchie a occhio.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il piccolo: le claviette ripiegate | Il pugile in guardia | Il campione: il pugno fa scoppiare l'acqua |
| **Cosa c'è di nuovo** | — | **Clave grosse alzate davanti al muso** come guantoni | **Bolle luminose che girano attorno alle clave** e la **coda aperta a ventaglio** con due macchie a occhio |
| **Cosa si aggiorna** | — | Davanti alzato; piastre del dorso più spesse; steli degli occhi più alti | Clave enormi e corazzate; piastre pesanti; occhi e zampine restano |
| **Posa** | Basso e lungo, claviette ripiegate sotto il petto come una mantide | Davanti alzato, clave in guardia | In guardia, ventaglio aperto dietro: minaccia |
| **Da nero** | Bastoncino basso con due palline sopra (gli occhi) | Una L: corpo basso, davanti ritto con due pugni | La L col ventaglio largo dietro e le bolle attorno ai pugni |

- **Somiglianze da evitare:** **Clauncher e Clawitzer** dei Pokémon, i gamberi pistola che sparano bolle con **una chela gigante** (il gamberetto pistola l'avevamo scartato per questo). Qui: **niente chele**, due clave ripiegate come una mantide; colpo a pugni, non a cannone; occhi sugli steli con la fascia; ventaglio della coda. Nei `--no`: claws, pincers, one big claw, cannon. Anche il grillo (linea 37) è un lottatore: lui morde ed è di Fuoco, la canocchia picchia a pugni.
- **Regola 14:** le clave corallo e gli occhi a fascia ci sono in tutti e tre gli stadi; lo stadio 3 aggiunge, non toglie.
- **Come si generano:** prima lo stadio 1 (`[LINK_STILE]` come `--sref`); scelto quello, stadi 2 e 3 con lo stadio 1 come immagine di riferimento e, se è a pixel grossi come il grillo, la coda di stile "chunky" e lo stadio 1 come `--sref`.

**Stadio 1 scelto (2026-12-27):** `art/concept/canocchia_1.png`, sprite `art/sprites/canocchia_1.png`, a pixel grossi come il grillo. Corpo lungo e basso a segmenti, clave corallo piegate in giù, coda a ventaglio chiusa, pancia crema. Midjourney ha fatto gli occhi come quelli della canocchia vera (due mezze palle con la fascia in mezzo), ma **rossi**, il segno dei nemici corrotti: scelta di Davide, **occhi ambra**, ricolorati con un ritocco (`canocchia_1` in `tools/sprite_retouch.json`); la fascia resta. Stadi 2 e 3: coda di stile "chunky", occhi ambra, `red eyes` nei `--no`, e lo stadio 1 come `--sref` (`[LINK_CANOCCHIA_1]`) e come immagine di riferimento.

### Prompt

**Stadio 1**

```text
small water mantis shrimp monster, long low segmented body close to the ground, two little club arms folded under its chest like a praying mantis, big round eyes on short stalks each crossed by a thin bright band, small closed tail fan, short walking legs, blue and turquoise body, coral red clubs, cream belly, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, claws, pincers, crab, lobster, crayfish, one big claw, cannon, green, purple, pink, yellow, standing upright on two legs, human arms, raised arms, bubbles --sref [LINK_STILE]
```

**Stadio 2**

```text
young water mantis shrimp monster in a boxing stance, front of its body raised high, two big rounded club arms raised in front of its face like boxing gloves, thicker segmented armor plates on its back, big round amber eyes on tall stalks each crossed by a bright band, small closed tail fan, short walking legs on the ground, blue and turquoise body, coral red clubs, cream belly, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, claws, pincers, crab, lobster, crayfish, one big claw, cannon, green, purple, pink, standing upright on two legs, human arms, bubbles, open tail fan, red eyes, fine details, soft shading, painterly, thin outline --sref [LINK_CANOCCHIA_1]
```

**Stadio 3**

```text
adult water mantis shrimp champion monster in a boxing stance, front of its body raised high, two huge armored club arms raised like boxing gloves, glowing water bubbles circling around the clubs, its tail fan spread wide open behind it like a fan with two big eye spots, heavy segmented armor plates, big round amber eyes on tall stalks each crossed by a bright band, short walking legs on the ground, blue and turquoise body, coral red clubs, cream belly, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, claws, pincers, crab, lobster, crayfish, one big claw, cannon, green, purple, pink, standing upright on two legs, human arms, lightning, fire, smoke, red eyes, fine details, soft shading, painterly, thin outline --sref [LINK_CANOCCHIA_1]
```

**Cosa guardare:** niente chele; le clave sono due pugni ripiegati (stadio 1) o alzati (2 e 3), di colore corallo; gli occhi sono sugli steli con la fascia chiara; allo stadio 3 il ventaglio della coda è aperto e si vede da nero, e le bolle stanno attorno alle clave, non sparse dappertutto.

---

### Prima prova degli stadi 2 e 3: "non cambia mai" (Davide, 2026-12-27)

Trentadue prove, tutte lo stadio 1 (il bruco lungo e basso) con guantoni, ventaglio e bolle appoggiati sopra: cambiano gli oggetti, non la sagoma. Davide: "c'è sempre il solito problema, non cambia mai". Le cause, nei prompt di Claude:

1. **lo stadio 1 come immagine di riferimento** fa copiare il corpo e la posa;
2. **contraddizione:** si chiedeva il davanti alzato e nei `--no` c'era `standing upright on two legs`;
3. **la posa stava in mezzo al prompt**, dopo il corpo che Midjourney conosceva già.

**Cosa cambia:** ogni stadio cambia forma. Stadio 1 orizzontale (un bastoncino basso); **stadio 2 verticale**, ritto sulla coda arricciata come un pugile (da nero una I con due pugni in alto); **stadio 3 verticale e massiccio con un disco grande dietro** (il ventaglio aperto a ruota). La posa sta all'inizio del prompt; niente immagine di riferimento, solo `--sref` dello stadio 1 per lo stile, con `--sw 50` perché copi meno; nei `--no` "lying down, long low body, crawling, caterpillar, horizontal body".

**Stadio 2, seconda prova**

```text
mantis shrimp monster standing tall and upright like a boxer, its body raised vertically on its curled tail and short back legs, chest out, two big coral red club fists raised high in front of its face like boxing gloves, big round amber eyes on tall stalks each crossed by a bright band, small closed tail fan curled under it, blue and turquoise armored body, cream belly, tall vertical silhouette, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, lying down, long low body, crawling, caterpillar, horizontal body, claws, pincers, crab, lobster, crayfish, cannon, human body, human face, green, purple, pink, bubbles, open tail fan, red eyes, fine details, soft shading, painterly, thin outline --sref [LINK_CANOCCHIA_1]
```

**Stadio 3, seconda prova**

```text
huge armored mantis shrimp champion monster standing tall and upright, wide heavy shoulders of thick blue armor plates, two enormous coral red club fists raised in a boxing guard, glowing water bubbles circling only around the fists, its tail fan spread wide open behind its back like a big round peacock fan with two large eye spots, big round amber eyes on tall stalks each crossed by a bright band, blue and turquoise body, cream belly, tall silhouette with a big round fan behind, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, lying down, long low body, crawling, caterpillar, horizontal body, claws, pincers, crab, lobster, crayfish, cannon, human body, human face, lightning, fire, smoke, green, purple, pink, red eyes, fine details, soft shading, painterly, thin outline --sref [LINK_CANOCCHIA_1]
```

**Cosa guardare:** da nero lo stadio 2 è verticale e lo stadio 3 ha il disco dietro, e nessuno dei due è il bruco sdraiato. Se viene ancora sdraiato, si abbassa `--sw` a 25.

**Stadi 2 e 3 scelti (2026-12-27, Davide: "ora è andato molto meglio"):** `art/concept/canocchia_2.png` e `canocchia_3.png`, sprite in `art/sprites/`. Da nero: orizzontale, poi ritto a S, poi ritto col disco del ventaglio dietro. Ritocchi di Claude (`canocchia_2` e `canocchia_3` in `tools/sprite_retouch.json`): occhi ambra come allo stadio 1 (erano arancio-rossi e pesca); tolte le bolle che galleggiavano a sinistra dello stadio 3, una delle quali restava attaccata al contorno della clava; restano quelle sopra le clave. Allo stadio 3 le clave sono aperte a C, più vicine a una chela che a un pugno: **Davide le tiene così** (2026-12-28, "vanno bene così").

## 39. Terra — Casuario dall'elmo di cristallo (tre stadi scelti, 2026-12-28)

### L'idea: l'elmo che cresce

Idea di Claude, scelta da Davide il 2026-12-28 fra tre (scartati il fornaio che alza muretti di fango, sesto uccello del roster, e l'armadillo a tre fasce che rotola, quadrupede vicino al pangolino già scartato). Un elemento solo, la Terra. Zona proposta: **Campo**, a calci (la talpa sta sul Perimetro e fa imboscate).

**Da dove viene la logica.** Fatti veri del casuario:

- **I calci.** Ogni piede ha tre dita e sul dito interno un artiglio a pugnale lungo fino a 10 cm; scalcia in avanti e in basso e salta fino al petto di una persona ([Wikipedia](https://en.wikipedia.com/wiki/Cassowary), [Scientific American](https://www.scientificamerican.com/blog/tetrapod-zoology/how-dangerous-are-cassowaries-really/)).
- **L'elmo.** In testa ha un elmo spugnoso coperto di cheratina, che spunta a 1-2 anni; a cosa serva è ancora discusso, forse a farsi strada nel sottobosco ([San Diego Zoo](https://animals.sandiegozoo.org/animals/cassowary)).
- **Le età si vedono.** I pulcini sono a righe, i giovani bruni e senza elmo, gli adulti scuri con l'elmo.
- **Le ali.** Sono minuscole, con le penne ridotte a pochi aculei rigidi senza barbe ([Wikipedia](https://en.wikipedia.com/wiki/Cassowary), [Animal Diversity Web](https://animaldiversity.org/accounts/Casuariidae/)).

Da noi **l'elmo è un cristallo di roccia che cresce**: un punto appena visibile nel pulcino, una scheggia alta nel giovane, un grande cristallo da adulto, che a quel punto si allarga anche agli aculei delle ali. I calci spaccano il terreno.

**Le scelte di Davide (2026-12-28):** elmo di **cristallo** (fra righe che diventano strati di roccia, cristallo e stalagmite); colori **bruno scuro e ocra**: piume bruno scuro, collo color sabbia, bargigli terracotta, cristallo ocra-ambra.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il pulcino a righe | Il giovane corridore | L'adulto che scalcia |
| **Cosa c'è di nuovo** | — | **Collo lungo** e l'elmo di cristallo che diventa una scheggia alta | **Aculei di cristallo sulle ali** e l'artiglio a pugnale |
| **Cosa si aggiorna** | — | Le righe sbiadiscono; zampe lunghe | Elmo grande, corpo massiccio, bargigli terracotta |
| **Posa** | Tondo, piantato sulle zampe grosse | Ritto, collo in alto, a metà corsa | Piegato in avanti, una zampa alzata per il calcio |
| **Da nero** | Una palla su due zampe grosse | Un collo alto con la punta in testa | Una massa inclinata con la cresta e gli aculei, zampa alzata |

- **Somiglianze da evitare:** la **talpa-geode** (linea 3, la prima di Terra) ha una corona di cristalli **di tanti colori**: qui **un cristallo solo, ocra-ambra**, e nei `--no` "multicolored crystals, many crystals". **Doduo e Dodrio** dei Pokémon sono uccelli corridori, ma a più teste e senza elmo.
- **Regola 14:** zampe grosse e cristallo ci sono in tutti e tre gli stadi; le righe del pulcino sbiadiscono come nell'animale vero (crescendo cambia livrea, non perde una parte).
- **Come si generano** (regola nata dalla canocchia): stadi 2 e 3 con lo stadio 1 **solo come `--sref`**, la posa nuova all'inizio del prompt, niente immagine di riferimento.

### Prompt

**Stadio 1**

```text
baby cassowary earth monster, round fluffy chick standing on sturdy thick legs with three-toed feet, bold cream and dark brown stripes along its whole body, a tiny ochre amber crystal tip poking out of the top of its head, short neck, small beak, big round eyes, sand-colored throat, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, blue, purple, pink, green, multicolored crystals, many crystals, wings spread, flying, adult bird --sref [LINK_STILE]
```

**Stadio 1 scelto (2026-12-28):** `art/concept/casuario_1.png`, sprite `art/sprites/casuario_1.png`. Pulcino a righe crema e bruno, zampe ocra a tre dita, punta di cristallo ocra in testa, occhi neri; a pixel grossi come grillo e canocchia. Il collo è già un po' lungo: allo stadio 2 dev'essere molto più lungo e il corpo alto e snello.

**Stadio 2, prima prova (superata il 2026-12-28)**

```text
cassowary earth monster standing tall and upright mid-stride, very long thin neck stretched high, long powerful legs with big three-toed feet, a tall pointed ochre amber crystal shard growing on top of its head as a casque, dark brown feathers with faint fading cream stripes, sand-colored neck, small terracotta wattles on its throat, big round eyes, tall slim silhouette, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, round chick, short neck, crouching, bold stripes, blue, purple, pink, green, multicolored crystals, many crystals, wings spread, flying, fine details, soft shading, painterly, thin outline --sref [LINK_CASUARIO_1]
```

**Stadio 3, prima prova (superata il 2026-12-28)**

```text
huge cassowary earth monster leaning forward with one huge leg raised high to kick, a long dagger claw on its inner toe, a large ochre amber crystal casque on its head, its small wings ending in a few stiff ochre crystal quills, massive dark brown shaggy body, sand-colored neck, long terracotta wattles hanging from its throat, big round eyes, fierce, heavy forward-leaning silhouette, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, round chick, stripes, standing still, blue, purple, pink, green, multicolored crystals, crystals all over the body, wings spread, flying, fine details, soft shading, painterly, thin outline --sref [LINK_CASUARIO_1]
```

**Cosa guardare:** da nero lo stadio 2 è alto e snello col collo in su (non il pulcino ingrandito); lo stadio 3 è piegato in avanti con una zampa alzata, e il cristallo sta solo sull'elmo e sugli aculei delle ali, non su tutto il corpo. Se viene ancora simile allo stadio 1, `--sw 25`.

### Prima prova degli stadi 2 e 3: "sempre il solito problema" (Davide, 2026-12-28)

Le prove erano un casuario vero che cresce: giovane col collo lungo, adulto coi bargigli (sembrava un tacchino); il cristallo era un accessorio sulla testa. Lo stesso difetto del grillo: la creatura diventa solo più grande. Questa volta il problema era l'idea, non il prompt.

**La trasformazione nuova** (Davide, fra tre proposte di Claude: "A e B"): **torna dinosauro** e **l'elmo diventa un ariete**. Il casuario è un "fossile vivente" (gli uccelli discendono dai dinosauri, e ha ancora un artiglio sull'ala); crescendo va indietro nel tempo, e da adulto è un dinosauro piumato a testa bassa con un elmo di cristallo a cupola, come il **pachicefalosauro**, la cui cupola d'osso forse serviva a caricarsi di fronte: il 22% delle cupole studiate ha ferite in cima, come negli arieti, ma altri studiosi ne dubitano ([PLoS ONE 2013](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC3712952/), [National Geographic](https://www.nationalgeographic.com/science/article/butting-heads-over-skull-injuries-and-dinosaur-head-butts)). I dinosauri bipedi tenevano la coda lunga orizzontale per bilanciarsi ([PLoS ONE 2013, Pittman e altri](https://pmc.ncbi.nlm.nih.gov/articles/PMC3655181)): la posa da carica viene da sé.

| | Stadio 1 (scelto) | Stadio 2 | Stadio 3 |
| --- | --- | --- | --- |
| **Momento** | Il pulcino a righe | Il dinosauro si sveglia | Il dinosauro che carica |
| **Cosa c'è di nuovo** | — | **Coda ossea lunga** e **braccia corte ad artiglio** (dalle ali) | **Elmo a cupola di cristallo** che copre la testa, come un ariete |
| **Posa** | Tondo, piantato sulle zampe | Ritto, coda dietro | **Orizzontale**, testa bassa, coda tesa indietro |
| **Da nero** | Una palla su due zampe | Una figura ritta con coda e braccine | Una T coricata: cupola davanti, coda dietro |

- **Somiglianze:** **Archen e Archeops** dei Pokémon (uccelli-dinosauro di Roccia) volano e non hanno elmo; **Cranidos e Rampardos** sono pachicefalosauri: il nostro è piumato, col cristallo ocra al posto della cupola d'osso blu e senza spuntoni. Il **montone** (linea 17) carica a testa bassa, ma è un quadrupede con le corna: nei `--no` "horns, ram horns". Contro il tacchino: "turkey, big wattles".

**Stadio 2, seconda prova**

```text
cassowary earth monster turning into a small dinosaur, standing upright on long powerful legs, a long bony tail growing out behind it, short clawed arms grown from its small wings, a thick pointed ochre amber crystal casque on its head, dark brown feathers with faint fading cream stripes, sand-colored neck, big round eyes, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, round chick, crouching, bold stripes, turkey, big wattles, ostrich, blue, purple, pink, green, multicolored crystals, many crystals, wings spread, flying, fine details, soft shading, painterly, thin outline --sref [LINK_CASUARIO_1]
```

**Stadio 3, seconda prova**

```text
feathered dinosaur earth monster charging with its head lowered and body held horizontal, a huge rounded ochre amber crystal dome helmet covering the top of its head like a battering ram, a long thick tail stretched straight out behind it for balance, powerful running legs with big three-toed feet and dagger claws, short clawed arms, dark brown shaggy feathers on its body, sand-colored neck, big round eyes, low horizontal silhouette, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, round chick, stripes, standing upright, turkey, big wattles, ostrich, horns, ram horns, blue, purple, pink, green, multicolored crystals, crystals all over the body, wings spread, flying, fine details, soft shading, painterly, thin outline --sref [LINK_CASUARIO_1]
```

**Cosa guardare:** stadio 2 con la coda lunga e le braccine ad artiglio (non solo un collo più lungo); stadio 3 orizzontale con la cupola di cristallo davanti e la coda tesa dietro, senza bargigli da tacchino. Se Midjourney resta sul casuario vero, si toglie "cassowary" dal prompt dello stadio 3.

**Stadio 2 scelto (2026-12-28):** `art/concept/casuario_2.png`, sprite `art/sprites/casuario_2.png`: piccolo dinosauro con coda, braccine ad artiglio, righe che sbiadiscono e la scheggia di cristallo alta.

**Stadio 3, seconda prova:** la posa orizzontale con la coda tesa funziona, ma l'elmo è una mezza sfera appoggiata come un cappello che copre gli occhi: "così è solo buffo" (Davide). **Scelte di Davide (2026-12-28):** l'elmo diventa un **cuneo in avanti**, la scheggia dello stadio 2 cresciuta e piegata come la prua di un ariete, che esce dal cranio e lascia vedere l'occhio; e **altri cristalli**, sempre ocra-ambra, **in punta alla coda** (un grappolo come una mazza) e **negli artigli dei piedi**. Si fa nell'editor di Midjourney sulla seconda prova, in due passaggi ([documentazione](https://docs.midjourney.com/docs/the-web-editor)).

**Passaggio 1, l'elmo.** Col pennello Erase si cancellano tutta la mezza sfera e la cima della testa sotto di essa, più un po' d'aria davanti alla fronte (dove andrà la punta del cuneo); becco, collo e braccine non si toccano.

```text
a large wedge-shaped ochre amber crystal ram growing out of the top of its skull and pointing forward like the prow of a battering ram, faceted crystal with darker amber veins, its big round eye visible under the crystal brow, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, plain light grey background --no text, hat, mushroom, shell, round dome, helmet covering the eyes, blue, purple, pink, green, multicolored crystals, fine details, soft shading, painterly, thin outline --sref [LINK_CASUARIO_1]
```

**Passaggio 2, coda e artigli** (sull'immagine uscita dal passaggio 1). Si cancellano l'ultimo terzo della coda con un po' d'aria attorno, e gli artigli dei due piedi.

```text
the tip of its tail ending in a cluster of ochre amber crystal shards like a club, its long toe claws made of ochre amber crystal, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, plain light grey background --no text, blue, purple, pink, green, multicolored crystals, crystals all over the body, fine details, soft shading, painterly, thin outline --sref [LINK_CASUARIO_1]
```

**Cosa guardare:** il cuneo esce dal cranio e punta in avanti, a facce, con l'occhio visibile sotto; niente cappello né guscio. In punta alla coda un grappolo di schegge, artigli color ambra; il resto del corpo resta piume brune. Dopo l'editor si confrontano i colori col resto, come per le ali del grillo.

**Stadio 3 scelto (2026-12-28):** la seconda prova passata nell'editor, con l'elmo a cuneo che esce dal cranio, il grappolo di cristallo in punta alla coda e gli artigli d'ambra (`art/concept/casuario_3.png`, sprite `art/sprites/casuario_3.png`).

**Le dita (Davide, 2026-12-28: "hanno una zampa con 3 dita e una con 2").** In tutti e tre gli stadi la zampa dietro aveva due dita. Claude le ha sistemate sui `concept` (gli originali sono nella storia del repository): il terzo dito della zampa davanti copiato sulla zampa dietro, allo stesso posto del piede, senza l'alone chiaro del disegno, e le fessure chiuse col contorno nero. Guardati ingranditi: tre dita per zampa, nessuna riga dritta né buco. Allo stadio 3 l'artiglio aggiunto puntava in giù sotto lo stinco mentre gli altri due puntavano avanti: "sembrano montate male, soprattutto la terza" (Davide). Lì la zampa dietro è stata rifatta tutta: tolta sotto lo stinco e sostituita con una copia della zampa davanti (tre artigli a ventaglio e il tallone), un po' più in alto perché è più lontana; dove si sovrappongono resta davanti la zampa vera.

**Da decidere:** allo stadio 3 il corpo è quasi nero (allo stadio 2 è bruno) e l'elmo è un ocra spento, più scuro dei cristalli di coda e artigli.

---

## 40. Natura — Diavolo spinoso dal fiore (tre stadi scelti, 2026-12-28)

### L'idea: la finta testa che fiorisce

Idea nata da Davide ("qualcosa ispirato a un cactus"), dopo tre proposte di Claude scartate (l'insetto foglia spinoso, il millepiedi che fa da anello, il serpente liana). Fra quattro modi di fare un cactus (saguaro con le braccia di cholla, solo saguaro, solo cholla, diavolo spinoso) Davide ha scelto **il diavolo spinoso**, la lucertola che sembra un cactus. Un elemento solo, la Natura. Zona: **Attorno** (scelta di Davide), scudo spinoso vicino al domatore (la lumaca-felce sta nel Campo coi rovi).

**Fatti veri del diavolo spinoso** (*Moloch horridus*, Australia):

- **Beve con la pelle.** Fra le squame ha una rete di solchi sottili che portano l'acqua fino alla bocca per capillarità ([Wikipedia](https://en.wikipedia.org/wiki/Thorny_devil), [Comanns e altri, 2017](https://pmc.ncbi.nlm.nih.gov/articles/PMC5627102)).
- **La finta testa.** Sulla nuca ha una gobba spinosa di tessuto molle; se minacciato nasconde la testa vera fra le zampe davanti e mostra quella finta ai predatori ([Wikipedia](https://en.wikipedia.org/wiki/Thorny_devil)).
- **Dal cactus vero** (per il fiore): i fiori del saguaro si aprono di notte e li impollinano anche i pipistrelli ([National Park Service](https://www.nps.gov/sagu/learn/nature/saguaro-growth.htm)).

Da noi è tutto cactus: spine, colori, e allo stadio 3 dalla finta testa **sboccia un grande fiore di cactus**. La posa di difesa vera, testa giù e finta testa in alto, diventa la posa dello stadio 3: la testa vera nascosta, il fiore che attira i nemici lontano dal domatore.

**Le scelte di Davide (2026-12-28):** colori **verde cactus e sabbia** (corpo verde, spine sabbia chiaro, ventre crema); stadio 2 **la finta testa**, stadio 3 **il fiore** che ne sboccia; zona **Attorno**.

| | Stadio 1 (piccolo) | Stadio 2 (medio) | Stadio 3 (grande) |
| --- | --- | --- | --- |
| **Momento** | Il piccolo cactus che cammina | La finta testa | Il fiore che inganna |
| **Cosa c'è di nuovo** | — | **La finta testa** spinosa sulla nuca | **Un grande fiore di cactus** che sboccia dalla finta testa |
| **Cosa si aggiorna** | — | Corpo più lungo, spine più lunghe, corna sopra gli occhi più grandi | Corpo largo e basso, spine lunghe come aghi di cactus |
| **Posa** | Basso e tondo, zampette corte | A metà passo, coda alzata | **Testa vera giù fra le zampe**, la finta testa col fiore in alto |
| **Da nero** | Una palla spinosa bassa | Una lucertola con due "teste" | Un cuscino di spine con un fiore grande in cima |

- **Somiglianze da evitare:** **Cacnea e Cacturne** dei Pokémon (cactus che diventa uno spaventapasseri) e **Maractus** (cactus con le maracas): niente faccia da spaventapasseri, niente braccia, sempre a quattro zampe. Il **clamidosauro** (linea 24) è una lucertola col collare: qui niente collare (`frill` nei `--no`).
- **Regola 14:** spine, corna sopra gli occhi e colori restano in tutti e tre; la finta testa dello stadio 2 resta allo stadio 3, col fiore.
- **Come si generano** (regola nata dalla canocchia): stadi 2 e 3 con la posa nuova all'inizio del prompt e lo stadio 1 **solo come `--sref`**, senza immagine di riferimento.

### Prompt

**Stadio 1**

```text
baby thorny devil nature monster, small round lizard low to the ground covered in short cactus spines, two small horns above its eyes, cactus green body with sand-colored spines, cream belly, short stubby legs, short tail, big round eyes, cute, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, flowers, second head, frill, scarecrow, red, purple, pink, blue, standing upright, arms --sref [LINK_STILE]
```

**Stadio 1 scelto (2026-12-28):** `art/concept/diavolo_1.png`, sprite `art/sprites/diavolo_1.png`. Lucertolina tonda verde cactus, spine e cornetti sabbia, ventre crema, a pixel grossi come gli altri stadi 1 del sesto giro; zampette a moncherino con le spine.

**Stadio 2, prima prova (superata il 2026-12-28)**

```text
thorny devil nature monster walking mid-stride with its tail raised, longer lizard body covered in long cactus spines, a round spiny false head bump growing on the back of its neck, two bigger horns above its eyes, cactus green body with sand-colored spines, cream belly, four short sturdy legs, big round eyes, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, round ball body, sitting, flowers, frill, scarecrow, red, purple, pink, blue, standing upright, arms, fine details, soft shading, painterly, thin outline --sref [LINK_DIAVOLO_1]
```

**Stadio 3, prima prova (superata il 2026-12-28)** (il fiore è bianco e giallo pallido come quello del saguaro: niente rosa, che è della Corruzione)

```text
thorny devil nature monster in a defensive pose with its real head tucked down low between its front legs and one big round eye peeking out, a large spiny false head on the back of its neck with a big white and pale yellow cactus flower blooming on top of it, wide low body covered in long needle-like cactus spines, cactus green body with sand-colored spines, cream belly, four sturdy legs on the ground, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, head held high, frill, scarecrow, face on the flower, red, purple, pink, blue, standing upright, arms, fine details, soft shading, painterly, thin outline --sref [LINK_DIAVOLO_1]
```

**Cosa guardare:** stadio 2 più lungo, a metà passo, con la gobba spinosa sulla nuca che sembra una seconda testa; stadio 3 con la testa vera giù fra le zampe e il fiore grande in cima alla finta testa, niente faccia sul fiore. Se viene simile allo stadio 1, `--sw 25`.

### Prima prova degli stadi 2 e 3 (Davide, 2026-12-28)

"Nella seconda non si capisce che palla tiene dietro la testa; la terza, per quanto bella, non ha elementi di spicco rispetto alla 2." Analisi di Claude: a questa grandezza la finta testa è solo una gobba, niente la fa leggere come testa; e lo stadio 3 aveva lo stesso corpo lungo con la coda alzata dello stadio 2, cambiava solo il fiore.

**Le scelte di Davide:** allo stadio 2 la gobba diventa un **bocciolo di cactus** chiuso e spinoso sulla nuca (l'idea della finta testa resta nella storia, non nel disegno); allo stadio 3 **la coda si raddrizza in una colonna di saguaro con due braccia**, e il bocciolo sulla nuca è sbocciato nel fiore (scelta di Claude sul posto del fiore: dove c'era il bocciolo, perché si veda che è lui; si può spostare in cima alla colonna). Il saguaro ha pieghe verticali come una fisarmonica che si allargano quando si riempie d'acqua ([National Park Service](https://www.nps.gov/sagu/learn/nature/saguaro.htm)): la colonna ha le pieghe.

| | Stadio 1 (scelto) | Stadio 2 | Stadio 3 |
| --- | --- | --- | --- |
| **Cosa c'è di nuovo** | — | **Bocciolo** di cactus sulla nuca | **Coda a colonna di saguaro** con due braccia; il bocciolo è sbocciato |
| **Posa** | Basso e tondo | A metà passo, coda arricciata | Corpo basso, colonna dritta dietro |
| **Da nero** | Una palla spinosa | Una lucertola col bocciolo | Un corpo basso con un saguaro alto dietro |

Nei `--no` non c'è più `arms` (il saguaro ha le braccia): ci sono `human arms, hands`.

**Stadio 2, seconda prova**

```text
thorny devil nature monster walking mid-stride with its long tail curled up, a closed spiny green cactus flower bud growing on the back of its neck, longer lizard body covered in long cactus spines, two bigger horns above its eyes, cactus green body with sand-colored spines, cream belly, four short sturdy legs, big round eyes, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, round ball body, open flower, petals, second head, frill, scarecrow, red, purple, pink, blue, standing upright, human arms, fine details, soft shading, painterly, thin outline --sref [LINK_DIAVOLO_1]
```

**Stadio 3, seconda prova**

```text
thorny devil nature monster whose tail rises straight up into a tall ribbed saguaro cactus column with two upturned cactus arms, a big white and pale yellow cactus flower blooming open on the back of its neck, low wide lizard body covered in long needle-like cactus spines, cactus green body with sand-colored spines, cream belly, four sturdy legs on the ground, big round eyes, low body with a tall cactus column behind, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, curled tail, scarecrow, face on the cactus, human arms, hands, red, purple, pink, blue, standing upright, fine details, soft shading, painterly, thin outline --sref [LINK_DIAVOLO_1]
```

**Cosa guardare:** il bocciolo si legge come bocciolo (chiuso, a punta, spinoso), non come palla; allo stadio 3 la colonna dritta con le braccia è la cosa che si vede per prima, e da nero lo stadio 3 non somiglia allo stadio 2.

### Gli stadi scelti (Davide, 2026-12-28)

Nessuna delle seconde prove è servita così com'era. Davide ha scelto (la colonna di saguaro "fa schifo come viene", tolta):

- **Stadio 2:** una prova della seconda tornata, `art/concept/diavolo_2.png`: corpo lungo e basso tutto spine, testa giù, **un fiore bianco-verde in punta alla coda arricciata**.
- **Stadio 3:** una prova della **prima** tornata, `art/concept/diavolo_3.png`: spine lunghissime come aghi, coda alta e dritta, **un grande fiore bianco col cuore arancio sulla nuca**, la testa vera bassa sotto.

| | Stadio 1 | Stadio 2 | Stadio 3 |
| --- | --- | --- | --- |
| **Cosa c'è di nuovo** | — | Un fiore piccolo in punta alla coda | Il fiore grande, sbocciato sulla nuca; spine lunghe come aghi |
| **Posa** | Basso e tondo | Lungo, testa giù, coda arricciata | Testa vera sotto il fiore, coda alta e dritta |
| **Da nero** | Una palla spinosa | Una lucertola irta col fiorellino in coda | Un cespuglio di aghi col fiore davanti e la coda in alto |

Sprite `art/sprites/diavolo_1..3.png`; il secondo occhio, che spunta di lato alla testa nello stadio 3, è giusto così.

**Il verde (Davide, 2026-12-28: "Ravviva il verde"):** lo stadio 3 era verde oliva spento. Col file dei ritocchi (`diavolo_3` in `tools/sprite_retouch.json`) i verdi prendono la tinta dello stadio 2 e sono più saturi e chiari (tinta 72 → 84, saturazione 0,43 → 0,58, luce 0,50 → 0,57, misurati sullo sprite); spine, ventre e fiore non cambiano.

---

### Alternativa in bozza — Cactus proliferante (2026-12-28)

Davide ha chiesto di tenerlo in bozza per una valutazione futura. La linea 40 scelta resta il Diavolo spinoso dal fiore. Nessuno sprite di questa alternativa è stato importato.

Natura pura, proposta per il Perimetro. La [cholla](https://www.nps.gov/places/cholla-cactus-cholla-cactus-garden.htm) perde segmenti che si attaccano agli animali e possono radicare. Qui la coda fa crescere piccoli cactus viventi da lanciare verso l'orda. Il ruolo di evocatore è da valutare.

| | Stadio 1 | Stadio 2 | Stadio 3 |
|---|---|---|---|
| Momento | Germoglio | Gemmazione | Colonia |
| Cosa c'è di nuovo | Piccolo germoglio dietro | Un figlio sorridente in punta alla coda | Grappolo di figli e collo arcuato |
| Cosa si aggiorna | Bocciolo arancione e piedini di radice | Coda segmentata e radici divaricate | Fiore aperto, zampe legnose e spine frontali lunghe |
| Posa | Raccolta | Bassa sulle quattro zampe | Petto alto e testa china |
| Da nero | Palla con codino | Corpo basso e coda a uncino | Due archi con fiore e grappolo alle estremità |

Da decidere se mantenere il quarto piccolo sotto il grappolo, quanto ravvivare il verde e come rendere il centro del fiore.

## 43. Metallo — Due linee in bozza (2026-12-28)

**Decisione di Davide (2026-12-28): si tengono tutte e due**, chitone e vespa, come due linee di Metallo a un elemento: "va bene se abbiamo più monotipo". Parere di Claude, riportato perché resti: il chitone ha lo stadio 1 a ciottolo, senza niente che sporga (il difetto degli stadi 1 visto nello studio), e gli stadi 2 e 3 vicini; la vespa allo stadio 3 (ago lungo e tre punte in basso) va tenuta lontana da Beedrill dei Pokémon, e gli insetti nel roster sono già sei (falena, scarabeo, formica, lucciola, grillo, bruco). Fatti ricontrollati: i denti del chitone sono il biominerale più duro conosciuto ([PMC](https://pmc.ncbi.nlm.nih.gov/articles/PMC8202020)); la punta dell'ovopositore della vespa dei fichi *Apocrypta westwoodi* è indurita dallo zinco ([Journal of Experimental Biology, 2014](https://cob.silverchair.com/jeb/article/217/11/1833/12132/Parasitic-fig-wasps-bore-with-zinc-tipped-drill)).

Davide ha chiesto di conservare entrambe le proposte allo stesso livello. La scelta della linea 43 resta aperta. Le tre forme di ciascuna sono state disegnate in chat. Zone, tecniche e ritocchi restano proposte. Nessun inserimento nel gioco.

### 43A. Chitone di magnetite — Bozza

La [magnetite dei denti](https://www.mccormick.northwestern.edu/materials-science/documents/newsletters/spring-2011.pdf) ispira la radula che raschia le difese dei gruppi vicini al domatore (Attorno). Argento, antracite, lingua rosa e denti neri lucidi.

| | Stadio 1 | Stadio 2 | Stadio 3 |
|---|---|---|---|
| Momento | Raschiamento | Triturazione | Divoramento |
| Cosa c'è di nuovo | Due dentoni neri e linguetta rosa | Denti laterali sulla lingua | Cresta sulla testa e punte dorsali rivolte indietro |
| Cosa si aggiorna | Placche tonde e piede scuro | Placche sovrapposte, zanne ricurve | Lingua a uncino, zanne lunghe e placche sporgenti |
| Posa | Schiacciato a terra | Anteriore sollevato | Proteso in avanti, coda alzata |
| Da nero | Ciottolo | Virgola alta | Arco seghettato e lingua sporgente |

Da valutare la distinzione tra le ultime due sagome. Prima di un eventuale uso riportare gli occhi all'ambra, perché il rosso è riservato ai nemici corrotti.

### 43B. Vespa iridescente — Bozza

Lo [zinco nella punta dell'ovopositore](https://www.abc.net.au/science/archive/articles/2014/05/29/4014973.htm) ispira la perforatrice che cerca i punti deboli dei bersagli corazzati sul Perimetro. Metallo blu petrolio, occhi verde menta e ali lavanda.

| | Stadio 1 | Stadio 2 | Stadio 3 |
|---|---|---|---|
| Momento | Puntura | Perforazione | Affondo |
| Cosa c'è di nuovo | Piccolo ago ricurvo | Vita sottile e ago lungo | Due guaine aperte ai lati dell'ago e cresta sul capo |
| Cosa si aggiorna | Addome tondo e ali ovali | Addome segmentato, testa triangolare e ali affusolate | Quattro ali divaricate, segmenti appuntiti e ago centrale molto più lungo |
| Posa | Raccolta in volo | Addome ripiegato in avanti | Addome pendente e punta obliqua |
| Da nero | Chicco alato | Falce | Ventaglio alato e tre punte inferiori |

Da controllare a dimensione di gioco le zampe e il bordo delle ali del terzo stadio.



## 44. Corruzione — Planaria (bozza, 2026-12-28)

Tre forme viste in chat. La [scissione delle planarie](https://biology.ucsd.edu/about/news/article_092517.html) si interrompe nella creatura immaginaria. L'occhio del fianco diventa il centro del corpo condiviso. Rosa acceso, segni petrolio, punte viola, occhi menta e sorrisi innocenti.

| | Stadio 1 | Stadio 2 | Stadio 3 |
|---|---|---|---|
| Momento | Prima gemma | Sviluppo dell'occhio | Proliferazione |
| Cosa c'è di nuovo | Occhietto sul fianco | Collo eretto | Tre colli indipendenti e base lobata |
| Cosa si aggiorna | Macchie scure e lobi ricurvi | Occhio laterale dominante e lobi striati | Occhio centrale e disegni ramificati |
| Posa | Raccolta | Testa alta e coda arricciata | Teste ad altezze diverse |
| Da nero | Corpo basso con due punte | Curva verticale | Ventaglio a tre bracci |

Proposta per Attorno al domatore. Le tre teste collegano tre avversari e condividono parte dei danni fra loro. Da provare in gioco.

**Le tre teste sono volute (Davide, 2026-12-28).** L'occhio nasce come un'appendice sul fianco, allo stadio 2 cresce su un collo suo, e allo stadio 3 **si scambia con il resto del corpo**: diventa lui la creatura principale, e il corpo di prima è solo una delle teste. Non sono teste aggiunte, è il corpo che passa all'occhio. Claude aveva obiettato che "più teste a ogni stadio" è l'idea facile citata da Masuda nello studio, e che l'occhio tocca il tema del tasso degli occhi (linea 8): con questa spiegazione l'evoluzione ha un perché. Da controllare sui disegni che si legga lo scambio (l'occhio al centro e più grande delle teste) e che non somigli a Hydreigon.

## 41. Aria — Calamaro volante (bozza, 2026-12-28)

Scheda e immagini in `art/concept/bozze/README.md`. Fatto vero: i calamari oceanici escono dall'acqua spinti a getto e planano con pinne e braccia aperte, fino a una trentina di metri ([Università di Hokkaido](https://www.global.hokudai.ac.jp/?p=5792), [Marine Biology 2013](https://link.springer.com/doi/10.1007/s00227-013-2169-9)). Parere di Claude: stadio 1 riuscito; stadi 2 e 3 quasi uguali da neri, e simili a Mantine dei Pokémon. **Davide, 2026-12-28: lo stadio 3 va bene così.**

## Settimo giro — Candidati monoelementali

Ordine di lavoro proposto per questo giro – Fuoco, Acqua, Terra, Aria, Fulmine e Corruzione. Natura e Metallo restano fuori per scelta di Davide, avendo già due design candidati ciascuno.
## Sfondo tolto dallo script; colori annullati (2026-12-02)

Il 2026-12-02 lo script aveva cambiato i colori di 29 sprite (i ritocchi di colore segnati linea per linea). **Davide li ha fatti annullare lo stesso giorno: i colori si valutano in un altro momento; lo script si occupa solo di togliere ogni traccia dello sfondo.** Gli sprite hanno di nuovo i colori di Midjourney (controllato pixel per pixel). I ritocchi di colore restano scritti nelle sezioni delle linee, da valutare. Le immagini di `art/concept/` restano quelle di Midjourney: le eccezioni per singole immagini sono in `tools/sprite_retouch.json`.

**Correzioni del ritaglio:**

| Sprite | Problema | Correzione |
|---|---|---|
| Tasso 2, leone 1, coniglio 3, lumaca-felce 3, sfinge 3, barracuda 3, talpa evoluta, talpa corrotta | zone di sfondo chiuse dentro la creatura (fra una zampa e la pancia, fra due fulmini) restavano nello sprite | per tutti gli sprite: i buchi chiusi del colore dello sfondo, anche piccoli, si tolgono insieme alla loro sfumatura chiara |
| Lemure 2 | la cresta di pelo chiaro, senza contorno, era tolta come sfondo | per questa immagine lo script riprende le parti chiare senza contorno che non stanno all'altezza dei piedi (lì c'è l'ombra) |
| Squalo 2 | i getti d'acqua chiari erano tolti come sfondo | come il lemure 2 |
| Scarabeo 3, coniglio 3, sfinge 2, sfinge 3 | spazi bianchi di sfondo rimasti, segnati da Davide (fra antenna e ala, sulla gamba, fra le zampe) | tolti con l'eccezione "clear" (zone chiare da togliere, con un riquadro dove serve) |
| Sfinge 3 | gli sbuffi di sabbia, segnati da Davide, erano tolti, poi ripresi ma ruvidi | morbidi come nell'originale (Davide): fuori dal corpo ogni pixel è trasparente quanto somiglia allo sfondo (eccezione "soft"), solo vicino al corpo |
| Sfinge 3 | uno spazio bianco-lilla fra due piume dell'ala, più due puntini di sfondo nell'ala | tolti con l'eccezione "clear" (Davide: "sì, toglilo") |
| Leone 3 | la criniera, quasi del colore dello sfondo, era tolta | ritaglio "a colore" (già dal 2026-12-02) |
| Lombrico 2 | la pozza azzurra sotto il corpo restava | la pozza si cancella prima del ritaglio (è terreno, non creatura) |

**Bordi (2026-12-02, dopo un'osservazione di Davide: "non sembrano scontornate bene"):** lo script decideva cos'è sfondo sull'immagine ridotta a 512 px e riportava la scelta sull'originale (circa 2000 px), così il bordo veniva a scalini e restavano puntini e filini chiari. Ora la fascia del bordo si rifinisce sull'originale: ogni pixel è trasparente, pieno o a metà secondo quanto somiglia allo sfondo, e il colore dei pixel a metà si ripulisce dallo sfondo, così non resta l'alone chiaro. Le tasche di sfondo chiuse dal contorno scuro (fra le foglie della felce, fra le gambe del coniglio, fra le piume della sfinge) diventano trasparenti; le parti chiare del corpo (piume, criniera, occhi, riflessi) restano, perché confinano col resto del corpo e non solo col contorno.

**Limiti:** la ripresa delle parti chiare non è accesa per tutti perché su altre immagini riprenderebbe pezzi d'ombra e polvere; si accende immagine per immagine. I pezzi staccati piccoli (scintille, gocce, semi) spariscono ancora.

**Da fare ancora, perché cambiano la forma** (rigenerare con Midjourney o ritoccare con ChatGPT, con le richieste scritte nelle sezioni delle linee):

- ~~**Furetto, stadi 2 e 3:** il ciuffo è di fuoco invece che di pelo.~~ Va bene di fuoco (Davide, 2026-12-04): non si rigenera.
- **Lemure, stadio 3:** la faccia nera. Non si schiarisce col colore perché è dello stesso nero del contorno: lo script schiarirebbe anche quello.
- **Lemure:** la scintilla allo stadio 1 (manca) e allo stadio 2 (piccola); facoltativo, la palla di scintille dello stadio 3.
- **Talpa-geode, stadi 2 e 3:** stessa sagoma; più avanti.
- Facoltativi: tentacoli d'acqua della medusa (stadio 3), quattro ali del colibrì (stadio 2), tartaruga dello stadio 1 meno cyborg, ali della sfinge meno a nuvola (stadio 3), zampe e fiamma a giglio dello scarabeo.
- Non ritoccato: lo scarabeo è molto scuro, ma le sue parti roventi si leggono; se serve si schiarisce come la tartaruga.

## Domande aperte

- [x] Le linee diventano il nuovo roster? **Sì**: per ora le 8 a un elemento, con le schede in `MOSTRI.md`; le 8 a due elementi arrivano più avanti (Davide, 2026-12-03; il 2026-12-02 qui c'era scritto "tutte e 16").
- [x] Quali stadi usa l'orda? **Tutti e tre** (Davide, 2026-12-02).
- [x] Cosa fa lo shader della corruzione? **Copre le fattezze**: resta la sagoma (Davide, 2026-12-02). Come di preciso è da progettare.
- [x] Nomi delle creature: **li decide Davide a parte**, con le schede in `MOSTRI.md`.
- [x] Il dettaglio del colore dell'elemento sui nemici resta anche con lo shader che copre le fattezze (Davide, 2026-12-02); in più c'è l'icona dell'elemento sopra di loro. *Cambiato il 2026-12-03 (Davide): sui nemici solo viola e occhi rossi, l'elemento lo dice l'icona.*
- [x] Come funzionano le evoluzioni nel gioco: decise il 2026-12-02 (`DESIGN.md`, "I mostri"; ogni linea in `MOSTRI.md`).
- [ ] La grandezza degli stadi nel gioco (70%, 100%, 140%) è un segnaposto: va provata quando le evoluzioni entreranno nel gioco.
- [x] Lo sfondo negli sprite (buchi rimasti, parti del corpo tolte, stadio 3 del leone): **sistemato dallo script** (2026-12-02).
- [x] I ritocchi di colore: fatti e poi annullati da Davide il 2026-12-02, **valutati con lui il 2026-12-04** (regole in `tools/sprite_retouch.json`). Fatti: talpa 1 (zampe e naso rosa-beige), talpa 3 (corpo ocra e marrone; cristalli e venature come cristalli di più colori, idea di Davide), tasso 2 e 3 (strisce e occhi al rosa dello stadio 1), coniglio 3 (occhi, ghigno, artigli e pungiglione rosa), tartaruga 1-3 (artigli grigio topo; la bocca resta rossa, Davide), colibrì 3 (azzurro invece del viola), lombrico 3 (vetro color sabbia, fulmini gialli), barracuda 2 (anelli gialli), squalo 1 (placche grigio acciaio), sfinge 1 (zampe ocra), leone 2 (bordo della criniera grigio chiaro invece che rosso), medusa 2 (bordi azzurri), furetto 2 (pelo crema senza verde né lilla), lumaca 2 e 3 (occhi crema con la pupilla scura, come lo stadio 1), falena 2 (schiarita come le altre falene). Non schiariti, scelta di Davide: tartaruga, tasso, falena 1, scarabeo.
- [ ] I ritocchi di forma (elenco in "Sfondo tolto dallo script; colori annullati"): da rigenerare o da fare con ChatGPT o un altro programma; quasi tutti facoltativi.
- [x] Le 8 linee diventano il nuovo roster al posto dei 6 nomi del folklore? Sì, deciso da Davide il 2026-12-02 (`DESIGN.md`, "Il roster"); le schede di gioco sono in `MOSTRI.md`.
- [x] Roster da 8 o da 16 linee: per ora le 8 a un elemento, le altre 8 più avanti (Davide, 2026-12-03).
- [x] Nomi delle creature delle 8 linee a un elemento: decisi da Davide il 2026-12-02/03, uno per stadio, in `MOSTRI.md`.
- [ ] Link Midjourney del furetto evoluto (`[LINK_STILE]`).
- [ ] Contorno esterno uguale per tutti (nero, stessa grossezza sullo schermo): provato il 2026-12-04, a Davide "alcune migliorano, altre peggiorano"; **messo da parte, da rivedere più avanti** (Davide). Il programma c'è, spento: `uniform_outline` in `tools/sprite_pipeline.py`, si accende con `OUTLINE_ON` per tutti o con `outline: true` in `tools/sprite_retouch.json` per un solo sprite. Fatto davvero solo lo scoiattolo 3 (contorno da rosso a nero e più sottile).
