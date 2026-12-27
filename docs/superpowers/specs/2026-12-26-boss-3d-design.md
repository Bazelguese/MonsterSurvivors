# Il boss in 3D, "L'ultimo domatore": progetto

**Stato: approvato da Davide il 2026-12-26** ("Approvo, parti dal corpo"), dopo l'aspetto, piaciuto davanti alla tavola ("Incredibile bravissimo"). Immagini: `docs/bozze/boss_3d/tavola.jpg` e `nel_duello.jpg`.

## Perché
Davide vuole un boss di fine livello "più inquietante, sempre nello stesso stile del domatore", **"al posto di tutti"**: uno solo invece di Rampasso, Lombrico, Squalo e Sfinge. Le otto immagini che ha mandato sono riferimenti di atmosfera: niente viene copiato da quei mostri.

## Chi è
Un boss solo e questo aspetto li ha decisi Davide; il resto l'ha proposto Claude e lui l'ha approvato col documento. Il nome resta provvisorio.

- Un domatore di prima, preso dalla corruzione: mantello e sciarpa ocra marciti, i due anelli del legame spezzati dietro la testa. Il gioco non lo spiega a parole: lo si capisce guardandolo.
- Cammina su quattro braccia. Due braccia piccole da persona tengono la gabbia, cioè le sue costole.
- **Nella gabbia c'è una massa di buio viola, senza forma, con sette occhi rossi: uguale in ogni partita** (cambiato da Davide il 2026-12-26, mentre si costruiva B1: "per l'interno metti qualcosa di generico, non c'è bisogno che fai il modello 3d"). Prima ci doveva stare una creatura diversa a ogni partita. Il boss sorteggiato resta quello di oggi nei numeri: elementi, debolezze, attacchi, attacco speciale, mossa della linea e regola.
- **Dove questo documento parla ancora della "creatura nella gabbia", vale la massa.**

### Decisioni di Davide del 2026-12-26, prima di B3
1. **Ci potranno essere altri boss** ("Potrebbero esserci anche altri boss, mica solo questo"): corpo e nome sono un dato del boss, mai dati per scontati nel codice. Sulla targa c'è il nome di chi è; niente riga sotto (i due elementi ci sono già).
2. **Finché c'è solo lui, è sempre lui** ("Sempre lui, per ora"): Rampasso, Lombrico, Squalo e Sfinge restano come numeri. Un boss nuovo in 3D prenderà uno di quei quattro posti, col suo corpo e il suo nome.
3. **Le roccaforti: "Lui resta un mistero".** Sagoma nera e "???" finché non cade la seconda; la prima svela un elemento, la seconda chi è (nome e ritratto), l'altro elemento e le debolezze, la terza regola e attacchi.
4. **La vittoria: "Esce e svanisce".** La massa scivola fuori dalla gabbia e si disfa in polvere viola; i suoi occhi si spengono uno a uno, per ultimi quelli del volto. Resta il corpo vuoto.

## I momenti

| Momento | Cosa si vede |
|---|---|
| Aspetta | Respira, dondola sulle braccia, le mani piccole accarezzano la gabbia. Ogni tanto la testa scatta di lato. |
| Minaccia, sceglie il bersaglio | Una mano piccola indica chi colpirà, col gesto del domatore. |
| Colpo da vicino | Si sporge e una mano enorme cala: schiaccia, spazza o si chiude come una mascella, secondo l'attacco. Su chi sta più indietro la mano batte a terra e il colpo corre fino a lui. |
| Colpo da lontano | Indica, la creatura nella gabbia si accende e il colpo parte da lì. |
| Allarme | Corre sulle quattro mani verso il bersaglio e resta sospeso sopra, col volto vicino. |
| Colpito | Si piega, le costole sbattono. |
| A terra | Le braccia cedono, **la gabbia si spalanca**, la creatura si affaccia. Quando si rialza si richiude di colpo. |
| Metà vita | **La faccia si apre in due** e resta aperta fino alla fine: sotto ci sono i denti. |
| Vinto | Le braccia si spezzano una alla volta, la gabbia resta aperta, la massa scivola fuori e si disfa, gli occhi si spengono uno a uno. |
| Nella tana | Lo stesso corpo, alto 9. Se il bersaglio è lontano ci corre sopra sulle quattro mani, e cala. Resta piantata sempre **"la mano"**. |

