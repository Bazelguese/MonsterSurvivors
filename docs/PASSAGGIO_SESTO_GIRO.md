# Passaggio di consegne: il sesto giro dei mostri (2026-12-28)

Documento per riprendere il lavoro in un'altra chat o sessione. Le fonti complete sono in `docs/LINEE_EVOLUTIVE.md` (sezione "Il sesto giro" e schede 37-39), `docs/STUDIO_MONSTER_DESIGN.md` e `docs/DIARIO.md`. Il lavoro è sul ramo `claude/kind-mayer-bw7ono`, PR [Bazelguese/MonsterSurvivors#183](https://github.com/Bazelguese/MonsterSurvivors/pull/183) unita il 2026-12-28 (linee 37-39); il seguito è in una PR nuova dallo stesso ramo.

## Cosa si sta facendo

Davide (game designer, non programma, scrive in italiano) ha chiesto mostri nuovi. Ha scelto **una seconda linea a un elemento per ogni elemento** (linee 37-44), una alla volta. Ogni linea ha 3 stadi; le immagini le genera Davide in Midjourney coi prompt che gli si danno, poi le manda in chat e si importano come sprite. Le linee nuove **non entrano nel gioco** finché Davide non lo decide: per ora sono solo disegni e schede.

| Linea | Elemento | Animale | Stato |
| --- | --- | --- | --- |
| 37 | Fuoco | Grillo lottatore (mandibole roventi, poi ali a ventaglio in fiamme) | tre stadi fatti |
| 38 | Acqua | Canocchia (pugno che fa scoppiare l'acqua; blu, clave corallo, occhi ambra) | tre stadi fatti |
| 39 | Terra | Casuario che torna dinosauro (elmo di cristallo ocra che diventa un ariete a cuneo) | tre stadi fatti; un dubbio aperto, sotto |
| 40 | Natura | Diavolo spinoso dal fiore (lucertola-cactus, Attorno; la finta testa sulla nuca che allo stadio 3 fiorisce) | tre stadi scelti (da decidere: il verde oliva dello stadio 3) |
| 41 | Aria | da fare: **Campo o Attorno** (il colibrì è Perimetro, cecchino) | |
| 42 | Fulmine | da fare: **Campo o Perimetro** (il lemure è Attorno, batteria) | |
| 43 | Metallo | da fare: **Attorno o Perimetro** (la tartaruga è Campo, esca e morso) | |
| 44 | Corruzione | da fare: **Attorno o Perimetro** (il tasso è Campo, sbrana) | |

**Dubbio aperto sul casuario (linea 39):** allo stadio 3 il corpo è quasi nero (allo stadio 2 è bruno) e l'elmo è un ocra spento, più scuro dei cristalli di coda e artigli. Chiesto a Davide se scaldarli; non ha ancora risposto.

## Il metodo (come vuole lavorare Davide)

1. **Una linea alla volta.** Per ognuna si propongono **3 idee**, ognuna con fatti veri dell'animale **controllati su fonti e linkati**, la zona (Campo, Attorno, Perimetro), come combatte e una tabella delle tre sagome. Davide sceglie (con domande a scelta multipla); ama decidere insieme le cose importanti (colori, cosa cresce), quindi chiedere invece di dare per scontato.
2. **Ogni stadio cambia forma, non solo grandezza.** È il difetto che Davide ha segnalato più volte ("diventa solo più grande", "sempre il solito problema"). Ogni stadio aggiunge **una cosa nuova**, aggiorna le vecchie, e spesso cambia **posa e sagoma** (es. canocchia: orizzontale, poi ritta, poi ritta col disco del ventaglio; casuario: pulcino tondo, poi dinosauro ritto, poi dinosauro orizzontale a testa bassa). La tabella della scheda ha sempre le righe: Momento, Cosa c'è di nuovo, Cosa si aggiorna, Posa, **Da nero** (la sagoma).
3. **"Design semplici ma intelligenti"** (Davide): un'idea sola che lega i tre stadi, con un perché vero.
4. **Lezioni da non ripetere** (`STUDIO_MONSTER_DESIGN.md`): niente "animale + elemento" appiccicato; niente animale che diventa un oggetto; niente corpo che fa da contenitore; l'evoluzione aggiunge, non toglie (regola 14).
5. **Corpi:** preferire quelli poco usati nel roster (ci sono già circa 13 quadrupedi a pelo; pochi senza zampe, piantati, nuotatori). Controllare sempre le somiglianze coi Pokémon e con le altre linee.
6. **Animali da non riproporre:** quelli delle 36 linee (furetto, medusa, talpa, lumaca, colibrì, lemure, tartaruga, tasso, falena, sfinge, barracuda, scarabeo, coniglio, leone, lombrico, squalo, montone, scorpione, pipistrello, axolotl, cavalluccio, cervo, scoiattolo volante, clamidosauro, elefante, ippopotamo, pesce palla, upupa, formica, cuculo, martin pescatore, istrice, lucciola, ghepardo, rana, gipeto, bruco), i nuovi (grillo, canocchia, casuario) e gli scartati: cammello, rana pescatrice, pangolino, cinghiale, marmotta, granchio eremita, capibara, ragno, nibbio, rondine, gatto, ganga, torpedine, bradipo, fenicottero, lumaca di mare, gamberetto pistola, yak, libellula, pinguino, cicala, basilisco, castoro, panda, weta, anguilla, tardigrado, fornaio (uccello), armadillo.
7. **Colori:** si legge l'elemento (Fuoco rosso, Acqua blu, Terra ocra/bruno, Natura verde, Aria azzurrino, Fulmine giallo, Metallo grigio, Corruzione rosa). **Mai occhi rossi** (sono il segno dei nemici corrotti): se Midjourney li fa rossi, si ricolorano (ambra) con un ritocco. I cristalli di Terra sono di un colore solo, perché la talpa-geode li ha di tanti colori.

## I prompt per Midjourney

**Stadio 1** (prima di tutto), con lo stile di riferimento del progetto:

```text
<descrizione del mostro>, pixel art monster sprite, GBA-era creature design, thick dark outline, flat saturated colors, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, <colori e cose da evitare> --sref [LINK_STILE]
```

**Stadi 2 e 3** (dopo che Davide ha scelto lo stadio 1). Regola nata dalla canocchia: **la posa e la sagoma nuove all'inizio del prompt**; lo stadio 1 **solo come `--sref`**, mai come immagine di riferimento (fa copiare corpo e posa); `--sw 50` (25 se copia ancora troppo); nei `--no` si vieta la posa **vecchia**, mai quella nuova. Se lo stadio 1 è a pixel grossi (finora lo sono stati tutti):

```text
<posa e sagoma nuove>, <descrizione>, chunky low-resolution pixel art with big pixels, very thick dark outline, simple flat shading with two tones per color, few colors, GBA-era creature design, light from top left, three-quarter view facing left, full body, plain light grey background --ar 1:1 --stylize 50 --sw 50 --no text, scenery, multiple creatures, shadow, sleeping, closed eyes, <posa vecchia>, <colori da evitare>, fine details, soft shading, painterly, thin outline --sref [LINK_<STADIO 1>]
```

Al posto di `[LINK_...]` Davide mette i suoi link. **Ritocchi locali** (ali in più, un elmo da rifare): nell'editor di Midjourney, cancellando solo quella zona col pennello Erase e scrivendo un prompt che descrive solo quella parte. Dopo l'editor i colori del resto possono cambiare: si confrontano con la prova di prima e si riportano.

## Importare un'immagine come sprite (serve il repository)

1. Salvare l'immagine come `art/concept/<nome>_<stadio>.png` (es. `casuario_2.png`).
2. `python3 tools/sprite_pipeline.py art/concept art/sprites <nome>_<stadio>` (ritaglia lo sfondo, fa lo sprite da 256 px in `art/sprites/`).
3. Guardarlo **ingrandito** e anche come sagoma nera accanto agli altri stadi (mai dire "fatto" senza averlo visto). Ritocchi di colore o cancellature: `tools/sprite_retouch.json` (la spiegazione delle opzioni è nella chiave `_spiegazione`), aggiungendo la voce **in fondo** senza riformattare il file.
4. `tools/godot.sh --headless --path . --import`, poi nel file `art/sprites/<nome>.png.import` mettere `detect_3d/compress_to=0` e `mipmaps/generate=true` (come tutti gli altri sprite), e importare di nuovo.
5. `git checkout tools/__pycache__` (la pipeline lo sporca).
6. Scheda della linea in `docs/LINEE_EVOLUTIVE.md` (prima di "## Sfondo tolto dallo script"), due righe in `docs/DIARIO.md`, commit in italiano con le righe di attribuzione, push sul ramo.

## Testo da incollare in una chat nuova

> Sto progettando i mostri di un gioco (monster taming alla Vampire Survivors, sprite in pixel art generati con Midjourney). Ho già fatto la seconda linea a un elemento per Fuoco (grillo lottatore), Acqua (canocchia) e Terra (casuario che torna dinosauro). Adesso tocca alla **Natura** (linea 40), che deve stare **Attorno al domatore o sul Perimetro** e avere un corpo e un modo di combattere diversi dalla lumaca-felce (Campo, rovi). Seguiamo il metodo e le regole del documento qui sotto: proponimi 3 idee con fatti veri e fonti, poi mi fai qualche domanda per decidere insieme, e infine scrivi il prompt dello stadio 1. Ricorda: ogni stadio deve cambiare forma, non solo crescere.
>
> (incollare sotto tutto questo documento)
