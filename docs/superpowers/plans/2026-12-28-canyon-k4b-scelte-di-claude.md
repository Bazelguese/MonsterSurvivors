# Canyon, passo K4b — le scelte fatte da Claude durante il lavoro

*2026-12-29. Il passo K4b (il mucchio, i bersagli, le creature evocate, il radar, le sagome viola) è stato costruito da più agenti, ognuno con il suo revisore, coordinati da Claude. Qui ci sono le decisioni prese al posto di Davide per non fermare il lavoro, le misure e i punti aperti. Per il piano vedi `docs/superpowers/plans/2026-12-28-canyon-k4b-orda-sagome.md`, per il racconto il diario (`docs/DIARIO.md`, voce "Canyon, K4b"). In fondo c'è come provarla.*

Per ogni scelta: cosa ho deciso, e cosa costa se ho sbagliato. **[TUA]** vuol dire che tocca come si gioca o cosa si vede.

## Cosa c'è di nuovo, in breve

1. **Niente più mucchio.** I nemici non si schiacciano più in un angolo contro il muro.
2. **Colibrì, lemure e barracuda tirano a chi possono colpire**, e così gli aghi di Needlestorm.
3. **Le creature evocate girano attorno** a rocce e torrente.
4. **Il radar disegna** torrente, guadi, parete e massi.
5. **I nemici nascosti si vedono** come sagoma viola con gli occhi rossi.

In più è sparito il trattino chiaro sull'élite schiacciato contro la pietra: zero pixel in tutte le viste provate. Prima erano fino a 72.

Arena e brughiera giocano come prima: senza mappa i conti dei nemici sono gli stessi, cifra per cifra.

## Cose che decidi tu

**Da te servono soprattutto quattro cose:** gli fps con le sagome (punto 1), gli occhi nella folla (punto 2), l'élite tornato piccolo (punto 3), i colori del radar (punto 4).

1. **Gli fps con tanti nemici nascosti.** Qui non c'è una scheda video vera, quindi il costo delle sagome non lo posso misurare. Lo dice solo il tuo PC, con F11. F11 spegne le sagome, ma non il segno che la mappa lascia per farle comparire: la differenza che vedi è quasi tutto il costo, non proprio tutto. **[TUA]**

2. **Nella folla le sagome si fondono.** Dietro la parete, tanti nemici insieme diventano una macchia viola sola coi puntini rossi. Dove due nemici nascosti si sovrappongono, si vedono gli occhi di **uno solo**, e non sempre del più vicino. La tua regola dice "occhi sempre rossi": **ti va bene così, o gli occhi di tutti devono stare sopra al viola?** Farlo costerebbe probabilmente un altro disegno di tutta l'orda: non l'ho provato. **[TUA]**

   Una cosa più piccola: l'occhio rosso sulla sagoma comprende anche un po' del suo bagliore, quindi è un filo più grande dell'occhio vero. Senza, sulla sagoma piatta sembrerebbe più piccolo di quello di un nemico in vista. Si cambia con un numero solo. **[TUA]**

3. **L'élite battuto che torna piccolo non ha la sagoma viola.** È una cosa nuova, arrivata nel gioco mentre costruivo questo passo: quando è a terra lo disegna l'orda, e la sagoma ce l'ha; da quando comincia a rimpicciolire lo disegna un altro sistema, e dietro una roccia è nascosto e basta. **Te l'ho chiesto e aspetto la risposta.** Aggiungerla è un lavoro piccolo. **[TUA]**

4. **Il radar.** I colori sono provvisori: acqua grigio-azzurra, rocce color terra chiara. Le rocce dovevano essere grigie, ma sul radar nuovo, che è di pietra, sparivano. Due cose si leggono male: i **massi sono puntini di circa 6 pixel**, e la **tua freccia copre** quello che ha sotto (in mezzo a un guado riempie il varco). I guadi li ho disegnati della loro forma vera, non più larghi. **[TUA]**

5. **Un nemico libero dietro tanti nascosti può non essere visto.** Prima di tirare, il mostro guarda al massimo gli 8 nemici più vicini. Se sono tutti e 8 dietro la roccia, tira alla roccia anche se un nono, più lontano, era libero. Guardarne di più costa. *È un numero solo:* `shot_tests_most`. **[TUA, giocando]**