## Regole che restano e regole che cambiano
**Restano:** sorteggio dal codice, vita, danni, tempi degli anelli, Squilibrio, vene, tacche, temi delle regole. **Nessun numero del duello o della tana cambia**, quindi le misure d'equilibrio valgono ancora. Gli attacchi tengono nome, elemento e disegno sul bersaglio.

**Cambiano, con l'ok di Davide su questo documento:**
1. *Niente viola addosso al boss.* Oggi ogni nemico è una sagoma viola con gli occhi rossi. Lui ha i suoi colori (osso, stoffa, ocra); viola resta la creatura nella gabbia. Gli occhi restano sempre rossi, i suoi e quelli della creatura.
2. *Gli occhi della creatura si spengono quando si vince*: è l'eccezione già decisa per l'élite che si purifica (2026-12-04), estesa a lei.
3. *Tre attacchi cambiano nome*, perché parlano di un corpo che non c'è più: Zampata → Manata, Pinnata → Risacca, Colpo d'ala → Manrovescio. Numeri uguali.
4. *Nella tana i quattro non hanno più quattro modi di muoversi* (scavare, piombare, saltare, zampa): corre sul bersaglio e colpisce sempre con la mano. Era solo disegno (controllato nel codice); dove e quando colpisce non cambia.
5. *Le roccaforti* svelano sempre elemento, poi nome e debolezze, poi regola e attacchi, e fino alla seconda il ritratto è una sagoma nera (vedi sopra).

## Cosa non si fa
- Non si toccano i mostri della squadra, l'orda e gli élite: restano sprite.
- Nessun attacco, regola o fase nuova.
- Niente sangue o viscere: paura da sagoma, volto e movimento.
- Gli sprite dei quattro boss non si cancellano finché Davide non ha giudicato la partita intera.

## Come si costruisce (approcci)
1. **Un modello 3D vero, nel duello e nella tana. Proposto.** È la strada del domatore, già riuscita: il forno scrive modello, tessuto, ossa e movimenti. Costa di più all'inizio, ma ogni inquadratura del duello funziona e la mano può andare davvero sul bersaglio.
2. Fotografare il modello e usarne le immagini come sprite. Cambierebbe poco codice, ma da vicino sarebbe piatto e la camera che gli gira attorno lo tradirebbe: si perderebbe proprio quello che è piaciuto.
3. 3D nel duello, sprite nella tana. Si vedrebbero due boss diversi a un minuto di distanza.

## Com'è fatto
- **Forno:** `tools/boss_model.py`, con gli attrezzi di `model_core.py`; parte dalla bozza `docs/bozze/boss_3d/boss.py`. Scrive `art/boss/`: un corpo con la massa nella gabbia, un tessuto, i movimenti. Al massimo **5000 triangoli** in tutto (la bozza ne ha 7000, il domatore 2500): le mani da vicino contano, il dietro meno.
- **Ossa:** bacino, schiena, collo, testa, due metà del volto, costole a gruppi per lato, quattro braccia (spalla, gomito, polso, dita), due braccia piccole, stoffa, creatura.
- **Le mani vanno dove serve.** I movimenti fatti nel forno danno il carattere; la mano che colpisce viene portata sul punto vero da un conto sulle ossa del braccio (due ossa, si allungano al massimo di un quarto), e le altre restano piantate a terra mentre il corpo si muove.
- **Fin dove arriva** (misurato sulla bozza). *Nella tana*, alto 9, le braccia davanti arrivano a circa 10-11 unità dal centro del corpo: bastano per la spazzata, non per la zampata più lontana (13) né per le mosse della linea di Lombrico, Squalo e Sfinge (da 13 a 29). Lì si sposta tutto il corpo, come già fanno i tre boss di oggi, e alla fine la mano da colpire resta ben in vista. *Nel duello* arriva a 7-8 unità, i bersagli stanno fra 7 e 11: si sporge da dove si ferma oggi, senza avvicinarsi di più, così le inquadrature e l'allarme restano quelli approvati.
- **Il colpo in volo resta.** Oggi ogni colpo del boss è una luce che vola verso il bersaglio, e tutti gli interventi dei mostri la piegano, la fermano o la indeboliscono. Quella luce ora parte dalla mano che cala (o dalla gabbia, per i colpi da lontano). Se un mostro ferma il colpo, la mano rimbalza indietro.
- **Il corpo è una scena sola**, `BossModel`, usata da duello e tana come `TamerModel` è usato da partita e duello. Va col tempo di chi la usa, mai con quello del motore.
- **Nel duello** è una `DuelFigure`, sul modello di `DuelTamer`: il riquadro resta come misura per inquadrature, anelli e scritte e non si disegna. Chi oggi legge gli occhi o il contorno dallo sprite (`eyes_point`, `eyes_boxes`, `eyes_seen`, `body_box`) li chiede alla figura. Lo shader accetta gli stessi comandi di oggi: lampo, scioglimento, occhi accesi, luci degli effetti, bordo della luna.
- **Nella tana** `ZonesGiantView` muove il corpo al posto di sprite, zampa e braccio. Le fasi e il punto colpito li dice sempre `ZonesGiant`, che non si tocca. Il disegno della mossa della linea della Sfinge oggi sta fra i dati di come si muove nella tana (`line_sheet` di `BossLairData`): va conservato.
- **Suoni:** quelli di oggi. Suoni suoi (ossa, respiro) si decidono dopo averlo visto muoversi.

