# Gli scheletri: i mostri si muovono davvero

*Progetto e piano a passi, 2026-12-26. **Da approvare da Davide.** Le richieste sono sue; quello che ha scelto Claude è segnato **(scelta mia)**. I numeri sono segnaposto.*

## 1. A cosa serve

Parole di Davide (2026-12-26): animare i mostri "quasi da dargli uno scheletro e non dei movimenti generici sull'intera immagine". Dopo la prova sul furetto (`scenes/tests/test_rig_furetto.tscn`): **"Fai il piano per tutti"**.

**È riuscito se** ogni mostro si muove come l'animale che è: la talpa pesa, la medusa pulsa, la lumaca striscia. Con le scritte coperte si capisce chi sta attaccando.

**Non deve succedere** che:

- un mostro si strappi o mostri un buco mentre si muove;
- il disegno cambi: da fermo deve restare quello di oggi, solo più nitido;
- il duello o la partita rallentino, o cambino i tempi dei colpi.

**Non cambia:** danni, tempi, tasti, equilibrio, effetti delle mosse. È tutto da vedere.

## 2. La decisione che viene prima: i disegni

**Uno scheletro vale per un disegno solo.** Se cambia la **forma**, taglio e ossa si rifanno. Se cambiano **solo i colori** no: basta risfornare. Quindi gran parte delle correzioni di `STYLE_BIBLE.md` (tartaruga e tasso troppo scuri, talpa 3 blu, lumaca 3 verde acido) si può fare anche dopo.

Davide: **"Controlla bene i disegni"** (2026-12-26). Guardati tutti e 24, ingranditi, e i loro originali:

- Sono quelli che il gioco usa davvero, e in `art/concept/` non ce ne sono di più nuovi. Nessuna PR aperta ne porta altri.
- **15 si tagliano bene, 6 vogliono attenzione, 3 conviene rifarli prima** (tavola qui sotto).
- **Gli originali sono molto più nitidi.** Misurano 2000 pixel; nel gioco sono ridotti a 256 e da vicino i bordi si impastano. Le ossa si tagliano dagli originali **(scelta mia)**: tagli più puliti, e nel duello il mostro si vede meglio di oggi.
- **Scavino e Drusore hanno quasi la stessa sagoma** (94%): stesso taglio, ossa una volta sola.
- **Gocciolo guarda a destra**, gli altri 23 a sinistra: il gioco lo sa già.
- A Ferruga, Elmuga e Ciottolo si vedono tre zampe: la quarta la disegna il forno, quando serve per camminare.

**I tre da rifare prima**, perché il problema è nella forma:

| Chi | Perché |
| --- | --- |
| **Spillino** | Il corpo è minuscolo: becco e coda riempiono il riquadro. Ha due ali, il design ne vuole quattro, e sono le ali che si devono muovere |
| **Tifoclo** | I nastri di vento passano davanti e dietro al corpo e alle ali: per separarli andrebbe ridisegnato quasi tutto |
| **Ampero** | Manca il contorno su circa un terzo del bordo; cresta e scintille si confondono con lo sfondo. Corpo piccolo sotto una coda enorme |

Li rifà Davide con Midjourney (i prompt sono già in `STYLE_BIBLE.md`, sezione 3), con calma: servono solo a SK3. Se non vuole rifarli si provano lo stesso, ma verranno peggio degli altri.

**Una domanda sul furetto.** Mascardo e Fioretto hanno il ciuffo di fuoco; Davide l'aveva deciso di pelo (`LINEE_EVOLUTIVE.md`). Consiglio di tenerlo di fuoco: è una delle parti che si muoverebbero meglio. Va deciso prima di SK2.

## 3. I 24 disegni, per tipo di scheletro

![I mostri divisi per tipo di scheletro](bozze/scheletri/famiglie.jpg)

Quattro scheletri di base. Chi sta nello stesso gruppo riusa i movimenti, con pesi e tempi suoi.

