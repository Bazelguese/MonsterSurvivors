# Monster Survivors — Ambientazione e stile

Dec 1, 2026 · @Davide

Serve come guida per lo style bible e per i prompt delle immagini, non è una storia: storia e dialoghi restano fuori dal prototipo (vedi `DESIGN.md`). Regole e numeri del gioco restano in `DESIGN.md`; qui non cambia nessuna meccanica.

## L'idea: mostri carini, orda horror

Deciso da Davide il 2026-12-01. I mostri della squadra sono creature carine e colorate. L'orda è fatta delle stesse creature, ma corrotte: viola, deformate, sanguinanti. Il contrasto tra i due è l'identità del gioco.

Il design lo prevede già in parte: l'orda è fatta dei mostri del roster in versione "corrotta" (vedi `DESIGN.md`, "Orda, élite e patto"). Qui la corruzione diventa horror.

Niente folklore: le creature non vengono da leggende (scelta di Davide). Il roster attuale ha ancora nomi presi dal folklore, che in `DESIGN.md` sono già segnati come segnaposto.

## Il mondo in breve (proposta, da confermare)

- **La corruzione.** Una forza che trasforma le creature in cose sbagliate: carne, deformità, sangue.
- **Il legame.** Il domatore lega a sé alcune creature, e il legame le tiene come sono: carine, colorate, sé stesse.
- **L'orda.** Creature senza legame, prese dalla corruzione.
- **Gli élite.** Creature corrotte in cui si riconosce ancora quella di prima. Il patto di reclutamento la riporta indietro: un élite reclutato torna carino. Il costo del patto (HP, una scelta di livello, forza) è quello che il domatore paga per strapparla alla corruzione.
- **Il domatore.** Chi sia (volto e nome, o figura anonima) è ancora aperto.

## Gli elementi

Deciso da Davide il 2026-12-01: 8 elementi, con debolezze, resistenze e reazioni descritte in `DESIGN.md`, sezione "Elementi, debolezze e reazioni". Qui solo l'aspetto.

**L'orda è viola** (deciso da Davide). Una creatura corrotta è viola con gli occhi rossi; di che elemento è lo dicono l'icona sopra di lei e l'ondata. *(Prima teneva anche un dettaglio del colore del suo elemento: tolto da Davide il 2026-12-03.)*

| Elemento | Colore | Squadra (carina) — proposta | Orda (corrotta) — proposta |
| --- | --- | --- | --- |
| Fuoco | Rosso | Brace, fiammelle | Carbonizzata, crepata, fumante |
| Acqua | Blu | Gocce, bolle | Annegata, gonfia |
| Terra | Ocra/marrone | Pietra, sabbia | Ossa scoperte, pietra spaccata |
| Natura | Verde | Foglie, germogli | Marcia, muffa, radici che escono dal corpo |
| Aria | Azzurrino | Piume, nuvolette, vortici | Piume strappate, ali bucate |
| Fulmine | Giallo | Scintille, pelo elettrico | Bruciature, scatti, scariche spente |
| Metallo | Grigio | Placche lucide, minerali | Ruggine, schegge, lamiera piegata |
| Corruzione | Rosa | Carina ma inquietante: occhi in più, macchie rosa | Masse rosa pulsanti |

La Corruzione può essere anche di un alleato. Attenzione: il rosa della Corruzione è vicino al viola dell'orda, quindi un alleato di Corruzione deve avere un rosa acceso e il contorno colorato degli alleati.

## Stile visivo

**Style bible (bozza del 2026-12-04, da approvare da Davide):** le regole comuni ai 24 disegni delle 8 linee, dove gli sprite di oggi le rompono, i 24 prompt nuovi per Midjourney e la prova di coerenza per il gate della fase 3 sono in `STYLE_BIBLE.md`.

### Mostri: riferimento Coromon

Riferimento indicato da Davide: *Coromon* (TRAGsoft, 2022). Pixel art in stile Game Boy Advance rimodernata: colori vivaci, contorni forti, molte animazioni. I mostri da 64×64 previsti dal design sono la misura tipica dei mostri in battaglia dei giochi di quell'epoca, quindi lo stile si sposa con le regole che ci sono già.