6. **Needlestorm guarda prima dove miri.** Se attorno al punto mirato ci sono solo nemici nascosti, gli aghi vanno lì, e non passano a uno colpibile vicino a te. Farli passare sarebbe una regola nuova. **[TUA]**

7. **Le creature evocate lasciano la preda troppo lontana.** Se il giro è più lungo di quanto possono ancora camminare prima di sparire, ne scelgono un'altra. Verso la fine della loro vita rinunciano quindi un po' prima. **[TUA]**

8. **Davanti al guado la ressa resta.** Con 1000 nemici il quadretto più pieno ne ha da 8 a 10, secondo il caso. Non è il mucchio di prima (nello stesso controllo erano 101 e crescevano): quella ressa c'era già, e non cresce col tempo. Nel piano mi ero dato 8 come limite; era un numero tirato a indovinare e l'ho portato a 12. **[TUA, se la ressa ti dà fastidio]**

## Le altre scelte, più interne

9. **Il mucchio: come si corregge.** Prima, di due nemici addosso l'uno all'altro si spostava sempre il più lontano da te. Se dietro aveva un muro non poteva, e si schiacciavano. Ora, se il muro gli toglie più di metà della spinta, si sposta l'altro, e così indietro di fila in fila. **Al massimo per 30 file**, poi l'effetto si spegne: senza un limite, una folla che ha toccato un muro una volta resterebbe più stretta per sempre, anche in campo aperto. Costo se è sbagliato: è un numero nei dati.
10. **Costruite, misurate e tolte.** Il piano aveva altre due cose. Una regola per chi è lontanissimo da te: non aiutava, e con 2000 nemici il mucchio era più alto con lei (18) che senza (11). E un tetto ai conti della folla quando un punto è strapieno: dopo la correzione nessun punto è mai così pieno, quindi costava e non serviva. Non ci sono più. Costo: se un giorno si formasse un mucchio strano, il gioco rallenterebbe come in K4a.
11. **Il conto dei nemici oggi è più leggero di prima, ma non per merito della correzione.** Quella da sola costa dal 5 al 9 per cento in più con 300 nemici fermi al guado, perché la folla sta più vicina a te. L'ho recuperato togliendo lavoro inutile nel conto comune: ci guadagnano anche arena e brughiera, senza che cambi un numero.
12. **Lo spigolo: una cosa del piano era sbagliata.** Ti avevo scritto che la correzione valeva "per domatore, mostri, nemici ed evocati". **Per i nemici no**: il loro passo usa altri conti. L'ho misurato: all'angolo fra riva e guado possono accorciare, in un fotogramma, al più di 0,04 unità se camminano soltanto e di 0,22 se la folla li spinge; mai attraverso l'acqua o la pietra. Ho preferito non toccare il passo di tutta l'orda. Vale per te, i tuoi mostri e le creature evocate. Un effetto piccolo: per entrare in un guado di sbieco ora serve un'angolazione di 1 o 2 gradi più decisa.
13. **La prova delle sagome è riuscita**, quindi ho cambiato tecnica anche per le tue sagome chiare. Ora è la mappa a lasciare un segno dove copre, e la sagoma compare solo lì. L'aspetto è lo stesso.
14. **Prima vengono i tuoi.** Dove un tuo mostro e un nemico nascosti si sovrappongono, vince la sagoma chiara.
15. **La strada delle creature evocate** si cerca con un metodo diverso da quello del piano: con quello, in una prova su tre la strada c'era e non la trovavano. E se ne cerca una sola per fotogramma, fra tutte: di più dava scatti.
16. **Il ramo principale è entrato a metà lavoro**, con l'interfaccia nuova. Il disegno del radar l'ho rifatto sopra il radar di pietra. **È entrato una seconda volta a lavoro finito**, con gli otto mostri nuovi, i frutti e le carte rifatte: ho dovuto adattare solo la domanda "chi posso colpire" (ora la usano in due) e due controlli. I nemici nuovi hanno già la loro sagoma viola, e il barracuda sceglie già chi può colpire. Una cosa resta da decidere: **coi frutti, i colpi che saltano da un nemico all'altro, che inseguono, che riappaiono altrove, che aspettano attorno a te e poi scattano, e quelli presi in prestito da un compagno scelgono chi colpire senza guardare le rocce**: possono andare verso uno nascosto e fermarsi lì. Oggi i frutti si mangiano solo dal pannello di prova. **[TUA, quando i frutti entrano nel gioco]**