| Gruppo | Chi | Come si muove |
| --- | --- | --- |
| **Quattro zampe** (11) | Tutto il furetto, talpa 2 e 3, tutta la tartaruga, tasso 1 e 2, lemure 2 | Le zampe si alternano. Il furetto balza, la tartaruga trascina il peso, il tasso carica |
| **Sospesi** (5) | Tutto il colibrì, medusa 2 e 3 | Il colibrì batte le ali e punta il becco; la medusa si stringe e si allarga, i tentacoli seguono in ritardo |
| **Strisciano o saltellano** (4) | Tutta la lumaca, medusa 1 | Un'onda percorre il corpo e i piedini a foglia la seguono; le antenne arrivano dopo; la medusa piccola salta sulla ventosa |
| **Seduti o in piedi** (4) | Talpa 1, lemure 1 e 3, tasso 3 | Busto, braccia e coda. Ciottolo dondola sulle zampone, Voltino saltella sulla coda, Rampasso cammina su due zampe |

## 4. Cosa sa fare ogni mostro

Il duello ha già sei modi di giocare una mossa: ogni scheletro li deve avere tutti, più il resto.

| Momento | Cosa si vede |
| --- | --- |
| Fermo | Respira, sbatte gli occhi, la coda o i tentacoli si muovono |
| Si sposta | Cammina, corre, vola o striscia |
| Assalto, salto | Si carica, parte, **colpisce col corpo**: morso, artigli, becco, testata |
| Tiro, dal cielo | Si raccoglie e lancia dalla bocca, dal becco o dall'occhio; o guarda in alto e chiama il colpo |
| Posa, sostegno | Posa la trappola a terra; o si raddrizza e aiuta un compagno |
| Colpito, a terra, si rialza | Incassa, cede sulle zampe, si rimette su |
| Umori | Contento, spaventato, stanco, teso (oggi li fa l'immagine intera) |

La parte che colpisce è quella della linea **(scelta mia)**: maschera e denti per il furetto, occhio e tentacoli per la medusa, trivella e artigli per la talpa, felce per la lumaca, becco per il colibrì, coda per il lemure, mascella per la tartaruga, artigli e bocca per il tasso.

Le 90 mosse **non** avranno 90 animazioni: ognuna usa il gesto del suo modo di giocarsi, fatto dal corpo di chi la lancia. Una firma può averne uno suo, se guardandola serve **(scelta mia)**.

## 5. Le strade considerate

1. **Scheletro sul disegno di oggi. Proposta.** È la prova del furetto. Tiene i disegni, e ogni mostro può entrare da solo: chi non ha ancora le ossa resta com'è. Limite: restano di profilo, non si girano verso la camera.
2. **Mostri in 3D, come il domatore.** Si girerebbero davvero. Ma sono 24 modelli da fare da zero al posto dei disegni, e cambia l'aspetto del gioco: è un altro progetto. Se Davide lo vuole, va detto **prima** di cominciare, perché questo lavoro si butterebbe.
3. **Fotogrammi disegnati uno per uno.** Con le immagini generate è difficile tenere lo stesso mostro uguale da un fotogramma all'altro, e ogni movimento nuovo vorrebbe disegni nuovi.

## 6. I passi

Uno alla volta; dopo ognuno Davide guarda un video, prova e decide.

- **SK1, i tre difficili.** Scavino, Ciclomeda e Germolo nella scena di confronto, con quattro movimenti ciascuno. Servono a scoprire subito se il metodo regge dove il furetto non diceva niente: pixel grossi, cristalli rigidi, tentacoli, corpo che striscia. Il forno impara a lavorare da una ricetta per mostro. **Il gioco non cambia. Se qui non convince, ci si ferma.**
- **SK2, il furetto nel duello vero.** I suoi tre stadi, tutti i momenti della sezione 4 tranne gli umori. È il primo che entra nel gioco. Si prova col tasto B.
- **SK3, gli altri sette nel duello**, in tre volte: **a)** talpa, tartaruga, tasso; **b)** medusa e colibrì; **c)** lumaca e lemure.
- **SK4, gli umori e la prova generale del duello**, con 2, 3 e 4 mostri: gioia, paura, stanchezza, interventi.
- **SK5, il furetto nella partita.** Visto da lontano e in mezzo all'orda. **Qui si decide se vale la pena per gli altri**, guardando la differenza e gli fps.
- **SK6, gli altri sette nella partita**, solo se SK5 convince.

