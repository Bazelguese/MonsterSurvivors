# Monster Survivors — Ambientazione e stile

Dec 1, 2026 · @Davide

Serve come guida per lo style bible e per i prompt delle immagini, non è una storia: storia e dialoghi restano fuori dal prototipo (vedi `DESIGN.md`). Regole e numeri del gioco restano in `DESIGN.md`; qui non cambia nessuna meccanica.

## L'idea: mostri carini, orda horror

Deciso da Davide il 2026-12-01. I mostri della squadra sono creature carine e colorate. L'orda è fatta delle stesse creature, ma corrotte: grigie, deformate, sanguinanti. Il contrasto tra i due è l'identità del gioco.

Il design lo prevede già in parte: l'orda è fatta dei mostri del roster in versione "corrotta" (vedi `DESIGN.md`, "Orda, élite e patto"). Qui la corruzione diventa horror.

Niente folklore: le creature non vengono da leggende (scelta di Davide). Il roster attuale ha ancora nomi presi dal folklore, che in `DESIGN.md` sono già segnati come segnaposto.

## Il mondo in breve (proposta, da confermare)

- **La corruzione.** Una forza che trasforma le creature in cose sbagliate: carne, deformità, sangue.
- **Il legame.** Il domatore lega a sé alcune creature, e il legame le tiene come sono: carine, colorate, sé stesse.
- **L'orda.** Creature senza legame, prese dalla corruzione.
- **Gli élite.** Creature corrotte in cui si riconosce ancora quella di prima. Il patto di reclutamento la riporta indietro: un élite reclutato torna carino. Il costo del patto (HP, una scelta di livello, forza) è quello che il domatore paga per strapparla alla corruzione.
- **Il domatore.** Chi sia (volto e nome, o figura anonima) è ancora aperto.

## I tipi

Le regole del ciclo non cambiano. Ogni tipo ha una versione carina (squadra) e una corrotta (orda), così anche nelle ondate tipizzate si capisce subito di che tipo è il nemico.

| Tipo | Colore | Squadra (carina) | Orda (corrotta) — proposta |
| --- | --- | --- | --- |
| Fuoco | Rosso | Brace, fiammelle | Carbonizzata, crepata, fumante |
| Acqua | Blu | Gocce, bolle | Annegata, gonfia, pallida |
| Natura | Verde | Foglie, germogli | Marcia, muffa, radici che escono dal corpo |
| Terra | Marrone/ocra | Pietra, sabbia | Ossa scoperte, pietra spaccata |

## Stile visivo

### Mostri: riferimento Coromon

Riferimento indicato da Davide: *Coromon* (TRAGsoft, 2022). Pixel art in stile Game Boy Advance rimodernata: colori vivaci, contorni forti, molte animazioni. I mostri da 64×64 previsti dal design sono la misura tipica dei mostri in battaglia dei giochi di quell'epoca, quindi lo stile si sposa con le regole che ci sono già.

Davide ha indicato anche *Batomon Showdown* (berrymint, 2026), autobattler di creature. Cosa si vede dagli screenshot e cosa ne prendiamo:

- **Contorno scuro forte attorno a ogni creatura:** la stacca da qualunque sfondo. Per noi è anche ciò che terrà leggibili i mostri in mezzo all'orda.
- **Colori pieni e saturi, ombre semplici:** due o tre toni per colore più un punto di luce, niente sfumature morbide.
- **Creature costruite su un animale riconoscibile più il loro elemento:** lupo, serpente, fenice, grifone, squalo, ape, falena, fungo. Ogni creatura si legge dalla sagoma.
- **Sfondi semplici e chiari, con fogliame scuro in primo piano a fare da cornice:** lo sfondo non compete con le creature.
- **Numeri del danno in un carattere pixel grosso, colorato e contornato.**