## Le misure

**Quanto lavora il computer per muovere i nemici**, in millesimi di secondo a fotogramma, su questa macchina (un fotogramma a 60 fps ne dura 16,7). "Prima" è il gioco di oggi senza K4b.

| Nemici | Dove | Tu fermo: prima → ora | Tu che corri: prima → ora |
|---|---|---|---|
| 300 | alla partenza | 1,42 → 1,19 (-16%) | 1,38 → 1,17 (-15%) |
| 300 | al primo guado | 1,61 → 1,55 (-4%) | 1,63 → 1,52 (-6%) |
| 1000 | alla partenza | 4,32 → 3,68 (-15%) | 4,31 → 3,66 (-15%) |
| 1000 | al primo guado | 5,45 → 5,02 (-8%) | 5,53 → 5,18 (-6%) |
| 2000 | alla partenza | 8,68 → 7,52 (-13%) | 8,70 → 7,49 (-14%) |
| 2000 | al primo guado | 10,63 → 9,95 (-6%) | 11,03 → 10,28 (-7%) |

**Fermo un minuto al primo guado**, dove nasceva il mucchio:

| Nemici | Tu fermo: prima → ora | Poi, quando corri: prima → ora | Quadretto più pieno, ora |
|---|---|---|---|
| 1000 | 5,89 → 5,25 (-11%) | 6,83 → 5,25 (-23%) | 7 |
| 2000 | 17,2 → 10,2 (-40%) | **34,7 → 10,2 (-70%)** | 11 |

Con le regole di prima, misurato durante il lavoro, il quadretto più pieno arrivava a 74 con 1000 nemici e a 388 con 2000. (Più su ho scritto 101, sempre con 1000: sono due prove diverse dello stesso caso. 101 viene dal controllo automatico, 74 dalla prova che misura i tempi.) Con 2000 nemici, quando ti rimettevi a correre, il solo conto dei nemici non stava più in un fotogramma; ora ci sta.

- **Obiettivi del piano: raggiunti.** Il costo non doveva salire di più del 10%: è sceso ovunque. Con 1000 nemici fermi un minuto, negli ultimi 10 secondi non doveva crescere di più del 25%: cresce del 7%, al peggio del 10%.
- **Come ho misurato.** I due giochi a turno, uno subito dopo l'altro, quattro volte ognuno; di ogni prova il valore di mezzo. Con 2000 nemici per un minuto una prova sola per parte.
- **Una riga l'ho rifatta.** Con 300 nemici al guado, mentre corri, le prime quattro prove dicevano +27%: in due la macchina andava a rilento. Prima di guardare altro ho deciso di farne altre dodici per parte e di contarle tutte e sedici. Il -6% viene da lì.
- **Le creature evocate** costano di più. Con 300 nemici tutti irraggiungibili, 13 creature chiedono circa 0,5-0,7 millesimi. **Con 1000 circa 1 di media, con punte da 4 a 6, e fino a 8 se la folla cammina.** Misurato durante il lavoro, non rifatto adesso.
- **La domanda "chi posso colpire"** costa al massimo 0,15 millesimi, quando i nemici più vicini sono tutti nascosti. Anche questo è misurato durante il lavoro.
- **Le sagome:** qui il disegno lo fa il processore, non una scheda video, quindi è solo un indizio. Con 300 nemici in vista, accese costano il 13% in più di disegno in campo aperto e il 9% dietro la parete. L'ultimo ritocco, fatto unendo il ramo principale, non le ha rese più pesanti: prima era uguale. **Il numero vero è il tuo, con F11.**

**Quanti nemici a schermo**, in media, in tre partite automatiche di cinque minuti per posto:

| Dove sta il domatore | Canyon | Colline | Canyon rispetto alle colline | In K4a |
|---|---|---|---|---|
| Fermo alla partenza | 15,9 | 15,6 | 102% | 94% |
| Fermo contro il torrente, lontano dai guadi | 8,8 | 16,2 | **54%** | 67% |
| Fermo contro il bordo | 13,5 | 12,7 | 107% | 109% |
| Fermo accanto al primo guado | 15,3 | 15,6 | 98% | 91% |
| Fermo accanto al secondo guado | 16,0 | 15,2 | 105% | 114% |
| Che cammina | 12,4 | 14,7 | 84% | 81% |