**Fuori dal piano:**

- **I boss.** Un'altra sessione ha proposto di sostituirli tutti con uno in 3D (PR 152, da approvare). Fare ora le loro ossa rischia di essere lavoro perso.
- **L'orda.** Sono centinaia di nemici disegnati in un colpo solo: uno scheletro a testa non è possibile. Si potrebbero dare loro pochi fotogrammi presi dagli scheletri. È un progetto a parte, dopo SK6 e dopo aver misurato.
- Gli élite (li disegna l'orda), le 8 linee a due elementi, i ritratti delle schermate.

## 7. Come è fatto, in breve

- **Una ricetta per disegno** nel forno (`tools/`): dove si taglia, dove stanno le ossa, quanto è pesante. Il forno scrive `art/rig/` e `data/rig/`; i movimenti stanno per gruppo. Per cambiare un movimento si cambia la ricetta.
- **Le parti nascoste** (interno della bocca, attacchi delle zampe, palpebre) le disegna il forno coi colori del mostro. Ogni taglio va guardato ingrandito.
- **Nel duello** la figura con le ossa è una `DuelFigure` come le altre. Il regista continua a chiedere le stesse cose (`strike`, `leap`, `cast`, `recoil`, `fall`...): risponde il corpo invece dell'immagine. Posti, camera e momento del colpo restano quelli.
- **Il collegamento è un dato** dello stadio del mostro; vuoto = come oggi. Un interruttore spegne tutte le ossa, per confrontare.
- **Nella partita** è più delicato: sopra ogni mostro ci sono altri strati che seguono il disegno (contorno, ardore, battito, fame, scavo, salvataggio, sagoma nel canyon, ombra). Vanno portati tutti sulle ossa: per questo viene dopo.

## 8. Rischi

- **I pixel grossi.** Una parte girata mostra i pixel storti. Sul furetto, che è liscio, non si nota. Lo dice SK1.
- **La fluidità.** Muovere le ossa di un mostro costa circa 0,05 millesimi di secondo a fotogramma, su questa macchina e senza schermo: per 4 mostri poco più dell'1% del tempo di un fotogramma. **Quanto costa disegnarli non è misurato**: serve il PC di Davide, a SK2 e a SK5.
- **Mostri misti.** Fra SK2 e SK3 nel duello alcuni avranno le ossa e altri no. Se dà fastidio, si tengono spente finché non ci sono tutti.
- **Altre sessioni sullo stesso codice.** Anche il boss in 3D tocca il duello. Qui si toccano solo le figure della squadra.

## 9. Quanto ci vuole

Il furetto, motore compreso, ha preso circa 20 minuti di lavoro mio. È un caso solo, e il più semplice. Stima larga: **15-30 minuti a disegno, quindi 6-12 ore di lavoro mio per il duello intero**, più i tuoi giudizi fra un passo e l'altro. Dopo SK1 la stima sarà migliore. I disegni da rifare non sono contati.

## 10. Come si controlla

- Per ogni disegno: da fermo ha la forma e i colori di oggi, solo più nitido; i piedi a terra non scivolano; niente zampe stirate, niente parti sotto terra; ogni movimento guardato fotogramma per fotogramma.
- Le prove del duello di oggi passano tutte, con le ossa accese e spente, e `test_duel_balance` dà gli stessi risultati.
- Il gate della fase 3 (i 24 disegni sembrano della stessa mano) resta com'è: le ossa non lo risolvono.
