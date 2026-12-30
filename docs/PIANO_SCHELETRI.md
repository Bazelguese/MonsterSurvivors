# Gli scheletri: i mostri si muovono davvero

*Progetto e piano a passi, 2026-12-26. **Approvato da Davide il 2026-12-26 per le 8 linee del gioco ("Parti dalle 8 linee").** Un passo alla volta: fatto SK1, corretto dopo il suo primo giudizio ("molto bello, ma ci sono zone vuote e squadrate"), SK2 ("Vai con SK2") SK3a ("Vai con SK3a"), SK3b ("Vai con SK3b") e SK3c ("Vai con SK3c"): le 8 linee sono complete nel duello; si aspetta il giudizio su SK3b e SK3c. Le richieste sono sue; quello che ha scelto Claude è segnato **(scelta mia)**. I numeri sono segnaposto.*

## 1. A cosa serve

Parole di Davide (2026-12-26): animare i mostri "quasi da dargli uno scheletro e non dei movimenti generici sull'intera immagine". Dopo la prova sul furetto (`scenes/tests/test_rig_furetto.tscn`): **"Fai il piano per tutti"**.

**È riuscito se** ogni mostro si muove come l'animale che è: la talpa pesa, la medusa pulsa, la lumaca striscia. Con le scritte coperte si capisce chi sta attaccando.

**Non deve succedere** che:

- un mostro si strappi o mostri un buco mentre si muove;
- il disegno cambi: da fermo deve restare quello di oggi, solo più nitido;
- il duello o la partita rallentino, o cambino i tempi dei colpi.

**Non cambia:** danni, tempi, tasti, equilibrio, effetti delle mosse. È tutto da vedere.

## 2. La decisione che viene prima: i disegni

**I disegni giusti ora sono nel gioco** (entrati nel ramo principale il 2026-12-26 con le PR 154 e 156, dopo la scrittura di questo piano). Stavano nel ramo `claude/kind-mayer-bw7ono` ("Linee evolutive mostri", aggiornato da Davide il 2026-12-26). La prima versione di questo piano guardava quelli vecchi; Davide: "stai ancora guardando i disegni sbagliati".

Delle 8 linee del gioco, lì **15 disegni su 24 sono diversi**:

- **Forma nuova, 4:** Mascardo, Fioretto, Ampero, Tifoclo.
- **Colori o ritocchi, 11:** Ciottolo, Drusore, Efirella, Uncinella, Selvalla, Piumetea, Ferruga, Elmuga, Fortezzuga, Tessonasso, Rampasso.
- **Uguali, 9.** Fra questi Scintillo, quindi la prova resta valida, e i tre di SK1.

**La condizione per cominciare SK2 è soddisfatta:** i disegni nuovi delle 8 linee e i loro occhi rossi (`data/config/eyes.tres`) sono nel ramo principale dal 2026-12-26.

**Uno scheletro vale per un disegno solo.** Se cambia la **forma**, taglio e ossa si rifanno. Se cambiano **solo i colori** basta risfornare.

Sui disegni nuovi: **15 si tagliano bene, 8 vogliono attenzione, 1 conviene rifarlo prima**, cioè **Spillino**. Il corpo è minuscolo, becco e coda riempiono il riquadro, e ha due ali dove il design ne vuole quattro. Serve solo a SK3.

- **Gli originali sono molto più nitidi** (2000 pixel contro 256): le ossa si tagliano da lì **(scelta mia)**, rifacendo sopra le correzioni di colore di `tools/sprite_retouch.json`.
- **Scavino e Drusore hanno quasi la stessa sagoma:** stesso taglio, ossa una volta sola.
- **Gocciolo guarda a destra**, gli altri 23 a sinistra: il gioco lo sa già.
- A Ferruga, Elmuga e Ciottolo si vedono tre zampe: la quarta la disegna il forno, quando serve per camminare.

**Le altre 28 linee.** In quel ramo le linee disegnate sono 36, cioè 108 disegni. Nel gioco ne esistono 8. Questo piano copre quelle; le altre avranno le ossa quando entrano nel gioco. Farle tutte adesso sarebbero altri 84 disegni, 21-42 ore di lavoro mio con la stima della sezione dei tempi. **Da confermare da Davide.**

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
  **Fatto il 2026-12-26.** Cosa si è scoperto:
  - Il metodo regge sui tre difficili. Da fermi i pezzi ricomposti differiscono dal disegno per lo 0,05% dei pixel al massimo.
  - I pixel grossi, tagliati dagli originali, restano netti anche girati. Le parti nuove si disegnano con gli stessi quadretti.
  - **Scavino e Germolo nella partita saranno un problema:** lì i mostri vanno a 6 unità al secondo, e col passo di adesso ne fanno molto meno di una. Prima di SK5-SK6 va deciso come tengono il passo del domatore (un galoppo, sotto terra, rotolando nel guscio...). Nel duello non serve.
- **SK2, il furetto nel duello vero.** I suoi tre stadi, tutti i momenti della sezione 4 tranne gli umori. È il primo che entra nel gioco. Si prova col tasto B.
  **Fatto il 2026-12-26.** Cosa si è scoperto:
  - Il metodo regge nel duello: i colpi arrivano negli stessi istanti di prima, e tutte le prove del duello passano con le ossa accese e spente.
  - I movimenti sono scritti una volta sola per i tre stadi (`tools/rig_moves.py`); ogni stadio dice quanto valgono per il suo corpo (`GAINS`) e come sta in piedi (`STANCE`). Mascardo è disegnato in pieno balzo: da fermo le zampe gli vengono messe a terra.
  - I puntini bianchi rimasti nel ritaglio di certi disegni si tolgono uno per uno, mai a rettangoli: lasciavano buchi squadrati.
  - Movimenti in più rispetto alla tabella: la schivata e il balzo di festa o di ritorno, che il duello chiedeva già.
- **SK3, gli altri sette nel duello**, in tre volte: **a)** talpa, tartaruga, tasso (fatto il 2026-12-26); **b)** medusa e colibrì (fatto il 2026-12-26); **c)** lumaca e lemure (fatto il 2026-12-26).
  - **Spillino ha le ossa sul disegno di oggi**, con le due ali che ha: Davide ha detto "Vai con SK3b" senza un disegno nuovo. Se lo ridisegna si rifà il suo taglio, i movimenti restano.
  - Medusa e colibrì stanno sospesi dentro i loro movimenti (nel duello la figura della squadra non lo fa da sé) e toccano terra solo quando cadono.
  - La medusa che salva torna Gocciolo a duello aperto: il suo scheletro si carica all'inizio, così non scatta.