Quasi dappertutto è come sulle colline. **Contro il torrente no: il 54%**, e in K4a era il 67%. Nel canyon i nemici sono quelli di prima (8,8 contro 8,9): sono le colline ad averne di più, 16,2 contro 13,4, e nel frattempo il gioco è cambiato. Quale cambiamento sia non l'ho cercato. Dopo cinque minuti nessun nemico è rimasto a più di 40 unità da te, in nessuna partita.

**I controlli.** Quelli del canyon sono 372, tutti a posto: prima di K4b erano 294. A posto anche il forno della mappa (26) e la vetrina (50). Tre partite automatiche: il canyon e l'arena intere, vinte; la brughiera breve. In tutte e tre i menu aperti ogni tanto, senza errori. I controlli delle sagome guardano anche se un pixel esce dal posto giusto: per un élite battuto steso dietro la parete ne escono 3 su 207.664, dentro il limite (uno ogni diecimila). Nella partita intera del canyon ogni posizione di domatore, mostri, nemici ed élite è stata controllata a ogni fotogramma: nessuno è mai stato dentro un ostacolo. In un'altra partita con Sproutlings e Shadow Brood ho guardato 262.493 pose di creature evocate: nessuna fuori posto.

**Quattro controlli rossi, che non vengono da qui.** Falliscono allo stesso modo nel gioco senza K4b: uno sull'inquadratura di Skybolt nella raffica, sempre (resta in vista 0,37 secondi invece di 0,5); due sulle mosse a due scheletri e uno sulla passiva Pesca a strascico, ogni tanto. Non li ho toccati.

**Un difetto trovato, non corretto.** Se la telecamera gira mentre un élite battuto cade accanto all'acqua o a una roccia, il piccolo che aspetta il patto può finire con i piedi dentro, di un'unità al massimo. L'ho provato apposta: a telecamera ferma non succede mai, girandola succede a un corpo su tre fra quelli battuti proprio sulla riva. In due partite automatiche su diciotto, col domatore fermo contro il torrente, si è visto anche in piccolo: il corpo ha sporto sull'acqua di 0,16 al più mentre rimpiccioliva; poi il piccolo era al posto giusto. Lì credo che a girare la telecamera sia stata la raffica: lo deduco dai numeri, non l'ho visto. **Succede uguale nel gioco senza K4b**: viene dall'incontro fra il canyon e l'élite che torna piccolo. In brughiera e arena non ci sono ostacoli così; nel Bosco non l'ho guardato. Il patto si dovrebbe raggiungere lo stesso, perché il suo cerchio (1,8) è più largo: l'ho letto nei numeri, non provato. Si corregge con poco, in un passo suo.

**Rifatto in breve dopo la seconda unione** (300 e 2000 nemici al primo guado, quattro prove per parte, contro il gioco di oggi con i mostri nuovi): -4% e -7% con 300, -7% e -9% con 2000. I controlli del canyon e una partita automatica intera sono tornati a posto; vetrina, arena intera, Bosco e colpi legati non li ho rilanciati.

## Cosa si vede nelle foto

Ho fatto girare la partita vera, mettendo io nemici e mostri nei posti giusti, e ho guardato le foto una per una.

- **Il guado con 1000 nemici, dopo un minuto.** Metà sono passati e ti stanno attorno; gli altri premono verso il guado, in un ventaglio unico. Nessun grumo. Si legge male una cosa: con mille nemici addosso il domatore sparisce sotto le icone colorate, e i puntini coprono il guado sul radar.
- **Piumetea accanto alla parete.** Un nemico è di là dalla pietra, a 7,2 unità; uno libero è a 7,4. I colpi vanno dritti a quello libero. Rifatto accanto a due massi: lo stesso.
- **Le creature evocate attorno a un masso.** Quattro germogli partono insieme: due passano da una parte, due dall'altra, e si ritrovano sulla preda dopo due secondi. **Al guado** passano in fila sull'orlo più vicino, senza toccare l'acqua fonda.
- **Il radar:** il torrente si legge subito, e il varco dei guadi anche. La parete è un arco color terra. I massi sono puntini: si vedono solo cercandoli. In mezzo a un guado la tua freccia riempie il varco, e con la folla addosso i puntini coprono tutto.
- **Le sagome viola:** con pochi nemici si riconosce ognuno, e la sagoma continua il corpo senza stacchi. Con tanti diventano una fascia viola coi puntini rossi. Con la telecamera bassa sono quasi tutti coperti, e la sagoma chiara del tuo mostro si vede bene lì in mezzo. Nel Focus il velo scuro le spegne un po', ma restano.