Davide ha indicato anche *Batomon Showdown* (berrymint, 2026), autobattler di creature. Cosa si vede dagli screenshot e cosa ne prendiamo:

- **Contorno scuro forte attorno a ogni creatura:** la stacca da qualunque sfondo. Per noi è anche ciò che terrà leggibili i mostri in mezzo all'orda.
- **Colori pieni e saturi, ombre semplici:** due o tre toni per colore più un punto di luce, niente sfumature morbide.
- **Creature costruite su un animale riconoscibile più il loro elemento:** lupo, serpente, fenice, grifone, squalo, ape, falena, fungo. Ogni creatura si legge dalla sagoma.
- **Più mostro che animale** (deciso da Davide il 2026-12-01): l'animale è il punto di partenza, non il risultato. Ogni creatura ha qualcosa che un animale vero non ha (per esempio la talpa col corpo di geode), e resta carina. Vedi `LINEE_EVOLUTIVE.md`.
- **Sfondi semplici e chiari, con fogliame scuro in primo piano a fare da cornice:** lo sfondo non compete con le creature.
- **Numeri del danno in un carattere pixel grosso, colorato e contornato.**

Differenza: Batomon è in vista laterale, il nostro design in 3/4 con camera in diagonale. Si prende lo stile del disegno, non l'inquadratura. Le creature sembrano più piccole di 64 px, ma dagli screenshot non si può misurare con certezza.

### Orda: horror

Deciso da Davide il 2026-12-02: **le versioni corrotte le fa uno shader** sugli sprite dei mostri, non immagini disegnate a parte (prima, il 2026-12-01, si era deciso il contrario). Conseguenze:

- Non si generano immagini per i nemici: le immagini sono solo dei mostri carini.
- La versione corrotta è riconoscibile per forza come la stessa creatura (è la stessa immagine), così gli élite si leggono e il patto ha senso.
- Lo shader rende la creatura viola e **ne copre le fattezze** (deciso da Davide il 2026-12-02): resta la sagoma, faccia, occhi e colori sono coperti dalla corruzione. *(Il 2026-12-02 restava anche un dettaglio del colore dell'elemento: tolto da Davide il 2026-12-03, vedi sotto.)* Le idee "per la versione corrotta" scritte linea per linea in `LINEE_EVOLUTIVE.md` restano spunti per gli effetti.
- **Solo viola e occhi rossi** (deciso da Davide il 2026-12-03): sui nemici non resta nessun colore dell'elemento. La creatura è una sagoma viola, coperta da un velo uniforme che si muove piano dentro (una macchia più scura che scivola e vene lilla che pulsano, senza mai scoprire il mostro), con un bordo lilla che prende luce. L'elemento del nemico si riconosce dall'icona sopra di lui e dall'ondata. Scelta fra cinque prove (A, B, C, D, E): è la E.
- **Gli occhi dei nemici sono SEMPRE rossi** (deciso da Davide il 2026-12-03): in tutti gli stadi, anche élite e boss; nessuna opzione li spegne o ne cambia il colore. Gli occhi di ogni sprite sono segnati a mano in `data/config/eyes.tres`. Unica eccezione (Davide, 2026-12-04): si spengono mentre un élite si purifica col patto e torna alleato.
- **L'orda usa tutti e tre gli stadi** di ogni linea (deciso da Davide il 2026-12-02). *Precisato il 2026-12-03: l'orda normale usa gli stadi 1 e 2, e andando avanti nella run cresce la parte di stadio 2; lo stadio 3 resta per élite e boss.*
- Gli sprite corrotti delle prime prove (furetto, medusa, talpa) sono usciti dal gioco il 2026-12-03, quando lo shader è entrato nell'orda; i file restano in `art/sprites/`.

Sangue e gore: **gli sprite generati restano senza sangue; sangue, schizzi e pezzi sono effetti in codice** (particelle e shader), perché le regole di Midjourney vietano il gore, e nella loro definizione rientrano sangue, corpi mutilati e arti staccati ([linee guida della community](https://docs.midjourney.com/docs/community-guidelines)).

### Sfondi: cupi

Deciso da Davide il 2026-12-01: sfondi cupi, l'orrore ha già vinto. A differenza di Batomon, che ha sfondi chiari, da Batomon si prende solo l'idea di sfondi semplici che non competono con le creature.

Leggibilità: i mostri carini, saturi e con il contorno forte risaltano bene sul fondo scuro, ed è quello che conta. Deciso da Davide: **va bene che l'orda viola si confonda con lo sfondo**, l'importante è che i mostri della squadra si vedano sempre.

### Interfaccia: principi di Persona 3

Si prendono i principi, non l'aspetto: blu freddo con il bianco, linee tagliate in diagonale, testo grande e netto. Il Focus (il tempo che si ferma) è il momento in cui lo stile dell'interfaccia si vede di più.

Conflitto aperto: il blu è anche il colore del tipo Acqua, e oggi il Focus mette un velo blu sullo schermo. Due soluzioni possibili: interfaccia blu con i tipi sempre dentro riquadri bianchi o scuri, oppure Focus di un altro colore e blu solo nei menu.

### Somiglianze

Con uno stile vicino a Coromon il rischio "sembra un Pokémon" cresce: il controllo somiglianze della pipeline (`DESIGN.md`) diventa ancora più importante, e vale anche per i mostri di Coromon.

## Prove con Midjourney (2026-12-01)

Prime prove di Davide: furetto (Fuoco), talpa (Terra), medusa (Acqua), con versioni carine, corrotte ed evolute. Le creature sono prove di stile, non ancora parte del roster.

**Riferimento di stile:** il **furetto evoluto** (scelto da Davide). Il suo link Midjourney va messo in fondo a ogni prompt con `--sref`, così tutte le creature sembrano della stessa mano. Il file è `art/concept/furetto_evoluto.png`; per `--sref` serve il suo link su Midjourney (o il file caricato su Midjourney).

**Concept salvati:** gli originali delle prove (2048×2048) sono in `art/concept/`: furetto, talpa, medusa, furetto corrotto, medusa corrotta, talpa corrotta, furetto evoluto, medusa evoluta, talpa evoluta. La cartella ha un file `.gdignore`, così Godot non la importa.

**Prova a 64 px:** le immagini ridotte a 64 px senza smussare e messe su un fondo scuro. *(Superata il 2026-12-01: gli sprite ora sono a 256 px, lisci e coi colori originali; vedi "Sprite e palette".)*

- Dopo la riduzione immagini fatte in modo diverso (pixel grossi o disegno liscio) diventano coerenti tra loro.
- A grandezza reale occhi, crepe e piccoli dettagli spariscono: contano solo sagoma e colore.
- I carini saturi e i corrotti pallidi si distinguono subito; i corrotti pallidi si staccano bene dal fondo scuro.
- Il contorno scuro si perde sul fondo scuro: per gli alleati serve il contorno colorato aggiunto dal gioco, già previsto dal design.
- Ritagliando lo sfondo restano pixel chiari sul bordo e le ombre disegnate: lo script di post-processing dovrà toglierli.

**Lezioni per i prompt:**

1. **Niente ombre:** aggiungere `shadow` al `--no`. Le ombre le fa il gioco.
2. **Stessa direzione per tutti:** `three-quarter front view facing left` (il design vuole una sola direzione, specchiata). Le prime prove uscivano metà di profilo e metà di tre quarti.
3. **Versione corrotta: mettere all'inizio del prompt il link della versione carina.** Senza, la sagoma cambia: il furetto corrotto è diventato una lucertola tozza.
4. **Creature che volano o fluttuano:** scrivere `floating in the air, no legs`. Alla medusa corrotta sono venute le gambe.
5. **Evoluzioni: nominare i tratti della forma base da tenere** (muso, artigli, coda). La talpa evoluta ha perso muso, naso e artigli ed è diventata un mucchio di rocce; il furetto evoluto, che ha tenuto colore e coda di fuoco, è riuscito meglio.
6. **Parole che portano verso Pokémon esistenti:** "tentacoli a mantello" ha prodotto una medusa simile a Jellicent. Mai nomi di giochi nel prompt. Controllare ogni risultato con il controllo somiglianze.
7. **Horror delle corrotte:** bocche aperte, denti, troppi occhi, arti storti funzionano meglio dell'aria triste (la talpa corrotta coi denti è la più riuscita, la medusa corrotta fa più tristezza che paura). Niente parole sul sangue: Midjourney le blocca e il sangue lo fanno gli effetti.
8. **Fedeltà al prompt** (dai prompt salvati nei PNG delle prime prove): niente `--chaos` e personalizzazione (`--profile`) spenta, prompt corti con la creatura all'inizio, evoluzioni e corrotte fatte dopo la forma base e con lei come immagine di riferimento. Dettagli in `LINEE_EVOLUTIVE.md`, "Prima di generare".

**Struttura del prompt che ha funzionato** (da adattare a ogni creatura):

```text
[creatura e tratti principali], [posa], pixel art monster sprite, modern GBA-era creature design, thick dark outline, flat saturated colors, simple 3-tone shading, light from top left, three-quarter front view facing left, full body, single creature, centered, plain flat light grey background --ar 1:1 --no text, scenery, multiple creatures, shadow --sref [link del furetto evoluto]
```

Per le corrotte: `[link della versione carina] eerie corrupted [creatura], same [sagoma] but ...`, e `muted purple and violet tones with one small [colore dell'elemento] accent` al posto di `flat saturated colors` (l'orda è viola: le prime prove con colori pallidi sono precedenti a questa decisione).

Queste erano prove di stile. Dal 2026-12-02 le evoluzioni sono nel design (`DESIGN.md`, "I mostri").

**Linee evolutive:** la proposta delle 8 linee a 3 stadi (una per elemento), con i prompt pronti, è in `LINEE_EVOLUTIVE.md`. Linee provate: il lemure (Fulmine), concept in `art/concept/lemure_1.png`, `lemure_2.png`, `lemure_3.png`; la talpa-geode (Terra), in `art/concept/talpa_geode_1.png`, `talpa_geode_2.png`, `talpa_geode_3.png`; la medusa-ciclope (Acqua), in `art/concept/medusa_ciclope_1.png`, `medusa_ciclope_2.png`, `medusa_ciclope_3.png`; la lumaca-felce (Natura), in `art/concept/lumaca_felce_1.png`, `lumaca_felce_2.png`, `lumaca_felce_3.png`; la tartaruga cyborg (Metallo), in `art/concept/tartaruga_cyborg_1.png`, `tartaruga_cyborg_2.png`, `tartaruga_cyborg_3.png`; il colibrì-vortice (Aria), in `art/concept/colibri_vortice_1.png`, `colibri_vortice_2.png`, `colibri_vortice_3.png`; il furetto mascherato (Fuoco), in `art/concept/furetto_mascherato_1.png`, `furetto_mascherato_2.png`, `furetto_mascherato_3.png`; il tasso degli occhi (Corruzione), in `art/concept/tasso_occhi_1.png`, `tasso_occhi_2.png`, `tasso_occhi_3.png`; la falena (Corruzione / Fuoco), in `art/concept/falena_1.png`, `falena_2.png`, `falena_3.png`; la sfinge (Terra / Aria), in `art/concept/sfinge_1.png`, `sfinge_2.png`, `sfinge_3.png`; il barracuda-railgun (Acqua / Fulmine), in `art/concept/barracuda_1.png`, `barracuda_2.png`, `barracuda_3.png`; lo scarabeo cacciaincendi (Fuoco / Metallo), in `art/concept/scarabeo_1.png`, `scarabeo_2.png`, `scarabeo_3.png`; il coniglio dalla maschera (Natura / Corruzione), in `art/concept/coniglio_1.png`, `coniglio_2.png`, `coniglio_3.png`; il leone dente di leone (Aria / Natura), in `art/concept/leone_1.png`, `leone_2.png`, `leone_3.png`; il lombrico-folgorite (Fulmine / Terra), in `art/concept/lombrico_1.png`, `lombrico_2.png`, `lombrico_3.png`; lo squalo martello-incudine (Metallo / Acqua), in `art/concept/squalo_1.png`, `squalo_2.png`, `squalo_3.png`.

## Sprite e palette (2026-12-01)

Anticipati dalla fase 3 con l'ok di Davide; gli sprite sono nel gioco come segnaposto (vedi `DESIGN.md`, decisioni della fase 2).

- **Decisione del 2026-12-01 (Davide): niente più palette né 64 px per gli sprite.** Riportare i colori alla palette li cambiava (lilla in viola orda, rosa in rosa Corruzione, grigio chiaro in scuro) e ridurre a 64 px cancellava occhi e dettagli, mentre a 1920×1080 un mostro è alto circa 128 px sullo schermo. Gli sprite ora sono a 256 px, lisci, coi colori di Midjourney; la coerenza la tengono prompt e `--sref`.
- **Palette (approvata da Davide il 2026-12-01; ora solo riferimento per i colori degli elementi):** `art/palette.hex`, 32 colori: 3 toni (scuro, medio, chiaro) per ognuno degli 8 elementi, 3 per l'orda viola, 5 neutri (contorno quasi nero, bianco, crema, marrone scuro, blu notte). Immagine: `art/sprites/_palette.png`. Il rosso scuro del Fuoco è cremisi, così le ombre dei mostri di Fuoco non finiscono sul rosa della Corruzione.
- **Script:** `tools/sprite_pipeline.py` trasforma i concept di `art/concept/` negli sprite da 256 px di `art/sprites/` (toglie sfondo, ombre, buchi di sfondo e pezzetti staccati e rifinisce il bordo sull'immagine grande; non tocca i colori), più un'anteprima (`_anteprima.png`) su fondo scuro, a 256 px e alla grandezza che lo sprite ha sullo schermo a 1080p, e `_linee.png` con i tre stadi di ogni linea evolutiva alla loro grandezza (70%, 100%, 140%). Lo lancia Claude; Davide aggiunge i concept nella cartella e chiede di rigenerare.
- **Limiti noti:** lo script funziona con sfondi chiari e uniformi, come chiedono i prompt; le scintille staccate dal corpo spariscono; le pose (riposo, lancio, colpito) vanno ancora generate a parte. Le versioni corrotte attuali non sono viola perché generate prima della decisione.
- **Sprite fatti:** furetto, talpa, medusa (carini), le loro versioni corrotte ed evolute; i 3 stadi di lemure, talpa-geode, medusa-ciclope lumaca-felce, tartaruga cyborg, colibrì-vortice, furetto mascherato, tasso degli occhi, falena, sfinge, barracuda, scarabeo, coniglio, leone, lombrico e squalo (`LINEE_EVOLUTIVE.md`): 57 in tutto. Lo script toglie anche i buchi di sfondo rimasti dentro le creature; le eccezioni di singole immagini (stadio 3 del leone, cresta del lemure 2) sono in `tools/sprite_retouch.json`. I colori sono quelli di Midjourney: i ritocchi di colore fatti dallo script sono stati annullati da Davide il 2026-12-02, si valutano più avanti.
- **Direzione:** nel gioco gli sprite si specchiano per guardare verso dove vanno. La regola dei prompt è "guarda a sinistra"; uno sprite che guarda a destra (le tre talpe, generate prima della regola) ha `sprite_faces_right` acceso nei suoi dati.

## Domande aperte

- [ ] Aggiornare `DESIGN.md` ("Orda, élite e patto" e pipeline): oggi dice che l'orda è fatta degli sprite dei mostri passati in uno shader, senza arte nuova.
- [ ] La proposta del mondo (corruzione, legame, élite che tornano carini) va bene?
- [ ] Le 2 forme generiche da sciame previste dal design: restano, e anche loro horror?
- [ ] Nomi e concetti dei 6 mostri: senza folklore vanno ripensati? *(2026-12-02: il roster diventa quello delle 8 linee evolutive, vedi `DESIGN.md`; i nomi si decidono con le schede in `MOSTRI.md`.)* E la pipeline, che oggi dice di partire "da una creatura del folklore o da un animale reale", diventa "da un animale reale"? Entrambe toccano `DESIGN.md`.
- [ ] Legionbound, indicato prima come riferimento per il campo: resta, accanto a Coromon?
- [ ] Chi è il domatore: volto e nome, o figura anonima?
- [ ] Nome del gioco.
- [ ] Blu dell'interfaccia contro blu del tipo Acqua.
- [ ] Steam: il questionario sui contenuti ha una sezione sui contenuti maturi, violenza compresa. Da compilare con attenzione quando si prepara la pagina ([documentazione Steamworks](https://partner.steamgames.com/doc/gettingstarted/contentsurvey)).