- **SK4, gli umori e la prova generale del duello**, con 2, 3 e 4 mostri: gioia, paura, stanchezza, interventi. **Fatto il 2026-12-27, aspetta il giudizio di Davide.**
  - Sei movimenti in più per ognuno dei 24 disegni, uno per famiglia di corpi (`tools/rig_moods.py`). Tre durano finché serve: **stanco** (sotto un terzo di vita: testa bassa, palpebre a metà, ansima), **impaurito** (il boss lo punta: raccolto, trema, occhi aperti), **pronto** (può intervenire: basso e teso). Tre durano un attimo: **esulta**, **trionfa** (due salti), **trasale**.
  - Quelli che durano si mettono sopra al movimento da fermo e si fanno da parte quando il mostro agisce: in un attacco ci mette tutto. Chi è stanco e impaurito mostra tutt'e due le cose.
  - Quanto salta, quanto si sposta e quando lo decide ancora il regista: posti, tempi e camera del duello non cambiano. Con F6 tornano gli umori di prima, che piegavano l'immagine intera.
  - Gli interventi non chiedevano movimenti nuovi: usano balzo, incitamento, schiva e colpo incassato, che le ossa avevano già.
- **SK5, il furetto nella partita.** Visto da lontano e in mezzo all'orda. **Qui si decide se vale la pena per gli altri**, guardando la differenza e gli fps. **Fatto il 2026-12-27, aspetta il giudizio di Davide.**
  - Corre con un movimento nuovo, il galoppo: a 6 unità al secondo il passo di prima non bastava. Quale passo usa (cammina, corre, galoppa) lo decide la sua velocità vera, così i piedi non pattinano.
  - Morde, si slancia, trasale, è stanco sotto un terzo di vita, cade e si rialza con le ossa; il contorno rosso, l'ombra, la sella e la sagoma del canyon seguono la posa.
  - F6 le spegne e le riaccende anche nella partita, per confrontare.
- **SK6, gli altri sette nella partita.** **Fatto il 2026-12-27, aspetta il giudizio di Davide.**
  - Nessuno dei sette teneva il passo del domatore (6 unità al secondo) coi movimenti del duello: ognuno ha un **passo veloce** suo. Galoppano tartarughe, Demonasso, Tessonasso e Ampero; Rampasso e Lampuro corrono su due zampe; Ciottolo si lancia sulle zampone davanti; Gocciolo e Voltino rimbalzano; le meduse nuotano inclinate; i colibrì volano stesi in avanti.
  - **Scavino e Drusore seguono mezzi sepolti** (scelto da Davide): nuotano nella terra con testa e cristalli fuori, un bordo di zolle nasconde dove entrano nel terreno; fermi, escono. È solo da vedere, nessuna regola cambia. **In sella galoppano fuori dalla terra**, se no le gambe del domatore finirebbero sotto.
  - **Germolo, Uncinella e Selvalla scivolano sulla bava** (scelto da Davide): distesi, occhi al vento, e dietro una striscia lucida che si asciuga. Quando combattono la striscia sta sotto i loro rovi, che c'erano già: si vede soprattutto in sella.
  - Balzi del polipo, di Lampuro e quelli oltre gli ostacoli hanno il loro movimento.
  - I corpi sono quasi piatti e ogni mostro della squadra sta un filo più avanti del precedente: se no, passandosi addosso, le zampe di uno finivano in mezzo all'altro.
- **Dopo il piano, i menu** (chiesti da Davide, 2026-12-27): prima schermata e bivacco. Fatto, aspetta il suo giudizio.

**Fuori dal piano:**