## Cosa resta aperto

- **La scritta sopra l'élite battuto**, che con la telecamera girata finisce di fianco al corpo. Succede in tutto il gioco. È un passo a parte e vuole una tua scelta.
- **La calma vicino al torrente**: col domatore fermo lì, lontano dai guadi, a schermo ci sono poco più della metà dei nemici delle colline (54%). Te l'avevo già detto in K4a, e la regola delle nascite non l'ho toccata. Se ti sembra troppo calmo: si può allungare il giro permesso, o farne nascere di più quando sei contro l'acqua. **[TUA]**
- **Una riga di `docs/DESIGN.md` da aggiornare col tuo sì**: dice ancora che nel canyon la telecamera va da 35 a 50 gradi. Da quando hai detto "Metti il 20-70" non è più vero.
- **L'élite battuto sulla riva mentre giri la telecamera** può finire con i piedi nell'acqua o nella pietra. C'era già: è spiegato in fondo alle misure.
- **Una pianta o un osso davanti a chi è nascosto** lascia un buco nella sagoma, come prima.
- **La partita automatica** cammina dritta e non sa girare attorno agli ostacoli. È il passo K5.
- **Restano da K4a**, piccole: le dodici scelte di quel passo aspettano ancora un tuo parere. E quando tanti nemici che fluttuano cadono sull'acqua nello stesso istante, quel fotogramma pesa: in K4a, fino a 11 millesimi per 35 nemici. Se senti uno scatto lì, dimmelo.
- **Il tuo giudizio giocando** su K3b, K4a e sul canyon a 20-70 gradi manca ancora.

## Come provarla

1. Apri il progetto in Godot e premi **F5**.
2. Dal titolo premi **N** (oppure "Modalità", poi "Canyon"). Aspetta che si apra "Chi viene con te?".
3. Premi **Z** (Specialista), poi **4**, **5**, **6** (Germolo, Piumetea, Voltino), poi **Invio** tre volte. Piumetea è il colibrì, Voltino il lemure.
4. Non muovere il mouse finché non sei arrivato: i tasti qui sotto valgono con la telecamera dritta. Quando salgono di livello scegli una carta e continua.
5. Per ricominciare: **R**, poi **S** e **Invio** per dire di sì (a partita finita basta **R**).

Dove c'è scritto "fatto" ho percorso io quei tasti, partendo dal titolo, e ho guardato le foto. Nelle mie prove di solito il domatore veniva curato: a te può andare peggio. Se cadi, **R**.

| Cosa fare | Cosa dovresti vedere |
|---|---|
| **Le sagome viola.** Tieni **S** per 2 secondi, **D** per 7 (passi il guado), **W** per 6, **D** per 2, **W** per 1: sei contro la parete bassa. Premi **F2** due volte e aspetta 5 secondi. Poi porta il mouse a destra finché hai fatto mezzo giro, e un poco in su. *(fatto)* | Ora la parete è fra te e la telecamera. I nemici coperti dalla pietra sono viola, piatti, con gli occhi rossi. Tu e i tuoi mostri siete chiari, sopra al viola |
| Sempre lì, premi **F11**, poi di nuovo **F11**. *(fatto)* | Le sagome spariscono tutte, e tornano |
| **Il radar.** Riparti. **S** per 2 secondi, poi **D** per 4: il guado, più chiaro, è davanti a te a destra. Guarda in alto a destra. *(fatto)* | Il torrente è una striscia azzurra, e si interrompe dove c'è il guado. Vai verso la parete: è un arco color terra. I massi sono puntini, vanno cercati |
| **La folla al guado.** Sempre lì, premi **F2** tre volte e aspetta. | Passano stretti nel guado e ti vengono addosso, senza ammassarsi in un angolo lontano. Il mucchio di prima si vedeva solo con 1000 nemici e un minuto fermo: giocando cadi molto prima. L'ho provato con un domatore che non cade |
| **Chi colpiscono Piumetea e Voltino.** Mettiti con un masso o la parete da un lato e pochi nemici attorno. Guarda i colpi che volano | Vanno ai nemici liberi, non alla pietra. Se sono tutti dietro la pietra tirano lo stesso, e il colpo si ferma lì |
| **Le creature evocate.** Germolo impara **Sproutlings** quando **50 nemici sono caduti sui suoi rovi**, le piante che si lascia dietro. Non dipende dal tempo: bisogna farseli correre dietro. I passi sono scritti sotto la tabella. *(fatto)* | I germogli verdi corrono lungo la parete, girano attorno alla punta e mordono i nemici dall'altra parte. Non restano fermi contro la pietra |