Differenza: Batomon è in vista laterale, il nostro design in 3/4 con camera in diagonale. Si prende lo stile del disegno, non l'inquadratura. Le creature sembrano più piccole di 64 px, ma dagli screenshot non si può misurare con certezza.

### Orda: horror

Deciso da Davide il 2026-12-01: **l'orda ha sprite suoi, disegnati a parte**, non gli sprite dei mostri passati in uno shader. Ogni creatura del roster ha quindi due versioni: carina (squadra) e corrotta (orda ed élite). Conseguenze:

- Il lavoro sulle immagini dei mostri raddoppia: per ogni mostro si generano anche le pose della versione corrotta, con le stesse regole di dimensione, palette, luce e contorno.
- La versione corrotta deve restare riconoscibile come la stessa creatura (stessa sagoma di base), così gli élite si leggono e il patto ha senso.
- Le versioni corrotte vanno generate senza sangue anche loro (vedi sotto): l'horror sta nella forma (deformità, marcio, ossa, crepe), il sangue negli effetti. Fin dove Midjourney accetta l'anatomia deformata va provato con i primi concept.

Sangue e gore: **gli sprite generati restano senza sangue; sangue, schizzi e pezzi sono effetti in codice** (particelle e shader), perché le regole di Midjourney vietano il gore, e nella loro definizione rientrano sangue, corpi mutilati e arti staccati ([linee guida della community](https://docs.midjourney.com/docs/community-guidelines)).

### Sfondi: cupi

Deciso da Davide il 2026-12-01: sfondi cupi, l'orrore ha già vinto. A differenza di Batomon, che ha sfondi chiari, da Batomon si prende solo l'idea di sfondi semplici che non competono con le creature.

Leggibilità: i mostri carini, saturi e con il contorno forte risaltano bene sul fondo scuro. L'orda invece rischia di confondersi con lo sfondo: le versioni corrotte devono staccarsi dal terreno per valore (più chiare, per esempio carne pallida e ossa) o per un dettaglio acceso (occhi, ferite). Da provare in gioco con il controllo line-up.

### Interfaccia: principi di Persona 3

Si prendono i principi, non l'aspetto: blu freddo con il bianco, linee tagliate in diagonale, testo grande e netto. Il Focus (il tempo che si ferma) è il momento in cui lo stile dell'interfaccia si vede di più.

Conflitto aperto: il blu è anche il colore del tipo Acqua, e oggi il Focus mette un velo blu sullo schermo. Due soluzioni possibili: interfaccia blu con i tipi sempre dentro riquadri bianchi o scuri, oppure Focus di un altro colore e blu solo nei menu.

### Somiglianze

Con uno stile vicino a Coromon il rischio "sembra un Pokémon" cresce: il controllo somiglianze della pipeline (`DESIGN.md`) diventa ancora più importante, e vale anche per i mostri di Coromon.

## Domande aperte

- [ ] Aggiornare `DESIGN.md` ("Orda, élite e patto" e pipeline): oggi dice che l'orda è fatta degli sprite dei mostri passati in uno shader, senza arte nuova.
- [ ] La proposta del mondo (corruzione, legame, élite che tornano carini) va bene?
- [ ] Le 2 forme generiche da sciame previste dal design: restano, e anche loro horror?
- [ ] Nomi e concetti dei 6 mostri: senza folklore vanno ripensati? E la pipeline, che oggi dice di partire "da una creatura del folklore o da un animale reale", diventa "da un animale reale"? Entrambe toccano `DESIGN.md`.
- [ ] Legionbound, indicato prima come riferimento per il campo: resta, accanto a Coromon?
- [ ] Chi è il domatore: volto e nome, o figura anonima?
- [ ] Nome del gioco.
- [ ] Blu dell'interfaccia contro blu del tipo Acqua.
- [ ] Steam: il questionario sui contenuti ha una sezione sui contenuti maturi, violenza compresa. Da compilare con attenzione quando si prepara la pagina ([documentazione Steamworks](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)).