## Rischi
- **La telecamera.** Ha gambe sottili e larghe: una può finire davanti alla gabbia o al menu. Le inquadrature del duello vanno riguardate tutte, con 2, 3 e 4 mostri.
- **Gli occhi sotto il menu.** Le prove li tengono scoperti in ogni momento: valgono anche per lui.
- **La tana dall'alto.** Lì la camera guarda in giù e l'orda è fitta: contano mani e gomiti, non il volto. Se da lassù non si legge, si allargano le mani.
- **Gli fps**: si misurano sul PC di Davide, nel duello e nella tana con l'orda.

## Passi
Uno alla volta; dopo ognuno Davide guarda e decide.

- **B1, il corpo.** Modello alleggerito, ossa, la massa nella gabbia, vetrina accanto al domatore dove girargli attorno. Il gioco non cambia.
- **B2, si muove.** Tutti i momenti della tabella nella vetrina, con un video. *Fatto e approvato il 2026-12-26 ("Movimenti ok, prepara B3").*
- **B3, nel duello.** Entra al posto dei quattro: attesa, colpito, a terra, metà vita, vittoria, targa e ritratti. *Fatto e approvato il 2026-12-26 ("Duello ok, fai B4").*
- **B4, attacca.** I gesti dei suoi attacchi, allarme, attacco speciale, regole delle creature. *Fatto il 2026-12-26; rifatto lo stesso giorno su richiesta di Davide: i colpi da vicino li fa il modello, senza disegni, e c'è la presa. Terza versione, chiesta il 2026-12-26: presa senza compenetrazioni, spazzata su tutti, quattro pugni a caso. Da giudicare.*
- **B5, nella tana.** Il gigante. *Fatto il 2026-12-26 (piano e scelte in `docs/superpowers/plans/2026-12-26-boss-3d-b5-tana.md`); B4 approvato lo stesso giorno ("Attacchi ok, fai B5"); B5 il 2026-12-27 ("Molto bello").*
- **B6, prova generale.** Frasi delle roccaforti, partite automatiche intere con tutte e quattro le creature, arena compresa (lì nella gabbia c'è sempre Rampasso). Poi, col suo ok, si tolgono gli sprite vecchi e si aggiorna `docs/DESIGN.md`. *Fatta il 2026-12-27: frasi, partite intere, misure e `docs/DESIGN.md`. Gli sprite tolti lo stesso giorno, col suo "Sì, togli il vecchio boss".*

**B3, B4 e B5 arrivano insieme nel gioco vero**: da B5 il corpo è acceso (`BossData.bodies`) nella brughiera, nell'arena e nel duello di prova. *(Dal 2026-12-27 le creature non ci sono più, e nemmeno `bodies` e `--sprites`.)*

## Quando è riuscito
- Davide lo guarda muoversi e fa paura come nella tavola.
- Da ogni inquadratura si capisce chi sta per essere colpito e da quale mano.
- Le prove del duello e della tana passano con tutte e quattro, e `test_duel_balance` dà gli stessi risultati di prima.
- 60 fps sul PC di Davide.