**Le creature evocate, passo per passo.** Tieni la telecamera dritta: non toccare il mouse fino al passo 6.

1. Riparti. **S** per 2 secondi, **D** per 7 (passi il guado), **W** per 6. Sei accanto alla punta sinistra della parete.
2. Premi **F2** una volta sola: arrivano 100 nemici.
3. Cammina in quadrato senza fermarti: **D**, **S**, **A**, **W**, 2 secondi l'uno, e ricomincia. I nemici ti inseguono e calpestano i rovi.
4. Intanto si aprono delle schermate. Se è una carta, scegline una che **non** sia "Mossa nuova". Se Germolo o un altro può imparare una mossa, **rifiuta** (**3**), finché esce **Sproutlings**: quella **imparala** (**1**). Nelle mie prove usciva dopo 17-32 secondi di quadrato.
5. Appena l'hai imparata, torna alla punta sinistra e passa dall'altra parte della parete: **W** poco più di un secondo, **D** poco più di un secondo, poi **S** finché tocchi la pietra. I nemici che ti inseguivano restano di là.
6. **Subito** apri il Focus (**Spazio**), premi **F** (Sproutlings, la quarta mossa di Germolo), porta il mouse sui tuoi piedi e **clicca**. Richiudi con **Spazio**.

Ho fatto questi passi dal titolo, con tasti e mouse e senza cure. Per il quadrato e per il giro attorno alla parete guardavo dov'ero e correggevo, come farai tu. **Sproutlings è uscita sempre, 22 volte su 22, e non sono mai caduto prima di lanciarla.** Lanciandola subito, 9 volte: **6 volte i germogli hanno doppiato la punta**; le altre 3 no. In due sono andati verso la punta e hanno trovato nemici prima di girarla; in una, per quasi tutto il tempo, due germogli su tre sono rimasti fermi vicino al domatore. Se ti capita, aspetta che si ricarichi (circa 14 secondi), rifai il giro della punta e riprova. Questo secondo lancio non l'ho provato. **Non premere altri F2** prima di lanciarla: con tanti nemici dalla tua parte i germogli mordono quelli. Il passaggio dal guado così non l'ho visto: lì hanno sempre trovato nemici dalla loro parte. Quello l'ho visto solo mettendo io creature e preda.

**Gli fps, la cosa che mi serve di più.** Si leggono con **F1**.

1. In Godot apri **Progetto > Impostazioni del progetto**, cerca **V-Sync Mode** e mettilo su **Disabled**. Se no il gioco si ferma agli fps del monitor e un calo piccolo non si vede. Alla fine rimettilo com'era.
2. In mezzo al campo, senza rocce davanti, premi **F2** tre volte (300 nemici). Leggi gli fps, premi **F11**, rileggili. Con le sagome accese guarda anche un'altra cosa: **qui, senza rocce davanti, nessun nemico deve diventare viola**. Se ne vedi uno, dimmelo: su una scheda video vera non l'ho potuto provare.
3. Riparti, vai alla parete come nella prima riga della tabella, premi **F2** tre volte, gira la telecamera. Leggi gli fps, premi **F11**, rileggili.
4. Scrivimi i quattro numeri: campo aperto con e senza sagome, parete con e senza.

Leggi in fretta e poi **R**: con 300 nemici addosso si cade presto. Nel pannello Output di Godot leggi "Sagome: spente" o "Sagome: accese".

**C** torna alla scelta della squadra del canyon; mentre giochi chiede conferma, come **R** (**S** e **Invio**). **Esc** apre la pausa, da cui si torna al titolo.