- **I boss.** Un'altra sessione ha proposto di sostituirli tutti con uno in 3D (PR 152, da approvare). Fare ora le loro ossa rischia di essere lavoro perso.
- **L'orda.** Sono centinaia di nemici disegnati in un colpo solo: uno scheletro a testa non è possibile. Si potrebbero dare loro pochi fotogrammi presi dagli scheletri. È un progetto a parte, dopo SK6 e dopo aver misurato.
- Gli élite (li disegna l'orda), le 8 linee a due elementi, i ritratti delle schermate.

## 7. Come è fatto, in breve

- **Una ricetta per disegno** nel forno (`tools/`): dove si taglia, dove stanno le ossa, quanto è pesante. Il forno scrive `art/rig/` e `data/rig/`; i movimenti stanno per gruppo. Per cambiare un movimento si cambia la ricetta.
- **Le parti nascoste** (interno della bocca, attacchi delle zampe, palpebre) le disegna il forno coi colori del mostro. Ogni taglio va guardato ingrandito. **Mai zone vuote o squadrate** (Davide, 2026-12-26, dopo il primo video di SK1): ogni pezzo continua sotto quelli che lo coprono con parti vere del disegno (copiate, specchiate, in ombra) e finisce col suo contorno; gli occhi stanno dietro il bordo, con la palpebra in mezzo. Il controllo da fermo non basta: prima di consegnare un mostro si fanno i fogli in movimento su sfondo verde (`test_rig.tscn -- --who=N --sheet=<cartella> --plain --big`) e si passano a `python3 tools/rig_holes.py <fogli>`, che elenca buchi, pezzetti staccati e schegge.
- **Nel duello** la figura con le ossa è una `DuelFigure` come le altre. Il regista continua a chiedere le stesse cose (`strike`, `leap`, `cast`, `place`, `recoil`, `fall`...): risponde il corpo invece dell'immagine. Posti, camera e momento del colpo restano quelli.
- **Il collegamento è un dato** dello stadio del mostro (`rig` di `StageData`); vuoto = come oggi. Un interruttore spegne tutte le ossa, per confrontare: **F6 nel duello**, `bones` in `duel_stage.tres`, `--no-bones` nelle prove.
- **Nella partita** è più delicato: sopra ogni mostro ci sono altri strati che seguono il disegno (contorno, ardore, battito, fame, scavo, salvataggio, sagoma nel canyon, ombra). Vanno portati tutti sulle ossa: per questo viene dopo.

## 8. Rischi

- **I pixel grossi.** Una parte girata ha i pixel storti rispetto al resto. Visto in SK1: ingrandendo si nota, in movimento secondo me no. Giudica Davide.
- **La fluidità.** Muovere le ossa costa da 0,05 a 0,17 millesimi di secondo a mostro per fotogramma (il massimo è la medusa, con 38 ossa), su questa macchina e senza schermo: per 4 mostri al peggio circa il 4% del tempo di un fotogramma. **Quanto costa disegnarli non è misurato, nemmeno dopo SK2**: serve il PC di Davide, a SK2 e a SK5. **SK5:** nella partita un mostro con le ossa costa circa 0,06 millesimi di secondo in più a fotogramma nei conti; il disegno resta da misurare sul PC di Davide.
- **La memoria.** I pezzi di un mostro occupano 2-8 MB sulla scheda video (62 MB i dodici disegni di oggi). **Risolto a SK3a:** nei dati del mostro c'è solo il nome del file, e si carica quando si apre il duello: al massimo quattro mostri, circa 25 MB. Leggerne uno costa circa un decimo di secondo su questa macchina: quello in cui la medusa cambia a duello aperto è già pronto dall'inizio (SK3b); a SK5 va rivisto, perché serviranno anche nella partita. **SK5:** nella partita si carica lo stadio che si vede, e quello dopo si legge in sottofondo, così all'evoluzione il gioco non si ferma (da circa 100 millesimi di secondo a 5).
- **Mostri misti.** Risolto a SK3c: nel duello hanno le ossa tutti e 24 i disegni.
- **Altre sessioni sullo stesso codice.** Anche il boss in 3D tocca il duello. Qui si toccano solo le figure della squadra.

## 9. Quanto ci vuole

Misurato sul lavoro mio: il furetto circa 20 minuti, motore compreso; i tre di SK1 circa 20 minuti in tutto, video compreso, ma con quattro movimenti ciascuno. Per il duello i momenti sono di più (sezione 4). Stima: **10-20 minuti a disegno, quindi 4-8 ore di lavoro mio per il duello intero**, più i tuoi giudizi fra un passo e l'altro. Spillino da rifare non è contato.

## 10. Come si controlla

- Per ogni disegno: da fermo ha la forma e i colori di oggi, solo più nitido; i piedi a terra non scivolano; niente zampe stirate, niente parti sotto terra; ogni movimento guardato fotogramma per fotogramma.
- Le prove del duello di oggi passano tutte, con le ossa accese e spente, e `test_duel_balance` dà gli stessi risultati.
- Il gate della fase 3 (i 24 disegni sembrano della stessa mano) resta com'è: le ossa non lo risolvono.

## 11. Le altre 28 linee (deciso da Davide il 2026-12-27)

"Vanno benissimo, ora devi fare anche gli altri", e alla domanda quali: "Tutte le 28 linee". Sono 84 disegni. Non sono ancora nel gioco: per ora si guardano muovere nella vetrina (`scenes/tests/test_rig.tscn`), e le loro ossa saranno già pronte quando ci entreranno.

Si va a **gruppi di quattro linee**, cominciando dalle otto a due elementi. Dopo ogni gruppo un video, e si aspetta il giudizio di Davide.

| Gruppo | Linee | Stato |
|---|---|---|
| 1 | falena, scarabeo, barracuda, sfinge | **fatto il 2026-12-27** (Davide: "Vai col gruppo 2") |
| 2 | coniglio, leone, lombrico, squalo | **fatto il 2026-12-27** (Davide: "Vai col gruppo 3") |
| 3 | montone testa calda, scorpione-calamita, pipistrello, axolotl | **fatto il 2026-12-27**; montoni, Branchiolo ed Eternotl rifatti lo stesso giorno (sotto) |
| 4 | cavalluccio, cervo, scoiattolo, clamidosauro | **fatto il 2026-12-27** (Davide: "Vai col gruppo 4") |
| 5 | elefante d'argilla, pesce palla, upupa, formica corazzata | **fatto il 2026-12-28** (Davide: "Vanno bene, continua") |
| 6 | cuculo, martin pescatore, istrice, lucciola | **fatto il 2026-12-29** (Davide: "Belli") |
| 7 | ghepardo, rana che medita, gipeto, bruco di ferro | **fatto il 2026-12-29** (Davide: "Belli") |
| 8 | grillo, canocchia, casuario, diavolo spinoso (il sesto giro, scelte dopo) | **fatto il 2026-12-29** (Davide: "Belli") |

Davide, il 2026-12-28, giudicata la revisione: "aggiungi anche tutti gli altri che mancano". Quindi 16 linee e non 12: le quattro del gruppo 8 allora non c'erano. Dopo ogni gruppo gli si manda il video, ma si va avanti senza aspettare.

**Sei terzi stadi ridisegnati (2026-12-28, "Sostituisci tutti e 6"):** Drusore, Fortezzuga, coniglio, lombrico, cavalluccio e martin pescatore hanno un disegno nuovo (`art/concept/bozze/restyling/`), quindi scheletro e movimenti si rifanno; il carattere resta dove regge. Drusore e Fortezzuga sono nel gioco: disegno, ossa, muso, sella e occhi cambiano insieme. Lo stesso giorno anche gli stadi 2 e 3 del cuculo ("Sostituisci il cuculo"). Ultimo il gipeto, terzo stadio: il giro dei disegni nuovi è chiuso (nove immagini). **Prima di cominciare una linea si guarda se il suo disegno è cambiato**, anche in `art/concept/bozze/`.

Tipi di corpo nuovi scritti per il gruppo 1, che servono anche ai prossimi:

- `rig_worm.py`: chi si trascina come un bruco, e la fiamma in testa.
- `rig_post.py`: chi sta piantato in piedi e dondola (il bozzolo).
- `rig_bug.py`: sei zampe, tre per volta, e la palla coi piedini.

Aggiunti col gruppo 2:

- `rig_shark.py`: come si montano i pezzi degli squali martello (testa a martello, mascella, turbine, ventole, getti); i movimenti stanno in `rig_shark_nail.py`, `rig_shark_jet.py` e `rig_shark_anvil.py`.
- `rig_soffileo.py`, `puffed`: la criniera di semi che respira, usata anche dal leone dello stadio 3.
- In `rig_worm.py`: `slump` (chi non ha un davanti da far cadere si affloscia) e `column` (chi tiene il davanti ritto come una colonna).
- In `rig_core.py`: `exact` di un pezzo, che prende solo ciò che dice la ricetta (serve a una ventola che gira).

Aggiunti col gruppo 3:

- `rig_ram.py`, con `rig_ram_lamb.py`, `rig_ram_charge.py` e `rig_ram_stone.py`: i tre montoni, uno per file perché ognuno si muove a modo suo (rifatti da zero).
- `rig_swim.py`: chi nuota nell'aria come un anfibio (Branchiolo, Eternotl): un'onda dalla testa alla coda, le zampe che remano una dopo l'altra, lo scatto delle branchie.
- `rig_scorpion.py`: `whip`, una fila di ossa che si carica all'indietro, scatta in avanti e poi ricade (code degli scorpioni, coda e branchie di Rosetto); `stamp`, le chele posate a terra che battono; `above`, una cosa che pende e non deve finire sotto terra quando il corpo si abbassa.
- `rig_bat.py`: `stilts`, due falci rigide usate come stampelle da chi ancora non vola (Pipiferro).
- In `rig_core.py`: `dust` (toglie i granelli staccati dal disegno, prima di tagliare) e `CRUMBS` nella ricetta (li toglie dai pezzi già tagliati).
- **Due pezzi dello stesso colore che si toccano** (la lana di nuca e dorso di Batuffoco): vicino al taglio il pezzo davanti segue l'osso di quello dietro, così si piega e non si apre una riga dritta.

Aggiunti col gruppo 4 (ogni mostro ha il suo file di gesti; chi è e come si muove sta nella prima riga di ognuno):

- **Cavalluccio:** Galoppino (`rig_seahorse_spring.py`) è una molla, si carica sulla coda arricciata; Frondimare (`rig_seahorse_disguise.py`) fa finta di essere un'alga; Algiardino (`rig_seahorse_garden.py`) è un giardino che respira, le fronde arrivano dopo di lui.
- **Cervo** (parti comuni in `rig_deer.py`): Muschietto (`rig_deer_fawn.py`) è un cerbiatto incerto sulle zampe; Cervolto (`rig_deer_bolt.py`) scatta a zig-zag, e le corna si caricano, partono e ricrescono; Ramofolgore (`rig_deer_king.py`) è un re lento, col muschio che dondola in ritardo e i fulmini che si accendono fra i rami.
- **Scoiattolo:** Scossetto (`rig_squirrel_battery.py`) si carica strusciandosi, si gonfia e galoppa rotolando; Planello (`rig_squirrel_cape.py`) è un acrobata col mantello; Cumulone (`rig_squirrel_cloud.py`) è un temporale assonnato, un osso per ogni cumulo.
- **Clamidosauro:** Collarino (`rig_lizard_shy.py`) ha paura di tutto e si nasconde nel collare; Sventolo (`rig_lizard_show.py`) gira a collare chiuso e poi lo spalanca di colpo; Solecorsa (`rig_lizard_sun.py`) è un velocista che non sta mai fermo, e il sole gli gira attorno alla testa.
- In `rig_core.py`: `around`, una cosa tonda (il sole, il collare) resa intera anche dov'è coperta, coi suoi stessi spicchi: così può girare e chiudersi.
- In `rig_four.py`: `tumble` (in capriola, o da steso, le zampe girano col corpo; va insieme a `front` e `back`); `lid_…` da solo chiude l'occhio.
- In `rig_float.py`: `EVEN`, da usare in `both` per ciò che deve crescere o sparire restando delle stesse proporzioni (un lampo spento: `-0.985`); `off_ground` alza anche i piedi che seguono il corpo, e **chi ha le zampe gli passa `legs=r.legs`**: senza, ogni accucciata veniva annullata in silenzio (trovato guardando i fogli, i controlli non lo vedono). Non guarda le ossa che cominciano per `w`, `fan` o `lid`.

Aggiunti col gruppo 5 (i nomi li sceglie Davide: per ora "Elefante 1, 2, 3"):

- **Elefante d'argilla** (parti comuni in `rig_elephant.py`): il piccolo (`rig_clay_baby.py`) è argilla molle, si schiaccia e si rimodella; il secondo (`rig_clay_mountain.py`) è una montagna che cammina sulle nocche; il terzo (`rig_clay_sage.py`) è un saggio seduto su un'onda, e quasi tutto lo fa l'onda.
- **Pesce palla** (aculei in `rig_spines.py`, uno per osso): il piccolo (`rig_puffer_shy.py`) si gonfia per lo spavento; il secondo (`rig_puffer_mine.py`) è una mina che rotola e si accende; il terzo (`rig_puffer_hunter.py`) serpeggia, con la lava che gli corre sul fianco.
- **Upupa** (parti comuni in `rig_hoopoe.py`): il pulcino (`rig_hoopoe_chick.py`) becchetta e apre la cresta a ventaglio; la seconda (`rig_hoopoe_dancer.py`) balla e tira di scherma col becco; la terza (`rig_hoopoe_sun.py`) ha un girasole attorno al viso che si chiude e risboccia.
- **Formica corazzata** (conti in `rig_ant.py`: dove tocca terra ogni guscio): la piccola (`rig_ant_baby.py`) tasta tutto con le antenne; l'operaia (`rig_ant_worker.py`) pinza e sega; il soldato (`rig_ant_soldier.py`) usa la testa come un maglio.
- **Chi sviene poggia a terra.** Guardando i filmati, qualcuno da svenuto restava sospeso con la sua ombra sotto (anche Nefalena, Ciclomeda e Crisalume, già approvati: corretti). Sui fogli verdi non si vede, perché lì il terreno non c'è. Ora lo controlla la vetrina ("alla fine poggia a terra", `_check_lying` di `rig_test.gd`), e per chi sta sospeso c'è `lay_down` in `rig_float.py`.

Aggiunti coi gruppi 6, 7 e 8 (anche questi hanno nomi provvisori, "Cuculo 1, 2, 3"; chi è e come si muove ognuno sta nella prima riga del suo file di gesti):

- **Cuculo** (penne in `rig_cuckoo_plumes.py`, ognuna un pezzo suo; filamenti in `rig_cuckoo_hang.py`): il pulcino che pretende (`rig_cuckoo_brat.py`), l'impostore che recita (`rig_cuckoo_actor.py`), il gran bugiardo col collare a fiore (`rig_cuckoo_hawk.py`).
- **Martin pescatore:** il becco gli pesa e lo comanda (`rig_martin_heavy.py`), la testa inchiodata nell'aria mentre il corpo gira (`rig_martin_aim.py`), il maestro di spada (`rig_martin_blade.py`).
- **Istrice** (`rig_quills.py`: tenere a terra un corpo pieno di aculei): palla di pelo miope (`rig_quill_pup.py`), sonagliere in armatura (`rig_quill_rattle.py`), temporale che cammina (`rig_quill_storm.py`).
- **Lucciola** (`rig_firefly.py`: quanto è accesa la lampada): lampeggia per farsi capire (`rig_firefly_baby.py`), parla a punti e linee e si sposta al buio (`rig_firefly_signal.py`), inganna stando ferma (`rig_firefly_lure.py`).
- **Ghepardo:** finge di essere arrabbiato (`rig_cheetah_cub.py`), non sa stare fermo (`rig_cheetah_dash.py`), la calma prima del lampo (`rig_cheetah_calm.py`).
- **Rana:** il girino e la sua coda (`rig_rana_1.py`), chi si sforza di meditare (`rig_frog_zen.py`), il rospo che muove l'aria e non se stesso (`rig_toad_wind.py`).
- **Gipeto** (`rig_vulture.py`: un'ala aperta fatta di braccio e penne a dita): il becchino dalla testa troppo pesante (`rig_vulture_chick.py`), il ragazzo che si crede re (`rig_vulture_king.py`), il cavaliere d'ossa (`rig_vulture_knight.py`).
- **Bruco di ferro:** uno stomaco con gli occhi (`rig_grub_glutton.py`), la crisalide su una punta sola (`rig_chrysalis_iron.py`), l'arma appena sveglia (`rig_mantis_scythes.py`).
- **Grillo** (`rig_cricket.py`: la zampa da salto a Z): la molla che non si dosa (`rig_cricket_spring.py`), il lottatore (`rig_cricket_wrestler.py`), il campione che canta (`rig_cricket_singer.py`).
- **Canocchia** (`rig_mantis.py`: la bolla che scoppia davanti al pugno): il cucciolo coi pugni più forti di lui (`rig_mantis_hatch.py`), il pugile (`rig_mantis_boxer.py`), il campione che parla col ventaglio (`rig_mantis_champion.py`).
- **Casuario** (`rig_cassowary.py`): il pulcino serissimo (`rig_cassowary_chick.py`), il corridore con la testa ferma (`rig_cassowary_runner.py`), l'ariete corazzato (`rig_cassowary_ram.py`).
- **Diavolo spinoso** (`rig_devil.py`: spine rigide e petali): il cucciolo che si crede enorme (`rig_devil_pup.py`), il pescatore che usa il fiore della coda come esca (`rig_devil_angler.py`), l'attore col fiore sulla finta testa e la testa vera che sbircia da sotto (`rig_devil_actor.py`).
- **L'occhio chiuso è pelle con una riga sola.** Se della palpebra resta il cerchio, da svenuti sembra un occhio aperto, una vite o un cartello di divieto (visto su Gipeto 1 e Bruco 2): la palpebra ha il colore di ciò che le sta attorno e copre anche il bordo dell'occhio. Sui fogli in piccolo non si nota: si guarda nel filmato, sulla posa da svenuto.
- **Forellini.** Nascono dove il disegno vero di un pezzo incontra la parte rifatta sotto, e si vedono quando il pezzo passa davanti a qualcosa di chiaro. Dal 2026-12-30 li chiude il forno per tutti (`plug` di `rig_core.py`: i buchi chiusi fino a `PIN`, 12 pixel del foglio, prendono il colore del vicino); quelli più grandi sono aperture vere e restano.
- **I terzi stadi ridisegnati sono tutti nel progetto (2026-12-29)**, con le loro ossa. Cambiando un disegno del gioco cambiano insieme anche `face_rect` e `saddle_point` (`data/monsters/`) e la sua voce in `data/config/eyes.tres`: quest'ultima era rimasta vecchia per Furetto 2, Colibrì 3 e Squalo 3, col rosso degli occhi corrotti fuori posto (corretti).

### Gruppi 9-12: le ultime 14 linee caricate (Davide, 2026-12-29: "mancano alcuni mostri, gli ultimi caricati")

I disegni erano in `art/concept/bozze/` e non erano mai stati importati. Importati tutti e 42 il 2026-12-29 (occhi del chitone 2 e 3 riportati all'ambra, tolta l'ombra dipinta sotto il geco 3). Gruppi: 9 cactus, calamaro, rana pescatrice, chitone; 10 vespa, planaria, fregata, ragno; 11 megattera, granchio, ratto canguro, serpente; 12 geco, stella canestro. Dopo ogni gruppo un video.

**Fatto il gruppo 9 (2026-12-29)**, video mandato, aspetta il giudizio. Cactus: 1 si gonfia e rotola, 2 usa il figlio in punta alla coda come una mazza, 3 lancia i quattro figli, che gli rispuntano. Calamaro: 1 una molla, 2 schiaffo d'ala in capriola, 3 ala a falce. Rana pescatrice: 1 il pescatore ingenuo, 2 l'arco fra le due esche, 3 la tagliola. Chitone: 1 si appallottola, 2 frusta con la lingua, 3 rotola come una ruota di spine.

**Fatto il gruppo 10 (2026-12-29)**, video mandato, aspetta il giudizio. Vespa: 1 il ronzio goffo, 2 la schermitrice con l'ago, 3 la regina con la lancia. Planaria: 1 comanda la testa, 2 testa e occhio litigano, 3 comanda l'occhio e le tre teste sono le sue braccia. Fregata: 1 il pallone permaloso, 2 il pirata che plana, 3 la regina che frusta con le due code. Ragno: 1 butta avanti la bolla, 2 pesca con le braccia lunghe, 3 abbatte la vela d'acqua. Del gruppo 11 è pronta la megattera (la marea).

**Fatto il gruppo 11 (2026-12-29)**, video mandato, aspetta il giudizio. Megattera: 1 la balenottera tonda che si gonfia, 2 la danzatrice che si piega tutta come un'onda, 3 la marea, che quasi non si muove e fa muovere l'acqua. Granchio: 1 il sasso annoiato coi guantoni, 2 il muratore con le tenaglie, 3 la montagna con le due falci. Ratto canguro: 1 il topino che scatta sul piede lunghissimo, 2 la molla che carica nelle cosce, 3 il saltatore con le due code a mano. Serpente: 1 il cucciolo che si acciambella, 2 il cobra che danza col mantello, 3 il ciclone che nuota nell'aria con le nuvole addosso.

**Fatto il gruppo 12 (2026-12-29)**, video mandato, aspetta il giudizio. Geco: 1 il gechino con la manina alzata, 2 due palmi aperti che battono e scaricano, 3 il lottatore basso sulle quattro zampe. Stella canestro: 1 la stellina che sorride e rotola, 2 tre spirali che si srotolano, 3 il corpo fermo e tre braccia che mordono per conto loro. **Con questo le 14 linee sono finite: 54 linee, 162 mostri nella vetrina.**

**Effetti grandi coi quadretti fini:** le ossa di un effetto dipinto grande vanno in `ASIDE` della ricetta e si scrivono con `aside_bones` di `rig_core.py` (esempio: `rig_whale_water.py`), se no la luce di bordo lo riempie di schizzi rosa. Alla misura massima i quadretti non sono più di 1,3 volte quelli del corpo, il contorno è di un quadretto del colore scuro dell'elemento, le estremità finiscono a punta o a ricciolo. Un telo si disegna aperto, col bordo a festoni, e si ripiega da chiuso: tirare un pezzo stretto fa un rettangolo a strisce.

Trucchi nuovi: il forno prende i disegni anche da `art/concept/bozze/`; una luce o un effetto si dipinge in alto nel foglio, anche in piccolo, e lo porta e lo ingrandisce il suo osso (`rig_angler.py`, `rig_wasp.py`), se no esce grigio o a strisce; la palpebra prende i colori della pelle attorno (`eyelid` di `rig_chitone_1.py`, `BlockLid` di `rig_wasp.py`), mai una toppa squadrata.

Altri, dai gruppi 11 e 12: un pezzo prende luce secondo quanto sta in alto nel foglio, quindi se cambia molto quota si schiarisce o si scurisce; un osso di `ASIDE` va appeso a chi gira piano, se no l'effetto parte per la tangente; dentro un ciclo i gesti scritti con `act` finiscono a zero; i pezzi spenti contano lo stesso nel controllo "sotto terra"; quanto un disegno cambia da fermo si misura sul disegno già ritoccato, non sull'originale (per questo `canocchia_1` segna 7%).

Lo stesso giorno, sui gruppi già fatti: il collare di fuoco del clamidosauro 3 non gira più, si spalanca come una vampata; la rana 3 attacca con tutto il corpo (colpo, soffio e tonfo rifatti), perché il suo attacco era "poco chiaro".

**I piccoli difetti rimasti, sistemati il 2026-12-30 ("Se riesci volentieri"):** granchio 3, le zampe piegavano al contrario del disegno (vedi sotto) e nel galoppo il piede finiva sotto la pancia: **chi ha le zampe corte di lato appoggia sempre più in fuori dell'anca**. Serpente 2, in corsa si vedeva una riga in più sotto la gola: il contorno era un pezzo disteso per conto suo, ora segue il bordo vero della pancia e ha le stesse ossa del collo. Stella canestro 3, bocche ridipinte con i quadretti del disegno e un dentino per casella. Cactus 3, a metà chiusura i petali si allargano (allungandosi diventano magri: la larghezza vera è 1 - 0,4 x `lungo` + `largo`). Chitone 1, la palla nasce grande come lui e si stringe in un decimo di secondo (**un osso il cui nome comincia per `show` nel gioco ha sempre la grandezza piena**: per far crescere una cosa serve un osso con un altro nome, nascosto con `via`). Canocchia 1 e calamaro 2, guardati da fermi accanto al disegno: sono uguali.

**Ginocchia dalla parte sbagliata (trovato e corretto il 2026-12-30):** in 30 mostri il segno di alcune zampe in `LEGS` era contrario al disegno, quindi la gamba piegava dall'altra parte anche da fermi, fino a 41 pixel (coniglio 2, clamidosauro 3, scorpione 2, cervo 3, martin 1, granchio 3). Nessun controllo lo vedeva, perché i piedi stavano al posto giusto. Ora il forno si ferma (`check_knees` di `rig_core.py`) se da fermo un ginocchio finirebbe a più di 6 pixel da dove è disegnato, e dice quale segno girare. Col verso giusto, in cinque mostri accucciati o stesi il ginocchio andava sotto terra: `lifted` di `tools/rig_knees.py` sposta il piede in fuori quanto basta. Guardati tutti e 30 accanto al disegno e nei gesti. **Una ricetta nuova si guarda anche da ferma accanto al disegno.**

## 12. I movimenti devono rispecchiare il mostro (Davide, 2026-12-27)

Guardando il gruppo 3: "stai usando un po' le stesse animazioni, che va bene ma a volte si sposano male come nel caso dei montoni"; "l'axolotl terzo stadio in teoria ha 4 gambe per lato e poi l'axolotl a stadio 2 in poi me lo immagino come se fluttuasse"; "ricordati che devono rispecchiare il mostro".

**Regola, da qui in avanti:** prima di animare una linea si leggono le sue due schede (`docs/MOSTRI.md` e `docs/LINEE_EVOLUTIVE.md`) e si contano zampe, ali e code sul disegno; per ogni stadio si scrive in una riga chi è e come si muove; poi si fanno i movimenti. Da un'altra linea si può prendere una tecnica (come si piega una zampa), non il gesto. Alla fine `python3 -B tools/rig_twins.py <linea>` dice quanti dei 21 momenti sono uguali a quelli di un altro.

**Rifatti:**

- **Batuffoco:** saltella a quattro zampe rigide, dà testatine doppie, fa i capricci. **Falovello:** raspa, parte a testa bassa e lancia in su. **Pomicorno:** quasi una statua; si alza in piedi e schianta le corna, e se lo colpiscono si muove appena.
- **Branchiolo:** fluttua e sguazza; attacca risucchiando, come gli axolotl veri. **Eternotl:** fluttua, lento e a spire; la coda si carica e frusta, e quando chiama si drizza come un cobra. Le quattro zampe del lato vicino remano una dopo l'altra: la terza prima era disegnata dietro al corpo.

**I nove del gioco, rifatti il 2026-12-27 ("Prima i 9 nel gioco").** Ognuno parte dalla sua scheda; fra parentesi quanti momenti su 21 (22 per Scavino e Drusore) sono ancora uguali a quelli di un'altra linea, contro i 17-21 di prima.

- **Ferruga (7):** la bocca resta aperta e ferma, poi CLACK: morde e tira indietro senza mollare; quando ha paura rientra nel guscio. **Elmuga (3):** si muove a scatti, gira la testa come una torretta, colpisce anche con la coda; se cade si spegne, e rialzandosi si riavvia. **Fortezzuga (7):** immobile, si muove solo l'esca; poi si chiudono i portoni. Non schiva: si siede.
- **Demonasso (6):** la testa pesa più di lui e lo comanda; tira manate da seduto, a occhi chiusi, e quando è stanco si appisola. **Tessonasso (7):** naso a terra, artigliate, gli occhi si chiudono e si aprono a onda; se lo colpiscono si rivolta.
- **Ciottolo (4):** un misirizzi che dondola sul sedere e attacca rotolando a palla; sotto, il sasso ora è tondo. **Scavino (4):** cieco, tasta il terreno col naso; bracciate e tuffo. **Drusore (4):** a ogni passo la corona di cristalli suona; dà picconate e offre la corazza agli altri.
- **Ampero (4):** la coda fa da metronomo e la testa gira a scatti; quando chiama si strofina la coda sui polsi, quando soffia la sventola in avanti.

**I quattordici della vetrina, rifatti il 2026-12-27 ("Bene, fai i 14").** Stesso conto, contro i 18-21 di prima. Per chi ha un corpo solo (Sassorpio, Bracolo, Pipiferro) il numero dice poco: c'è solo la palla da confrontare, il resto lo fanno coda, antenne e falci.

- **Scolpino (5):** un blocco: scivola, frena, dà testate senza piegarsi. **Arenigma (10):** sta seduta composta, conta con la zampa, giudica; colpisce una volta sola. **Erosfinge (7):** le ali la reggono; ogni gesto comincia da un colpo d'ala.
- **Gemmaleo (8):** un gattino col bocciolo pesante che arriva sempre dopo la testa; l'attacco è un agguato col sedere che si dimena, e cadendo rotola sulla schiena. **Soffileo (10):** la criniera di semi si gonfia e si svuota soffiando. **Tarassaleone (8):** tutto è ruggito: carica, apre la bocca, e le scie gli volano indietro.
- **Sassorpio (10):** un sasso con la coda viva; il pungiglione resta incastrato e lo deve strappare; se ha paura chiude gli occhi e si copre con la coda. **Magnetorpio (6):** una calamita: chele e coda si cercano, tremano e si attaccano di colpo; i piedi si strappano da terra uno per volta. **Scavatorpio (5):** una macchina: va a scatti, vibra, la palla chiodata dondola per conto suo; cade a gradini e per ripartire tossisce due volte.
- **Bracolo (9):** le antenne sentono il calore ognuna per conto suo e poi puntano insieme; si gonfia e si sgonfia come un mantice. **Fornacio (6):** un insetto: o fermo immobile o di corsa; cornata dal basso, e il guscio si apre per sfiatare.
- **Corteccino (4):** troppo fermo, poi la testa scatta; si avvolge nell'orecchio e fa cucù; frusta con l'orecchio, batte il piede. **Pipiferro (10):** sta sulle falci come su due stampelle, cerca con le orecchie, afferra coi piedi. **Rosetto (9):** un bambino che impara a camminare: aspira aprendo le branchie, GNAM, e saluta con la zampa.

**I tredici presi da un corpo simile, rifatti il 2026-12-27 ("Rifai anche i 13").** Stesso conto, contro i 17-21 di prima.

- **Bobinotto (7):** tondo, parte come un tappo e quando si ferma dondola; si spara attraverso il suo anello; se cade resta a pancia in su. **Silurago (5):** una canna di fucile: non ondeggia mai, punta a scattini, le bobine si accendono dalla coda alla testa e parte dritto; torna a marcia indietro. **Rotaiodonte (10):** un cannone: la testa resta ferma sul bersaglio mentre il corpo respira, e il rinculo gli corre giù per la schiena.
- **Martellotto (4):** per lui tutto è un chiodo: tac, tac, TAC, e poi gli gira la testa; se cade si pianta di muso. **Turbomaglio (8):** lo portano i motori: le turbine si inclinano per prime e il corpo segue; ogni tanto sfiata. **Incudone (6):** solo peso: si alza piano, resta appeso, cade e si ferma; a tremare sono le pinne.
- **Aquilaccio (4):** un aquilone: ali tese e bloccate, strattoni come da un filo, artigli da sopra; se il filo si rompe si accartoccia. **Facciala (11):** è una faccia: le ali si serrano come palpebre, la bocca si spalanca; se ha paura si chiude e la faccia non c'è più.
- **Gigliofuso (9):** un'armatura che vola: elitre ferme, frullano solo le ali roventi; il giglio si chiude per caricare e sboccia per colpire.
- **Ghignello (8):** una marionetta: qualcosa lo tira per la testa e per i polsi, il resto ciondola. **Ghignaspina (10):** il corpo non fa quasi niente e ti guarda; agisce la coda, che gli passa sopra la testa e punge.
- **Nefalena (16):** sta dritta e immobile, e parlano gli occhi delle ali. Il numero resta alto perché conta solo corpo e testa, che lei muove poco apposta. **Lumarva (6):** cammina a gobbe, ha sonno, sta attenta alla candela; per attaccare chiude gli occhi, la fiamma quasi si spegne, e poi li apre.

Agli anelli di Bobinotto e Silurago mancava la metà che passa dietro al corpo: allargandosi restavano aperti (visto da Davide). Ora c'è (`band` in `rig_core.py`).

Chi sta sospeso senza ali parte da `rig_float.py` (`off_ground` lo tiene sopra il terreno). Tolte le parti comuni che nessuno usa più: `rig_fish.py`, `rig_biped.py`, `rig_wings.py` e i morsi e le falci di `rig_bat.py`.

**La coda di Voltino e quella di Ampero (segnalate da Davide lo stesso giorno).** A Voltino la palla di coda si schiacciava, il corpo scivolava avanti e l'attacco della coda restava indietro da solo: ora l'anello è chiuso anche dietro. Ad Ampero la punta sembrava bucata perché lo script che toglie lo sfondo si era mangiato il cuore bianco delle scintille: ripreso dal disegno originale. I controlli non se n'erano accorti perché guardavano ossa, piedi e terra, non i pezzi che si separano: ora c'è `tools/rig_gaps.py`, passato su tutti e 60 (nessun altro pezzo staccato; ritoccata una zampa di Ciottolo).

Tecnica: chi ha quattro zampe parte da `Four` (`tools/rig_four.py`), che sa solo come si piegano le zampe e come si scrive un gesto in una riga; i gesti stanno in un file per mostro.

### La rassegna di tutti i 60

Chiesta da Davide ("passa in rassegna quelli che hai già fatto e controlla se altri hanno lo stesso problema"). Il numero è quanti dei 21 momenti hanno corpo e testa che si muovono come in un'altra linea (`tools/rig_twins.py`); il giudizio viene anche dalle schede e dai fotogrammi. **È una proposta di Claude: l'ordine e cosa rifare li decide Davide.**

**Da rifare: 23 disegni col corpo del furetto rallentato**, più qualche aggiunta loro (trivella, mascella, coda, ali). Rifatti tutti lo stesso giorno, i nove del gioco e i 14 della vetrina (qui sopra).

| Chi | Dove | In comune | Cosa stona con la sua scheda |
|---|---|---|---|
| Ampero | gioco, **rifatto** | 21 | è il furetto quasi alla lettera (20 su 21) |
| Ferruga, Elmuga, Fortezzuga | gioco, **rifatti** | 21 | la mascella che scatta è loro, ma il corpo si slancia come un furetto: mai il collo che parte da solo, mai dentro il guscio |
| Demonasso, Tessonasso | gioco, **rifatti** | 21 | la bestia che sbrana a graffi: qui morde e si slancia come gli altri |
| Ciottolo, Scavino, Drusore | gioco, **rifatti** | 17-20 | l'attacco a trivella e il passo sottoterra sono di Scavino e Drusore; gli altri gesti, e quasi tutto Ciottolo, sono del furetto |
| Scolpino, Arenigma, Erosfinge | vetrina, **rifatti** | 21 | un blocco che scivola, una statua seduta, una che vola: qui fanno tutti e tre il leone |
| Gemmaleo, Soffileo, Tarassaleone | vetrina, **rifatti** | 21 | criniera e scie si gonfiano, ma il corpo fa le stesse cose in tutti e tre: il ruggito si perde |
| Sassorpio, Magnetorpio, Scavatorpio | vetrina, **rifatti** | 21 | la coda è loro, il resto no; Scavatorpio dovrebbe avanzare come una macchina |
| Bracolo, Fornacio | vetrina, **rifatti** | 21 | uguali agli scorpioni |
| Corteccino, Pipiferro, Rosetto | vetrina, **rifatti** | 18-21 | di loro hanno il passo o le branchie, non i gesti |

**Presi da un'altra linea, ma con un corpo simile: 13 disegni.** Stonavano meno; rifatti anche questi lo stesso giorno (qui sopra).

| Chi | Si muoveva come | Cosa mancava |
|---|---|---|
| Bobinotto, Silurago, Rotaiodonte; Martellotto, Turbomaglio, Incudone | gli uni come gli altri | il barracuda sta fermo, mira e spara; lo squalo martella: oggi nuotano uguale |
| Facciala | i pesci | plana in cerchi larghi, e le ali sono la faccia |
| Aquilaccio, Gigliofuso | i colibrì | un aquilone d'acciaio e uno scarabeo pesante non frullano |
| Ghignello, Ghignaspina, Nefalena | Rampasso | l'amico immaginario e l'uomo-falena non sono una bestia che sbrana |
| Lumarva | i lombrichi | un bruco cammina a gobbe |

**A posto: 24.** I tre furetti (il movimento è nato per loro), Voltino, Lampuro, le tre meduse, le tre lumache, i tre colibrì, Rampasso, Crisalume, i tre lombrichi, i tre montoni, Branchiolo, Eternotl. Le lumache e i lombrichi hanno dei momenti in comune fra loro, ma sono tutti e due corpi che strisciano.

## 13. La revisione di tutti e 72 (chiesta da Davide il 2026-12-28)

Davide, dopo aver rivisto i mostri fatti: "spesso alcuni movimenti si portano via dei bordi che sono di altri e quindi si vedono ste righe nere che si muovono quando non dovrebbero, non tutti i movimenti sono convincenti", "voglio delle animazioni impeccabili". Si riguardano tutte le 24 linee, contorni e 21 movimenti ognuna. Le prime 8 (furetto, talpa, medusa, lumaca, cervo, clamidosauro, cavalluccio, scoiattolo) le ha giudicate dai due video: **"Vanno bene, continua"**. Lo stesso per le seconde 8 (colibrì, lemure, tartaruga, tasso, falena, scarabeo, barracuda, sfinge). Le ultime 8 (coniglio, leone, lombrico, squalo, pipistrello, axolotl, montone, scorpione): **"Vanno bene"**. **La revisione è finita il 2026-12-28.**

**Cosa si controlla, oltre ai controlli automatici.** Valgono per ogni mostro nuovo:

- **I contorni.** Una riga nera appartiene al pezzo di cui è il bordo. Si guarda ingrandendo le pose più estreme, non solo da fermo.
- **La figura guardata in piccolo.** In colpo, balzo, lancio, colpito, schivata, salto, esulta e trionfa la sagoma deve cambiare davvero: se fra le dodici pose di un foglio non si nota differenza, il gesto è timido.
- **La caduta.** L'ultima posa, da sola, deve dire "è svenuto": pancia, fianco o schiena a terra, testa posata, occhi chiusi, code, ali e foglie posate. Mai accucciato a testa alta. Il rialzo riparte da lì.
- **Gli occhi chiusi.** Una linea corta e quasi dritta: un arco a U sembra un sorriso.
- **I gesti in comune.** Meno di 6 momenti su 21 uguali a quelli di un altro (`rig_twins.py`); i passi possono somigliarsi. Finita la revisione 22 mostri su 72 stanno a 6 o più (i più alti sono medusa e lumache, 15-16: il corpo si muove poco e il gesto lo fanno tentacoli, occhio e guscio, che il conto non guarda): giudicati da Davide dai filmati, restano così.

**Un difetto comune trovato qui.** Finita una capriola il corpo si srotolava all'indietro di un giro intero. Corretto in `rig_body.gd`: cominciando un movimento si tolgono i giri interi dalla posa di partenza. Lo controlla la vetrina ("finito il giro non si srotola").

**Un secondo difetto comune.** Ciò che pende da una zampa (gli sbuffi di Erosfinge) restava indietro di un fotogramma: ora si rimette a posto dopo le zampe (`_hanging` in `rig_body.gd`).

**Piccoli difetti rimasti, che si notano solo da vicino:** la criniera di Falovello rovesciato è un po' sfilacciata, Folgoverme steso ha i bordi leggermente seghettati, Corteccino ha due o tre puntini rosati sul collo, Tarassaleone non chiude mai del tutto la bocca, Lampuro steso è molto lungo.

## 14. Mani e gesti: niente esagerazioni (Davide, 2026-12-29: "il geco è troppo esagerato, le mani non hanno senso che ruotino così")

**Regole, per ogni mostro nuovo o rifatto:**

- **La mano segue l'avambraccio.** Il polso si piega di poco (circa 26 gradi, fino a 60 se la mano è appoggiata a qualcosa). Mai comandare il giro della mano dal petto o dal mondo: quando il braccio cambia direzione gira come una ventola. Chi ha il braccio cortissimo la tiene dritta come nel disegno.
- **Un palmo disegnato verso chi guarda resta dalla sua parte del corpo.** Il braccio si apre e si chiude di lato, come in un saluto, e non passa mai davanti al petto: lì il palmo dovrebbe girare di mezzo giro sul posto, e nessun braccio lo fa. Colpisce la mano che sta già davanti; quella vicina fa da contrappeso. Per chi è disegnato così c'è `SideArm` di `tools/rig_gecko.py` (si comanda dalla spalla: `open`, `fore`), che si ferma con un errore se il braccio passerebbe davanti al corpo; i gesti delle braccia stanno in una tabella a parte (`sides()` in `rig_gecko_mime.py` e `rig_gecko_wire.py`).
- **Il braccio non si ribalta in un fotogramma** quando la mano passa vicino alla spalla, e le dita non finiscono nel terreno.
- **Un gesto usa una parte della corsa possibile, non tutta.** Una coda non va da un estremo all'altro a ogni mossa; una capriola intera sta in un salto, non in un colpo normale o in un soffio.
- Dopo aver sfornato: `tools/godot.sh --headless --path . --script res://tools/rig_snap.gd -- <nome>` elenca le ossa che girano di scatto o quasi un giro intero. Non sa se è giusto (fiamme, molle e capriole possono): dice cosa guardare.

**Cosa è cambiato.** I tre gechi (polsi, bracci che si allungavano fino al doppio, code che si srotolavano di colpo). Con lo stesso occhio, misurati tutti i 162 e guardati quelli segnalati e tutte le 14 linee nuove: corretti Megattera 2 (due giri interi su sé stessa per uno schiaffo e un soffio), Calamaro 2 (un giro intero per colpire e uno quando lo colpiscono), Vespa 2 (l'addome che si ribaltava sopra la testa), i tre ratti canguro (la coda), Serpente 3 (dopo il morso si rovesciava) e Stella canestro 2 (due braccia squadrate contro il terreno al galoppo).

**Secondo giro sul geco (Davide: "quella con entrambi i polsi verso lo schermo continua a muoversi illogicamente").** Al primo giro era stato corretto solo l'angolo del polso; la causa era la strada del braccio, che attraversava il petto. Rifatti tutti i gesti delle braccia di Geco 2 e 3 con `SideArm`; il geco 1 ha una mano sola aperta, sempre dritta, e resta com'era. Giudizio di Davide, 2026-12-29: "Sì, unisci pure".
