# Parole della scheda

*Copia della wiki delle mosse, deciso con Davide il 2026-12-25/26. Non si corregge a mano: vedi [LEGGIMI](LEGGIMI.md).*

## Danno

C’è già nel gioco

Quanta vita toglie una mossa.

### Da cosa dipende

- La mossa: ognuna ha il suo danno di partenza.
- Chi la usa: la Potenza lo moltiplica. È una delle statistiche.
- Contro chi: sulla debolezza aumenta, su una resistenza si dimezza.
- Cosa c’è già: uno stato come Armatura rotta, o il nemico a terra, lo aumentano.

### Danno diretto e danno nel tempo

Il danno diretto arriva subito. Quello nel tempo arriva dopo, per esempio con la bruciatura. Quando una scheda dice “Danno: no”, parla di quello diretto.

---

## Elemento

C’è già nel gioco

La forza di cui è fatta una mossa, un mostro o un nemico. Ce ne sono otto.

L’elemento lavora in due modi:

- contro il nemico, con debolezze e resistenze;
- fra i compagni, con segno e reazioni.

### Gli otto elementi

| Elemento | Le sue mosse | Il suo stato |
| --- | --- | --- |
| Fuoco | danno che continua, zone che restano, scatti | Bruciatura |
| Acqua | cura, protezione e controllo | Rallentato |
| Terra | terreno, colpi dal basso, nemici mandati a terra | Sbilanciato |
| Natura | cose che si moltiplicano e durano, creature evocate | Indebolito |
| Aria | velocità e colpi su un bersaglio solo | Confuso |
| Fulmine | ricariche brevi e danni ad area | Carico |
| Metallo | colpi precisi su un punto o una linea, trappole | Armatura rotta |
| Corruzione | danno alto, ma a doppio taglio | Corrotto |

### Quando una mossa non ne ha

Una mossa senza elemento non sfrutta debolezze, non lascia segni e non fa reazioni. Succede alle mosse che non toccano i nemici, come Riparo, e a Spallata e Buca.

---

## Debolezza e resistenza

C’è già nel gioco

Ogni elemento teme due elementi e ne sopporta altri.

### Cosa succede

| | |
| --- | --- |
| Colpo sulla debolezza | Più danno. Se è una mossa, manda a terra un nemico comune e riempie una tacca di Squilibrio a élite e boss |
| Colpo su una resistenza | Metà danno, e non manda mai a terra |
| Tutto il resto | Danno normale |

### La tabella

| Elemento | Debole a | Resiste a |
| --- | --- | --- |
| Fuoco | Acqua Terra | Natura Aria Metallo |
| Acqua | Fulmine Terra | Fuoco Metallo |
| Terra | Natura Aria | Fuoco Fulmine Acqua |
| Natura | Fuoco Metallo | Terra Corruzione |
| Aria | Fulmine Fuoco | Terra Corruzione |
| Fulmine | Terra Metallo | Acqua Aria |
| Metallo | Fuoco Acqua | Natura Fulmine |
| Corruzione | Natura Aria | niente |

Vale anche al contrario: quando élite e boss colpiscono i mostri, contano gli elementi dei mostri.

La Corruzione non è forte contro nessuno.

---

## Segno

C’è già nel gioco

La traccia dell’elemento che un colpo lascia sul nemico.

Dura pochi secondi. Da solo non fa niente: serve a far scattare una reazione.

### Le regole

- Un nemico porta un segno solo: quello nuovo prende il posto del vecchio.
- Lo lasciano sia gli attacchi base sia le mosse che colpiscono.
- Quando scatta la reazione, il segno si consuma.

### Segno e stato

Non sono la stessa cosa. Il segno è una traccia che aspetta un secondo elemento; lo stato è un disturbo che lavora da solo.

### L’eccezione

Ripple bagna a fondo: il suo segno resta anche dopo la prima reazione, e ne fa scattare una seconda.

---

## Reazione

C’è già nel gioco

Quello che succede quando due elementi diversi si incontrano sullo stesso nemico.

### Come scatta

- Un colpo lascia il segno del suo elemento.
- Una mossa di un altro elemento colpisce quel nemico.
- Scatta la reazione della coppia, e il segno si consuma.

L’ordine non conta. Gli attacchi base lasciano il segno ma non fanno scattare niente.

Quanto è forte, proposta decisa: conta la coppia. Cresce con l’Affinità di tutti e due i mostri, chi lascia il segno e chi la fa scattare.

### Le 28 reazioni

Nel duello ogni reazione fa uno scoppio di danno e può lasciare uno di questi effetti: vulnerabile (il boss prende più danno), bruciatura (perde vita nei turni dopo), frastornato (il suo primo attacco dopo fa meno male).

| Coppia | Reazione | Nell’orda | Nel duello |
| --- | --- | --- | --- |
| Fuoco Natura | Incendio | le fiamme saltano ai nemici vicini | bruciatura |
| Fuoco Aria | Vampata | l’area della mossa si allarga | bruciatura |
| Fuoco Acqua | Vapore | una nube dove i nemici perdono di vista il domatore | frastornato |
| Fuoco Metallo | Fusione | i nemici vicini restano saldati in un blocco lento | frastornato |
| Fuoco Terra | Vetrificato | il nemico diventa di vetro: con poca vita va in frantumi | vulnerabile |
| Fuoco Fulmine | Detonazione | la bruciatura esplode tutta insieme e prende i vicini | bruciatura |
| Acqua Metallo | Ruggine | gli stati che ha addosso durano il doppio | vulnerabile |
| Acqua Fulmine | Corrente | resta una pozza elettrica che dà la scossa | bruciatura |
| Acqua Terra | Sabbie mobili | una zona dove i nemici affondano e perdono vita | frastornato |
| Acqua Natura | Fioritura | spuntano fiori: il domatore li raccoglie e prende Focus | solo danno |
| Acqua Aria | Risacca | la mossa si ripete un attimo dopo, gratis | solo danno |
| Terra Natura | Radici | il nemico diventa un albero: fermo, e blocca gli altri | frastornato |
| Terra Aria | Tempesta di sabbia | un vortice si sposta da solo e trascina i nemici | frastornato |
| Terra Fulmine | Folgorite | un pilastro di vetro colpisce da solo chi è vicino | bruciatura |
| Terra Metallo | Filone | i nemici battuti lì danno il doppio dell’esperienza | solo danno |
| Natura Aria | Polline | una nube mette il segno di Natura sui nemici attorno | solo danno |
| Natura Fulmine | Rigoglio | zone, trappole e creature vicine ripartono da capo | solo danno |
| Natura Metallo | Innesto | il nemico combatte per la squadra per qualche secondo | vulnerabile |
| Aria Metallo | Affilatura | per qualche secondo le mosse costano meno Focus | vulnerabile |
| Fulmine Metallo | Calamita | i colpi dei mostri curvano verso di lui | frastornato |
| Fulmine Aria | Corrente ascensionale | i nemici volano in aria, poi ricadono a terra | frastornato |
| Corruzione Fuoco | Mutazione | quando muore esplode sui vicini. Prezzo: prima di morire diventa più grande e più forte | vulnerabile |
| Corruzione Acqua | Oblio | perde vita per ogni stato e segno che ha addosso. Prezzo: li perde tutti | vulnerabile |
| Corruzione Terra | Spolpato | ogni colpo gli toglie vita in più. Prezzo: diventa velocissimo | vulnerabile |
| Corruzione Natura | Escrescenza | una zona che cresce e ferisce chi ci sta dentro. Prezzo: ferisce anche il domatore | bruciatura |
| Corruzione Aria | Ritorno | i nemici attorno tornano dov’erano poco prima. Prezzo: tornano in ricarica anche le mosse usate in quei secondi | frastornato |
| Corruzione Fulmine | Fermo immagine | i nemici nella zona si fermano del tutto. Prezzo: intanto non prendono danno | frastornato |
| Corruzione Metallo | Proiettile vivo | il nemico viene scagliato e travolge gli altri. Prezzo: se passa sul domatore, colpisce anche lui | solo danno |

---

## Stato

C’è già nel gioco

Un disturbo che resta addosso al nemico per un po’.

Ogni elemento ha il suo. Altri due, stordito e terrorizzato, possono venire da qualunque elemento.

### Gli stati

| Stato | Elemento | Nell’orda | Nel duello |
| --- | --- | --- | --- |
| Bruciatura | Fuoco | perde vita nel tempo; ogni nuova mossa di Fuoco la rende più forte e più lunga | perde vita all’inizio del suo turno, di più per ogni strato |
| Rallentato | Acqua | si muove più piano | il primo attacco del suo prossimo turno fa meno male |
| Sbilanciato | Terra | il prossimo colpo di una mossa lo manda a terra, anche senza debolezza | la prossima mossa riempie una tacca di Squilibrio, anche senza debolezza |
| Indebolito | Natura | fa meno male al domatore | i suoi colpi fanno meno male |
| Confuso | Aria | colpisce chi ha vicino, anche gli altri nemici | metà dei colpi del suo prossimo attacco li prende lui |
| Carico | Fulmine | il prossimo colpo che prende fa scattare una scarica attorno a lui | ogni colpo della squadra consuma una carica e fa una scarica. Nello stesso giro ognuna è più forte di quella prima: la seconda fa il doppio, la terza il triplo, fino a cinque volte |
| Armatura rotta | Metallo | prende più danno da tutti | la squadra gli fa più danno |
| Corrotto | Corruzione | prende più danno dalla squadra, ma ne fa di più al domatore | prende e fa più danno |
| Stordito | nessuno in particolare | resta fermo e non attacca, per poco | perde un attacco, ma mai in due turni di fila |
| Terrorizzato | nessuno in particolare | scappa e non attacca | perde un attacco, ma mai in due turni di fila |

### Chi li mette

Oggi quasi ogni mossa che colpisce. Con gli scheletri nuovi li metterebbero solo i Disturbi e le mosse miste. Gli attacchi base mai.

Non è il segno, che serve solo alle reazioni.

---

## Natura del danno: fisica o magica

C’è già nel gioco

Dice quale delle due difese di un mostro riduce il colpo.

| | |
| --- | --- |
| Fisica | La ferma la Difesa. Morsi, artigli, cariche: di norma le mosse di corpo |
| Magica | La ferma la Difesa magica. Fuoco, fulmini, sguardi: di norma le mosse di elemento |
| Nessuna | La mossa non fa danno |

Oggi conta quando élite e boss colpiscono i mostri: i nemici non hanno difese. Per questo la natura di una mossa della squadra pesa poco, per ora.

Se cercavi l’elemento, è Natura.

---

## Mira, gittata e area

C’è già nel gioco

Dove colpisce una mossa, da quanto lontano e quanto è larga.

### Le mire

| | |
| --- | --- |
| Bersaglio | Un solo nemico, il più vicino al cursore |
| Linea | Parte dal mostro e va verso il cursore |
| Cono | Parte dal mostro e si apre |
| Cerchio | Un cerchio dove punti |
| Alleato | Scegli un compagno o il domatore |
| Senza mira | Agisce su chi la usa, o su tutta la squadra |

### Gittata e area

- Gittata: la distanza massima dal mostro. Cresce con la Portata.
- Area: quanto è grande la zona colpita. Cresce con l’Area.

Contano solo nell’orda: nel duello c’è un bersaglio solo e nessuno si sposta.

---

## Durata

C’è già nel gioco

Per quanto tempo resta l’effetto di una mossa.

| | |
| --- | --- |
| Subito | Succede e finisce |
| Per un po’ | Secondi nell’orda, giri nel duello |
| Finché qualcuno la usa | Resta finché scatta o si rompe, come una trappola o uno scudo |

La durata è un numero della mossa, non una statistica del mostro. Le carte possono allungarla.

---

## Peso

C’è già nel gioco

Quanto è impegnativa una mossa: leggera, media o pesante.

| | |
| --- | --- |
| Leggera | Poco effetto, costa poco |
| Media | Effetto medio, costo medio |
| Pesante | Effetto grande, costa molto; nel duello poi riposa un giro |

Nel duello il peso decide il costo in Focus. Nell’orda oggi ogni mossa costa uguale e cambia solo la ricarica.

#### Ancora da decidere

Se far dipendere dal peso anche il costo nell’orda.

---

## Ricarica e riposo

C’è già nel gioco

Quanto bisogna aspettare prima di riusare una mossa.

| | |
| --- | --- |
| Ricarica | Nell’orda: i secondi prima che la mossa torni pronta. La accorcia la statistica Ricarica |
| Riposo | Nel duello: solo le mosse pesanti saltano un giro dopo l’uso |

---

## Ruolo nel giro

C’è già nel gioco

Nel duello dice a cosa serve la mossa nel piano: prepara, spinge o chiude.

| | |
| --- | --- |
| Prepara | Lascia il boss spiazzato, distratto o logorato, fino a fine giro |
| Spinge | Fa il suo lavoro subito, senza consumare quello che trova |
| Chiude | È molto più forte se un compagno ha preparato nel modo giusto |

### Chi prepara non chiude

Una chiusura prende il suo bonus solo se a preparare è stato un altro mostro. Come funziona sta in preparare e chiudere.

Nessuna delle sette mosse comuni chiude: per ora le chiusure sono delle mosse più speciali.

---

## Aggancio

Base nuova, approvata. Non è ancora nel gioco

Quello che una mossa prepara per le altre, o quello che sfrutta.

È il pezzo che trasforma mosse singole in combinazioni.

| | |
| --- | --- |
| Prepara | Lascia qualcosa: un segno, uno stato, nemici raccolti, un compagno più forte; nel duello, il boss spiazzato, distratto o logorato |
| Sfrutta | Rende di più se trova qualcosa: un segno diverso, uno stato, il boss a terra |

Esempio: Buca prepara, Spallata sfrutta. Nelle schede sta alla voce “Si combina con”.

---

## Intervento

C’è già nel gioco

Una mossa che si può usare anche mentre il boss attacca.

Nel duello, prima di ogni attacco del boss, un mostro può usare una sua mossa per aiutare chi sta per essere colpito.

### Le regole

- Un mostro interviene una volta per turno del boss.
- Non può farlo chi è a terra.
- Riesce sempre e non costa Focus: anzi, ne ridà un po’.
- La carta dice prima come andrà a finire.

### Cosa cambierebbe

Oggi tutte le mosse hanno un Intervento. La nuova base è che ce l’abbiano solo alcune, quasi sempre di Difesa. La proposta è che ogni mostro ne abbia almeno una dall’inizio.

### Forza piena o a metà

Chi è rimasto fermo nel giro interviene a forza piena. Chi ha già agito toglie metà del danno, e anche le sue cure e i suoi scudi valgono metà. Lasciare fermo un mostro è quindi una scelta.

---

## Statistiche

C’è già nel gioco

I numeri del mostro, che rendono più forti le sue mosse.

Nel gioco oggi sono nove, da 1 a 5. La mossa ha il suo valore, la statistica lo moltiplica. La decima, l’Affinità, e quello che fanno nel duello sono decisi, ma non ancora nel gioco.

| Statistica | Nell’orda | Nel duello | In difesa |
| --- | --- | --- | --- |
| Potenza | più danno | più danno | le mosse che feriscono il boss mentre difendi fanno più male |
| Affinità (nuova) | stati, cure, scudi e potenziamenti più forti | lo stesso | le mosse che proteggono fermano di più |
| Velocità d’attacco | Attacco base più frequente | più colpi base in fila: ridà più Focus | chi ha già agito aiuta a metà; lui perde meno forza |
| Ricarica | le mosse tornano pronte prima | dopo una mossa pesante riposa meno | uguale |
| Area | zone più larghe | butta a terra il boss prima | la sua protezione vale un po’ anche per l’attacco dopo |
| Portata | arriva più lontano | sfrutta meglio le aperture | il boss lo punta meno spesso |
| Velocità di movimento | si sposta in fretta | se agisce per primo nel giro, la sua mossa è più forte | il primo attacco contro di lui lo prende di striscio |
| Vita | regge più colpi degli élite | regge più colpi del boss | uguale |
| Difesa | i colpi fisici fanno meno male | lo stesso | uguale |
| Difesa magica | i colpi magici fanno meno male | lo stesso | uguale |

Come ci siamo arrivati: Le statistiche viste da quattro mosse.

### Quanti punti ha un mostro

Somma tutti i valori di un mostro, e hai il suo totale. Oggi, con nove statistiche, gli otto mostri del gioco stanno fra 26 e 29: quasi pari, ma senza una regola.

| Mostro | Totale | Il più alto | Il più basso |
| --- | --- | --- | --- |
| Furetto | 27 | Velocità di movimento: 5 | Portata, Difesa, Difesa magica: 2 |
| Medusa | 26 | Ricarica, Area, Difesa magica: 4 | Potenza, Velocità di movimento, Vita, Difesa: 2 |
| Talpa | 29 | Potenza, Portata, Difesa: 4 | Difesa magica: 2 |
| Lumaca | 27 | Area: 5 | Potenza, Portata, Velocità di movimento: 2 |
| Colibrì | 27 | Portata: 5 | Difesa: 1 |
| Lemure | 28 | Velocità d’attacco, Ricarica: 4 | Difesa: 2 |
| Tartaruga | 27 | Potenza, Vita, Difesa: 5 | Portata, Velocità di movimento: 1 |
| Tasso | 28 | Velocità d’attacco: 5 | Portata: 1 |

Deciso: lo stesso totale per tutti e 36, diviso in modo diverso. Chi è altissimo in una cosa è basso in un’altra. Quanti punti, e come divisi: I valori dei mostri.

---

## Carte e miglioramenti

C’è già nel gioco

Le carte del passaggio di livello fanno crescere le mosse durante la partita.

| | |
| --- | --- |
| Migliorare un numero | Più danno, area, gittata o durata, o meno ricarica. Solo quello che la mossa ha |
| Cambiare la mossa | Una modifica che si prende una volta sola, per esempio “se finisce il nemico, si ricarica a metà” |

Una mossa può avere al massimo tre miglioramenti diversi. Le firme migliorano nei numeri ma non cambiano. Se sostituisci la mossa, li perdi.

Le carte scritte nelle schede sono esempi.

---

## I quattro posti

C’è già nel gioco

Un mostro porta al massimo quattro mosse.

- All’inizio ne scegli due.
- Altre arrivano salendo di livello, con un’impresa o con una carta.
- Se i posti sono pieni, la nuova ne sostituisce una, oppure la rifiuti.
- Delle due firme una resta sempre. L’altra si può togliere.

### Quanti posti sono liberi

Le mosse che porti decidono anche come cresce il mostro. Quindi ogni posto bloccato è una scelta in meno.

Deciso: una firma resta sempre, l’altra si può togliere. Scegli tu quale. Se vuoi puoi tenerle tutte e due.

| | |
| --- | --- |
| Due firme fisse, come prima | Due posti liberi. Tutti i furetti finiscono per somigliarsi |
| Una firma resta sempre, l’altra si può togliere | Tre posti liberi. È la regola scelta |
| Nessuna firma fissa | Quattro posti liberi. Un mostro può restare senza niente di suo |

#### Nel gioco

È così dal passo 5. Quando il mostro evolve e i posti sono pieni, può uscire anche la firma vecchia. Oppure premi 5, Tieni queste, e quella nuova non entra.

#### L’esempio del furetto

Riposte allena la Difesa, Flèche la Potenza. Con due firme fisse ogni furetto allena sempre quelle due. Se una si può togliere, ce ne sono di due tipi: quello che tiene Riposte e resta vicino al domatore, e quello che tiene Flèche e piomba da lontano.

### Il rovescio

- Alcune firme lavorano in coppia, come Fault Line e Undermine della talpa. Se ne togli una, perdi quel gioco. È il prezzo della scelta.

---

## Le statistiche viste da quattro mosse

C’è già nel gioco

La mossa dice cosa succede. La statistica dice quanto.

Una statistica è quanto un mostro è bravo in una cosa sola. Qui sotto ci sono quattro mosse, una per lavoro: ferire, disturbare, curare, proteggere. Per ognuna si vede cosa cambia fra un mostro che ha quel valore basso e uno che ce l’ha alto. Niente numeri, per ora.

### 1. Per ferire: Boulder Toss

Un macigno lanciato dove punti. Chi lo prende in pieno si fa malissimo, chi gli sta attorno molto meno.

Potenza bassa: il macigno fa un livido.

Potenza alta: lo stesso macigno butta giù un élite.

#### Oggi, nel gioco

| Cosa cambia | Chi lo decide nell’orda | Chi lo decide nel duello |
| --- | --- | --- |
| Quanto fa male | la Potenza | la Potenza |
| Quanto è largo il cerchio | l’Area | niente |
| Quanto lontano arriva | la Portata | niente |
| Ogni quanto torna pronta | la Ricarica | niente |

### 2. Per disturbare: Evil Eye

Fissa un nemico solo, anche da lontano: gli lascia il suo stato, e tutti gli stati che ha durano il doppio. Nessun danno.

Qui la Potenza non serve: non c’è danno. Oggi nel gioco le due immagini qui sotto sarebbero uguali. Per farle diverse c’è una statistica nuova, Affinità: quanto è forte quello che un mostro lascia, cura o protegge. I pallini sopra il nemico sono il tempo che gli stati durano ancora.

Affinità bassa: gli stati durano poco: il compagno deve sbrigarsi.

Affinità alta: durano tanto: c’è tempo per due o tre mosse.

#### Oggi, nel gioco

| Cosa cambia | Chi lo decide nell’orda | Chi lo decide nel duello |
| --- | --- | --- |
| Quanto durano gli stati | nessuna statistica | nessuna statistica |
| Da quanto lontano lo fissa | la Portata | niente |
| Ogni quanto torna pronta | la Ricarica | niente |

### 3. Per curare: Hot Spring

Una pozza d’acqua calda. Finché gli alleati ci stanno dentro, recuperano vita un po’ alla volta, tutti insieme.

Affinità bassa: una pozza tiepida: recuperi un po’.

Affinità alta: una vera cura: esci quasi nuovo.

#### Oggi, nel gioco

| Cosa cambia | Chi lo decide nell’orda | Chi lo decide nel duello |
| --- | --- | --- |
| Quanto cura | nessuna statistica | nessuna statistica |
| Quanto è larga la pozza | l’Area | niente |
| Ogni quanto torna pronta | la Ricarica | niente |

### 4. Per proteggere: Ironclad

Riveste d’acciaio chi vuoi tu, domatore o mostro. Per parecchi secondi prende metà danno. Si usa anche in difesa.

Affinità bassa: una lamina sottile: il colpo passa quasi tutto.

Affinità alta: una corazza vera: passa poco.

#### Oggi, nel gioco

| Cosa cambia | Chi lo decide nell’orda | Chi lo decide nel duello |
| --- | --- | --- |
| Quanto protegge | nessuna statistica | nessuna statistica, nemmeno in difesa |
| Ogni quanto torna pronta | la Ricarica | niente |

### Due buchi, nel gioco di oggi

Ho controllato nel gioco cosa cambia davvero ogni statistica. Mancano due cose.

#### 1. Le mosse senza danno funzionano uguali per tutti

Una statistica può farle arrivare più lontano, allargarle o ricaricarle prima. Ma quanto curano, quanto proteggono e quanto dura uno stato è quasi sempre uguale per tutti: vale lo stesso se le usa un mostro nato per aiutare o uno nato per picchiare. In questa wiki sono più di quaranta mosse. L’unica eccezione è la bruciatura, che oggi segue la Potenza.

#### 2. Nel duello cinque statistiche su nove si spengono

Contano solo Potenza, Vita, Difesa e Difesa magica. Un mostro velocissimo, o uno che arriva lontanissimo, davanti al boss è come tutti gli altri.

Tutti e due i buchi sono chiusi: le decisioni sono nella tabella qui sotto.

### Le regole

- Ogni statistica serve in tutti e due i posti, nell’orda e nel duello. È la stessa regola delle mosse.
- Ogni mossa cresce con almeno una statistica, anche se non fa danno.
- Nessuna fa due lavori insieme. Se è alta, si deve capire subito perché quel mostro è diverso.

### La statistica nuova: Affinità

Decisa: è la decima. La Potenza dice quanto fa male il colpo; l’Affinità dice quanto è forte quello che il mostro lascia, cura o protegge. Ha la sua pagina.

### Tutte e dieci, posto per posto

| Statistica | Nell’orda | Nel duello | In difesa |
| --- | --- | --- | --- |
| Potenza | più danno | più danno | le mosse che feriscono il boss mentre difendi fanno più male |
| Affinità (nuova) | stati, cure, scudi e potenziamenti più forti | lo stesso | le mosse che proteggono fermano di più |
| Velocità d’attacco | Attacco base più frequente | più colpi base in fila: ridà più Focus | chi ha già agito aiuta a metà; lui perde meno forza |
| Ricarica | le mosse tornano pronte prima | dopo una mossa pesante riposa meno | uguale |
| Area | zone più larghe | butta a terra il boss prima | la sua protezione vale un po’ anche per l’attacco dopo |
| Portata | arriva più lontano | sfrutta meglio le aperture | il boss lo punta meno spesso |
| Velocità di movimento | si sposta in fretta | se agisce per primo nel giro, la sua mossa è più forte | il primo attacco contro di lui lo prende di striscio |
| Vita | regge più colpi degli élite | regge più colpi del boss | uguale |
| Difesa | i colpi fisici fanno meno male | lo stesso | uguale |
| Difesa magica | i colpi magici fanno meno male | lo stesso | uguale |

I valori dei 36 mostri sono in I valori dei mostri.

---

## Affinità

C’è già nel gioco

Quanto è forte quello che un mostro lascia, cura o protegge.

È la decima statistica, decisa. La Potenza è per il colpo, l’Affinità per tutto il resto.

Per esempio la medusa ha poca Potenza e tanta Affinità: il suo colpo fa poco, ma la sua Hot Spring ti rimette quasi a nuovo. Il tasso è il contrario: colpisce forte, ma se cura lui recuperi poco.

### Cosa cambia, mossa per mossa

| | |
| --- | --- |
| Disturbo | Lo stato che mette è più forte |
| Cura | Ridà più vita |
| Difesa | Ferma di più |
| Potenziamento | Aiuta di più |
| Movimento | Sposta più lontano |
| Campo | La parte che non ferisce è più forte |
| Colpo | Niente, se la mossa ferisce e basta: lì conta la Potenza |

Molte mosse feriscono e lasciano qualcosa. Lì contano tutte e due: Potenza per il colpo, Affinità per quello che resta. In ogni scheda lo dice la riga “Cresce con”.

### Cosa cambia, stato per stato

| | |
| --- | --- |
| Bruciatura | Brucia più forte |
| Rallentato | Va ancora più piano |
| Indebolito | Fa ancora meno male |
| Carico | Le scariche sono più forti |
| Armatura rotta | Prende più danno |
| Corrotto | Prende più danno; quello in più che fa lui resta uguale |
| Sbilanciato, Confuso, Stordito, Terrorizzato | Durano di più: o ci sono o non ci sono, non possono essere più forti |

Ogni stato migliora in una cosa sola: o è più forte, o dura di più. Col boss resta la regola che non può perdere un attacco due turni di fila.

### Le reazioni: conta la coppia

Deciso: una reazione cresce con l’Affinità di tutti e due i mostri, chi lascia il segno e chi la fa scattare. Vale la via di mezzo fra i due.

| | |
| --- | --- |
| Tutti e due alta | La reazione è forte |
| Uno alta e uno bassa | È media, non importa chi dei due |
| Tutti e due bassa | È debole, ma scatta lo stesso |

Se la reazione fa danno, fa più danno. Se blocca o confonde, dura di più: è la stessa regola degli stati.

### Quanto, per adesso

| | |
| --- | --- |
| Affinità 100 | Tutto vale una volta e mezza. Una cura del 20% diventa del 30% |
| Da 150 in su | Vale il doppio, ed è il massimo nel duello |
| Una protezione | Ferma di più, ma non arriva mai a tutto: con 100, un −50% diventa −65% |

Nel duello le carte dicono già i numeri veri del mostro.

Quanta ne ha ogni mostro è in I valori dei mostri.

---

## Velocità d’attacco

C’è già nel gioco

Quanto un mostro è pronto a colpire di nuovo.

Nell’orda c’è già: l’attacco base parte più spesso. Nel duello vale la stessa idea: chi è veloce è subito pronto a rifarlo.

### Nel tuo turno: il colpo base

L’attacco base si sceglie al posto di una mossa, e ridà un po’ di Focus. Chi è veloce, nella stessa azione dà più colpi.

Velocità bassa: un colpo solo.

Velocità alta: tre o quattro colpi in fila. Ognuno ridà un po’ di Focus.

### Nel turno del boss: l’aiuto

Chi ha già agito nel giro aiuta a metà forza. Chi è veloce ne perde meno.

Velocità bassa: ha appena attaccato, e arriva a coprire in ritardo: ferma metà di quello che potrebbe.

Velocità alta: ha appena attaccato, ma è già pronto: ferma quasi tutto quello che potrebbe.

Resta uguale tutto il resto: ogni mostro agisce una volta per giro e aiuta una volta per turno del boss.

### Cosa ci guadagni

- Il mostro veloce ha un lavoro suo: fa girare la squadra. Per esempio il furetto dà quattro colpetti, e col Focus che torna la talpa lancia una mossa pesante.
- Un mostro veloce serve in tutti e due i turni. Puoi farlo attaccare e contare ancora su di lui per difendere.
- Uno lento ti chiede di scegliere: attacca, oppure lo tieni fermo per aiutare a forza piena.

### Il rovescio

Oggi tenere fermo un mostro è una scelta per tutti. Con uno velocissimo pesa molto meno. E il suo colpo base fa poco male: per ferire gli servono le mosse.

### Quanto, per adesso

| | |
| --- | --- |
| Colpi base | Uno in più ogni 35 punti sopra la media, al massimo 4. Ognuno di quelli in più fa un terzo del danno e ridà 3 Focus |
| Chi ha già agito | Aiuta a metà forza; con 100 al 65%, e mai oltre l’85% |

Sono numeri di prova: si cambiano giocando.

---

## Ricarica, la statistica

C’è già nel gioco

Quanto in fretta un mostro può rifare una mossa.

Nell’orda c’è già: le mosse tornano pronte prima. Nel duello decide quanto riposa una mossa pesante.

### Nel duello: il riposo

Nel duello le mosse non si ricaricano a secondi. Solo le mosse pesanti, dopo l’uso, riposano. Quanto, dipende dalla Ricarica di chi le usa.

Ricarica bassa: riposa due giri. Il pilastro di roccia torna solo al quarto.

Ricarica alta: si può rifare subito, ma il secondo di fila è più debole.

Con un valore medio riposa un giro. In difesa non cambia niente: una mossa che riposa si può usare per aiutare.

### Cosa ci guadagni

- Serve a tutti: ognuno dei 40 mostri può imparare almeno una mossa pesante.
- Il mostro con tanta Ricarica ti ripete la mossa pesante che ti serve. Quello con poca la usa una volta e deve contare: conviene tenerla per il momento giusto.

### Il rovescio

- Se non gli dai mosse pesanti, nel duello questa statistica non fa niente.

### Quanto, per adesso

| | |
| --- | --- |
| Meno di 70 | Riposa due giri |
| Da 70 a 130 | Riposa un giro |
| Da 130 in su | È pronta subito, ma la seconda di fila vale il 60%. Saltato un giro torna intera |

Al boss si arriva verso il livello 10, e lì un mostro medio ha circa 80: riposa un giro. Sono numeri di prova, si cambiano giocando.

---

## Area, la statistica

C’è già nel gioco

Quanto spazio prende quello che un mostro fa.

Nell’orda c’è già: cerchi, coni e pozze sono più larghi, e prendono più nemici. Nel duello il nemico è uno solo, e fa due cose, una per turno.

### Nel tuo turno: il boss barcolla

Una mossa sulla debolezza riempie una tacca della barra dello Squilibrio. Quando la barra è piena, il boss cade. Con tanta Area la stessa mossa riempie di più: è un colpo grande, lo prende in pieno.

Area bassa: una tacca, come oggi.

Area alta: una tacca e mezza: il boss cade prima.

### Nel turno del boss: la protezione

Oggi un aiuto vale per un attacco solo. Con tanta Area ne resta un pezzo anche per quello dopo.

Area bassa: copre il primo attacco, il secondo arriva intero.

Area alta: copre il primo, e un po’ anche il secondo.

### Cosa ci guadagni

- I mostri che nell’orda prendono tanti nemici, come la Lumaca, nel duello sono quelli che buttano giù il boss.
- Anche una mossa che fa poco male diventa preziosa, se il boss è debole a quell’elemento.

### Il rovescio

- Nel tuo turno serve solo con le mosse sulla debolezza, o con quelle che spingono. Contro il boss sbagliato conta poco.
- Il boss cadrebbe più spesso: per questo la sua barra ha due tacche in più.

### Quanto, per adesso

| | |
| --- | --- |
| Area 120 | Una tacca e mezza a colpo |
| Area 190 o più | Due tacche, il massimo |
| La protezione che resta | Con 100 un quinto, al massimo metà |

#### Da provare giocando

- Se nell’orda l’Area allarga anche le reazioni. Per ora no: le reazioni crescono con l’Affinità.

---

## Portata

C’è già nel gioco

Quanto lontano un mostro riesce a colpire.

Nell’orda c’è già: le mosse arrivano più lontano, e l’attacco base trova i nemici da più distante. Nel duello tutti stanno fermi al loro posto, e fa due cose, una per turno.

### Nel tuo turno: sfrutta le aperture

Un’apertura è un momento in cui il boss prende più danno: è a terra, ha l’armatura rotta, è corrotto, oppure un compagno ha preparato la mossa che chiude. Tutti ne approfittano già. Chi ha tanta Portata mira meglio, e ne approfitta di più.

Portata bassa: sul boss a terra fa più male, come tutti.

Portata alta: sul boss a terra fa molto più male di tutti.

### Nel turno del boss: chi punta

Il boss mira spesso a chi gli ha fatto più danno. Se quel mostro sta lontano, lo nota meno, e può scegliere uno più vicino.

Portata bassa: il tasso è vicino e ha fatto tanto danno: il boss punta lui.

Portata alta: il colibrì ha fatto più danno di tutti, ma è lontano: il boss punta il tasso.

### Cosa ci guadagni

- C’è un motivo per avere in squadra uno vicino e uno lontano: il primo attira i colpi, il secondo aspetta l’apertura.
- Un mostro fragile come il Colibrì può colpire forte senza cadere subito.

### Il rovescio

- Da solo rende poco: l’apertura gliela deve fare un compagno.
- Gli attacchi che non vanno su di lui vanno sugli altri. Con una squadra tutta lontana non cambia niente: qualcuno il boss lo punta sempre.

### Quanto, per adesso

| | |
| --- | --- |
| Portata 120 | Dalle aperture prende una volta e mezza. Un +60% diventa +90% |
| Portata 190 o più | Il doppio, il massimo |
| Il boss lo nota meno | Con 120 il danno che ha fatto pesa meno della metà |

---

## Velocità di movimento

C’è già nel gioco

Quanto in fretta un mostro si sposta.

Nell’orda c’è già: il mostro si muove più svelto nella sua zona, e i suoi scatti sono più veloci. Nel duello fa due cose, una per turno.

### Nel tuo turno: apre il giro

In un giro fai agire i mostri nell’ordine che vuoi. Se il primo è uno svelto, prende il boss di sorpresa e la sua mossa è più forte: più danno, o più effetto se non ferisce.

Velocità bassa: agire per primo non gli cambia niente.

Velocità alta: la sua mossa è più forte.

### Nel turno del boss: si scansa

Se il boss punta proprio lui, il primo attacco lo prende solo di striscio. Dal secondo in poi, intero.

Velocità bassa: prende il colpo in pieno: lo devono salvare Vita e Difesa.

Velocità alta: si sposta all’ultimo: il colpo lo sfiora.

### In cosa è diversa dalle Difese

| | |
| --- | --- |
| Difesa e Difesa magica | Valgono sempre, ma ognuna contro un solo tipo di colpo |
| Velocità di movimento | Vale contro tutti i colpi, ma una volta sola per turno del boss |

### Cosa ci guadagni

- L’ordine in cui li fai agire conta: chi mandi per primo diventa una scelta.
- Un mostro svelto e fragile, come il Furetto, ha un modo suo di sopravvivere.

### Il rovescio

- Uno solo può aprire il giro: con due mostri svelti in squadra, il secondo non ci guadagna.
- Chi apre non trova ancora niente di preparato, quindi di solito non è lui a chiudere.
- Se si mette davanti a un compagno non può scansarsi: il colpo lo prende intero.

### Quanto, per adesso

| | |
| --- | --- |
| Chi apre il giro | Con 150 la sua mossa vale il 40% in più, al massimo il 75% |
| Di striscio | Con 150 il primo attacco gli fa il 30% in meno, al massimo metà |

---

## I valori dei mostri

Gli otto mostri del gioco li hanno già. Gli altri 28 non ancora

Quanti punti ha un mostro, e come sono divisi.

Deciso: ognuna delle dieci statistiche va da 10 a 100, dove 50 è la media. Il totale è 500 per tutti.

### Perché non da 1 a 5

Con cinque gradini tanti mostri sono uguali. Oggi Furetto, Colibrì e Lemure hanno tutti 4 in Velocità d’attacco. Con la scala larga hanno 75, 70 e 65.

| Scala | Gradini | Quanto cambia un gradino |
| --- | --- | --- |
| Da 1 a 5, come oggi | 5 | il 15 o 20% in un colpo solo |
| Da 1 a 10 | 10 | circa il 10%: meglio, ma con 40 mostri tanti restano uguali |
| Da 10 a 100, quella scelta | 91 | l’1% |

### Cosa vuol dire un punto

Un punto sopra la media vale l’1% in più, uno sotto l’1% in meno.

| | |
| --- | --- |
| Potenza 50 | Il danno scritto sulla mossa |
| Potenza 75 | Il 25% in più |
| Potenza 30 | Il 20% in meno |

### La crescita si vede

Oggi il numero da 1 a 5 non cambia mai: la crescita è una percentuale a parte. Con la scala larga sale il numero stesso. Il lemure parte da 75 in Ricarica, e il numero sale a ogni livello. Come, sta in Come crescono i mostri. 100 è il massimo di partenza: crescendo si può superare.

### Chi è il migliore in cosa

| Statistica | I tre più alti | I tre più bassi |
| --- | --- | --- |
| Potenza | Squalo 85, Tartaruga 85, Barracuda 80 | Rana che medita 30, Medusa 30, Lumaca 30 |
| Affinità | Elefante d’argilla 85, Cuculo 80, Medusa 80 | Tasso 30, Talpa 30, Squalo 35 |
| Velocità d’attacco | Ghepardo 100, Scoiattolo volante 90, Tasso 90 | Rana che medita 20, Tartaruga 25, Diavolo spinoso 25 |
| Ricarica | Rana che medita 90, Lucciola 80, Lemure 75 | Gipeto 30, Martin pescatore 35, Ghepardo 35 |
| Area | Lumaca 95, Clamidosauro 85, Leone 80 | Formica corazzata 15, Gipeto 20, Ghepardo 20 |
| Portata | Colibrì 95, Falena 95, Barracuda 90 | Tasso 15, Scarabeo 15, Lombrico 15 |
| Velocità di movimento | Ghepardo 100, Furetto 95, Pipistrello 90 | Tartaruga 10, Elefante d’argilla 15, Cavalluccio 15 |
| Vita | Tartaruga 95, Cuculo 85, Diavolo spinoso 85 | Lucciola 30, Colibrì 30, Upupa 35 |
| Difesa | Tartaruga 95, Scorpione 90, Formica corazzata 85 | Colibrì 15, Lucciola 20, Falena 20 |
| Difesa magica | Diavolo spinoso 65, Coniglio 60, Medusa 60 | Casuario 20, Tasso 25, Squalo 25 |

### Gli otto già nel gioco

Ho tenuto il carattere che hanno oggi e l’ho reso più fine. Per ora vado a passi di 5.

#### Furetto

Apre il giro, si scansa, brucia. Il prezzo: sta vicino e non regge i colpi.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 45 | 75 | 50 | 45 | 30 | 95 | 45 | 30 | 25 |

#### Medusa

Cura, rallenta e blocca tanti nemici. Il prezzo: fa poco male e cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 | 80 | 45 | 70 | 70 | 55 | 30 | 35 | 25 | 60 |

#### Talpa

Colpisce forte e da lontano, regge i colpi fisici. Il prezzo: quello che lascia o protegge è debole.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 75 | 30 | 40 | 45 | 50 | 70 | 45 | 50 | 65 | 30 |

#### Lumaca

Riempie il campo; nel duello butta giù il boss. Il prezzo: fa poco male ed è lenta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 | 60 | 40 | 50 | 95 | 35 | 20 | 70 | 45 | 55 |

#### Colibrì

Aspetta l’apertura e colpisce da lontanissimo. Il prezzo: se lo prendono, cade.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 55 | 45 | 70 | 50 | 25 | 95 | 70 | 30 | 15 | 45 |

#### Lemure

Le mosse tornano presto e attacca in fretta. Il prezzo: niente in cui sia fortissimo.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 55 | 45 | 65 | 75 | 50 | 40 | 50 | 45 | 30 | 45 |

#### Tartaruga

Fa malissimo e regge tutto. Il prezzo: lentissima, arriva solo vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 85 | 50 | 25 | 40 | 45 | 20 | 10 | 95 | 95 | 35 |

#### Tasso

Fa male in fretta, da vicino, e regge. Il prezzo: aiuta poco i compagni.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 75 | 30 | 90 | 45 | 30 | 15 | 65 | 75 | 50 | 25 |

### I secondi otto

Hanno già sei valori nelle loro schede, da 1 a 5: sono partito da quelli. Vita, difese e Affinità non c’erano, e le propongo io.

#### Falena

Segna i nemici da lontanissimo. Il prezzo: il colpo in sé fa poco male, e cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 | 75 | 65 | 50 | 50 | 95 | 25 | 40 | 20 | 50 |

#### Scarabeo

Va dove brucia e prende tanti nemici insieme. Il prezzo: deve arrivargli addosso.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 55 | 45 | 45 | 45 | 75 | 15 | 65 | 50 | 75 | 30 |

#### Barracuda

Un cannone: forte e da lontanissimo. Il prezzo: attacca piano, e i suoi colpi sono stretti.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80 | 40 | 25 | 50 | 30 | 90 | 50 | 55 | 45 | 35 |

#### Sfinge

Quello che lascia dura, e le mosse tornano presto. Il prezzo: fa poco male ed è lenta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 70 | 50 | 70 | 50 | 50 | 35 | 45 | 40 | 55 |

#### Coniglio

Attacca in fretta, spaventa e corrompe. Il prezzo: zone strette, e arriva solo vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 55 | 65 | 70 | 50 | 30 | 30 | 55 | 45 | 40 | 60 |

#### Leone

Sparge i semi su tutto il campo, da lontano. Il prezzo: fa poco male ed è lento.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 | 55 | 45 | 50 | 80 | 70 | 30 | 50 | 30 | 50 |

#### Lombrico

Scarica spesso, tutto attorno al domatore. Il prezzo: arriva solo vicino, ed è lento.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 45 | 50 | 70 | 75 | 15 | 30 | 70 | 45 | 50 |

#### Squalo

Piomba addosso e spacca tutto. Il prezzo: attacca piano, e la magia gli fa male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 85 | 35 | 30 | 45 | 50 | 25 | 70 | 65 | 70 | 25 |

#### Montone

Colpisce forte e regge i colpi. Il prezzo: arriva solo vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 50 | 40 | 50 | 60 | 25 | 50 | 75 | 50 | 30 |

#### Scorpione

Il più duro dopo la tartaruga, e picchia forte. Il prezzo: è lentissimo, e attacca piano.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 75 | 50 | 30 | 45 | 55 | 30 | 20 | 70 | 90 | 35 |

#### Pipistrello

Vola dappertutto e colpisce bene. Il prezzo: prende pochi nemici alla volta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 40 | 55 | 45 | 30 | 50 | 90 | 45 | 45 | 40 |

#### Axolotl

Cura, e ha tanta vita. Il prezzo: lento, e i colpi fisici gli fanno male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 65 | 45 | 70 | 45 | 35 | 30 | 80 | 30 | 50 |

#### Cavalluccio

Da lontano, spesso, e quello che lascia si sente. Il prezzo: sta fermo, e il colpo in sé è debole.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 75 | 70 | 50 | 50 | 75 | 15 | 35 | 45 | 50 |

#### Cervo

Tuona su tanti nemici, e si sposta svelto. Il prezzo: i colpi gli fanno male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 45 | 50 | 40 | 65 | 55 | 60 | 55 | 30 | 35 |

#### Scoiattolo volante

Attacca di continuo e non sta mai fermo. Il prezzo: un colpo fisico lo stende.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 45 | 40 | 90 | 50 | 30 | 30 | 90 | 40 | 25 | 60 |

#### Clamidosauro

Il suo collare prende mezzo campo, e corre. Il prezzo: quasi non ha difese.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 50 | 45 | 55 | 85 | 40 | 80 | 35 | 35 | 25 |

#### Elefante d’argilla

Quello che lascia è il più forte di tutti, e ha tanta vita. Il prezzo: lentissimo, e fa poco male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 85 | 30 | 65 | 65 | 60 | 15 | 80 | 40 | 25 |

#### Pesce palla

Tiene i nemici lontani e regge tutto. Il prezzo: lento, e colpisce solo attorno a sé.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 60 | 35 | 40 | 65 | 20 | 40 | 75 | 70 | 45 |

#### Upupa

Un po’ ferisce e un po’ cura, su zone larghe. Il prezzo: cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 55 | 70 | 50 | 60 | 60 | 45 | 40 | 35 | 25 | 60 |

#### Formica corazzata

Una preda sola, ma le fa malissimo. Il prezzo: contro tanti nemici insieme non serve.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 55 | 45 | 40 | 15 | 20 | 60 | 60 | 85 | 50 |

#### Cuculo

Li attira tutti e ha la vita per resistere. Il prezzo: da solo non fa quasi danno.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 | 80 | 30 | 50 | 60 | 30 | 45 | 85 | 35 | 45 |

#### Martin pescatore

Un tuffo solo, fortissimo, da lontano. Il prezzo: le mosse tornano tardi, e cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80 | 35 | 40 | 35 | 45 | 85 | 85 | 35 | 30 | 30 |

#### Istrice

Punge da lontano, e chi lo colpisce si pente. Il prezzo: quasi non si sposta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 45 | 60 | 40 | 40 | 65 | 25 | 50 | 80 | 30 |

#### Lucciola

Le sue mosse tornano prestissimo. Il prezzo: la più fragile di tutti.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 45 | 65 | 60 | 80 | 55 | 50 | 45 | 30 | 20 | 50 |

#### Ghepardo

Il più veloce in tutto. Il prezzo: un nemico alla volta, e solo da vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 35 | 100 | 35 | 20 | 15 | 100 | 50 | 35 | 40 |

#### Rana che medita

Le sue mosse tornano prima di tutte, e aiuta la squadra. Il prezzo: attacca pianissimo, ed è lenta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 | 75 | 20 | 90 | 70 | 40 | 20 | 55 | 40 | 60 |

#### Gipeto

Piomba sul nemico grosso, da lontano. Il prezzo: un bersaglio alla volta, e le mosse tornano tardi.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80 | 50 | 30 | 30 | 20 | 75 | 65 | 60 | 55 | 35 |

#### Bruco di ferro

Blocca con la seta e taglia con le lame. Il prezzo: la vita è poca.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 70 | 65 | 50 | 45 | 35 | 35 | 40 | 65 | 35 |

#### Grillo lottatore

Si muove tanto e picchia forte. Il prezzo: un nemico solo, e da vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 75 | 40 | 55 | 40 | 50 | 20 | 75 | 60 | 50 | 35 |

#### Canocchia

Il pugno più svelto, e bolle che valgono. Il prezzo: corta e lenta di gambe.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 70 | 75 | 45 | 40 | 15 | 30 | 55 | 65 | 40 |

#### Casuario

Colpisce lontano e forte. Il prezzo: lascia poco, e teme gli elementi.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 35 | 45 | 45 | 45 | 75 | 60 | 60 | 45 | 20 |

#### Diavolo spinoso

Regge tutto, colpi e magie. Il prezzo: lento, e da solo ferisce poco.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 60 | 25 | 50 | 50 | 25 | 25 | 85 | 80 | 65 |

### I terzi otto

Anche questi partono dai valori delle loro schede.

#### Montone

Colpisce forte e regge i colpi. Il prezzo: arriva solo vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 50 | 40 | 50 | 60 | 25 | 50 | 75 | 50 | 30 |

#### Scorpione

Il più duro dopo la tartaruga, e picchia forte. Il prezzo: è lentissimo, e attacca piano.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 75 | 50 | 30 | 45 | 55 | 30 | 20 | 70 | 90 | 35 |

#### Pipistrello

Vola dappertutto e colpisce bene. Il prezzo: prende pochi nemici alla volta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 40 | 55 | 45 | 30 | 50 | 90 | 45 | 45 | 40 |

#### Axolotl

Cura, e ha tanta vita. Il prezzo: lento, e i colpi fisici gli fanno male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 65 | 45 | 70 | 45 | 35 | 30 | 80 | 30 | 50 |

#### Cavalluccio

Da lontano, spesso, e quello che lascia si sente. Il prezzo: sta fermo, e il colpo in sé è debole.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 75 | 70 | 50 | 50 | 75 | 15 | 35 | 45 | 50 |

#### Cervo

Tuona su tanti nemici, e si sposta svelto. Il prezzo: i colpi gli fanno male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 45 | 50 | 40 | 65 | 55 | 60 | 55 | 30 | 35 |

#### Scoiattolo volante

Attacca di continuo e non sta mai fermo. Il prezzo: un colpo fisico lo stende.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 45 | 40 | 90 | 50 | 30 | 30 | 90 | 40 | 25 | 60 |

#### Clamidosauro

Il suo collare prende mezzo campo, e corre. Il prezzo: quasi non ha difese.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 50 | 45 | 55 | 85 | 40 | 80 | 35 | 35 | 25 |

#### Elefante d’argilla

Quello che lascia è il più forte di tutti, e ha tanta vita. Il prezzo: lentissimo, e fa poco male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 85 | 30 | 65 | 65 | 60 | 15 | 80 | 40 | 25 |

#### Pesce palla

Tiene i nemici lontani e regge tutto. Il prezzo: lento, e colpisce solo attorno a sé.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 60 | 35 | 40 | 65 | 20 | 40 | 75 | 70 | 45 |

#### Upupa

Un po’ ferisce e un po’ cura, su zone larghe. Il prezzo: cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 55 | 70 | 50 | 60 | 60 | 45 | 40 | 35 | 25 | 60 |

#### Formica corazzata

Una preda sola, ma le fa malissimo. Il prezzo: contro tanti nemici insieme non serve.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 55 | 45 | 40 | 15 | 20 | 60 | 60 | 85 | 50 |

#### Cuculo

Li attira tutti e ha la vita per resistere. Il prezzo: da solo non fa quasi danno.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 | 80 | 30 | 50 | 60 | 30 | 45 | 85 | 35 | 45 |

#### Martin pescatore

Un tuffo solo, fortissimo, da lontano. Il prezzo: le mosse tornano tardi, e cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80 | 35 | 40 | 35 | 45 | 85 | 85 | 35 | 30 | 30 |

#### Istrice

Punge da lontano, e chi lo colpisce si pente. Il prezzo: quasi non si sposta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 45 | 60 | 40 | 40 | 65 | 25 | 50 | 80 | 30 |

#### Lucciola

Le sue mosse tornano prestissimo. Il prezzo: la più fragile di tutti.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 45 | 65 | 60 | 80 | 55 | 50 | 45 | 30 | 20 | 50 |

#### Ghepardo

Il più veloce in tutto. Il prezzo: un nemico alla volta, e solo da vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 35 | 100 | 35 | 20 | 15 | 100 | 50 | 35 | 40 |

#### Rana che medita

Le sue mosse tornano prima di tutte, e aiuta la squadra. Il prezzo: attacca pianissimo, ed è lenta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 | 75 | 20 | 90 | 70 | 40 | 20 | 55 | 40 | 60 |

#### Gipeto

Piomba sul nemico grosso, da lontano. Il prezzo: un bersaglio alla volta, e le mosse tornano tardi.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80 | 50 | 30 | 30 | 20 | 75 | 65 | 60 | 55 | 35 |

#### Bruco di ferro

Blocca con la seta e taglia con le lame. Il prezzo: la vita è poca.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 70 | 65 | 50 | 45 | 35 | 35 | 40 | 65 | 35 |

#### Grillo lottatore

Si muove tanto e picchia forte. Il prezzo: un nemico solo, e da vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 75 | 40 | 55 | 40 | 50 | 20 | 75 | 60 | 50 | 35 |

#### Canocchia

Il pugno più svelto, e bolle che valgono. Il prezzo: corta e lenta di gambe.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 70 | 75 | 45 | 40 | 15 | 30 | 55 | 65 | 40 |

#### Casuario

Colpisce lontano e forte. Il prezzo: lascia poco, e teme gli elementi.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 35 | 45 | 45 | 45 | 75 | 60 | 60 | 45 | 20 |

#### Diavolo spinoso

Regge tutto, colpi e magie. Il prezzo: lento, e da solo ferisce poco.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 60 | 25 | 50 | 50 | 25 | 25 | 85 | 80 | 65 |

### Gli ultimi dodici

Non avevano nessun valore: li propongo io, guardando la zona, la meccanica e le due firme.

#### Elefante d’argilla

Quello che lascia è il più forte di tutti, e ha tanta vita. Il prezzo: lentissimo, e fa poco male.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 85 | 30 | 65 | 65 | 60 | 15 | 80 | 40 | 25 |

#### Pesce palla

Tiene i nemici lontani e regge tutto. Il prezzo: lento, e colpisce solo attorno a sé.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 | 60 | 35 | 40 | 65 | 20 | 40 | 75 | 70 | 45 |

#### Upupa

Un po’ ferisce e un po’ cura, su zone larghe. Il prezzo: cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 55 | 70 | 50 | 60 | 60 | 45 | 40 | 35 | 25 | 60 |

#### Formica corazzata

Una preda sola, ma le fa malissimo. Il prezzo: contro tanti nemici insieme non serve.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 55 | 45 | 40 | 15 | 20 | 60 | 60 | 85 | 50 |

#### Cuculo

Li attira tutti e ha la vita per resistere. Il prezzo: da solo non fa quasi danno.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 40 | 80 | 30 | 50 | 60 | 30 | 45 | 85 | 35 | 45 |

#### Martin pescatore

Un tuffo solo, fortissimo, da lontano. Il prezzo: le mosse tornano tardi, e cade presto.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80 | 35 | 40 | 35 | 45 | 85 | 85 | 35 | 30 | 30 |

#### Istrice

Punge da lontano, e chi lo colpisce si pente. Il prezzo: quasi non si sposta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 45 | 60 | 40 | 40 | 65 | 25 | 50 | 80 | 30 |

#### Lucciola

Le sue mosse tornano prestissimo. Il prezzo: la più fragile di tutti.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 45 | 65 | 60 | 80 | 55 | 50 | 45 | 30 | 20 | 50 |

#### Ghepardo

Il più veloce in tutto. Il prezzo: un nemico alla volta, e solo da vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 35 | 100 | 35 | 20 | 15 | 100 | 50 | 35 | 40 |

#### Rana che medita

Le sue mosse tornano prima di tutte, e aiuta la squadra. Il prezzo: attacca pianissimo, ed è lenta.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30 | 75 | 20 | 90 | 70 | 40 | 20 | 55 | 40 | 60 |

#### Gipeto

Piomba sul nemico grosso, da lontano. Il prezzo: un bersaglio alla volta, e le mosse tornano tardi.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 80 | 50 | 30 | 30 | 20 | 75 | 65 | 60 | 55 | 35 |

#### Bruco di ferro

Blocca con la seta e taglia con le lame. Il prezzo: la vita è poca.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 60 | 70 | 65 | 50 | 45 | 35 | 35 | 40 | 65 | 35 |

#### Grillo lottatore

Si muove tanto e picchia forte. Il prezzo: un nemico solo, e da vicino.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 75 | 40 | 55 | 40 | 50 | 20 | 75 | 60 | 50 | 35 |

#### Canocchia

Il pugno più svelto, e bolle che valgono. Il prezzo: corta e lenta di gambe.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 65 | 70 | 75 | 45 | 40 | 15 | 30 | 55 | 65 | 40 |

#### Casuario

Colpisce lontano e forte. Il prezzo: lascia poco, e teme gli elementi.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 70 | 35 | 45 | 45 | 45 | 75 | 60 | 60 | 45 | 20 |

#### Diavolo spinoso

Regge tutto, colpi e magie. Il prezzo: lento, e da solo ferisce poco.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 35 | 60 | 25 | 50 | 50 | 25 | 25 | 85 | 80 | 65 |

### Il rovescio

- Due mostri con 70 e 73 sulla carta sono diversi, ma giocando non te ne accorgi. Le differenze che contano sono da 10 in su.
- Sono più numeri da leggere: per questo ci sono le barre.
- Più valori da mettere in equilibrio.

---

## Come crescono i mostri

C’è già nel gioco

Le mosse che porti decidono come cresce un mostro.

Deciso. La crescita viene da tre parti. La prima è del mostro, le altre due le decidi tu.

| | |
| --- | --- |
| Indole | Quello che è. Una statistica che cresce sempre, qualunque cosa fai |
| Allenamento | Le mosse che porti. Ogni mossa allena una statistica, a ogni livello |
| Strada | La scelta che fai quando evolve |

### Lo stesso furetto, cresciuto in due modi

Tutti e due al livello 14, stadio 3. L’indole è la stessa: la Velocità di movimento. Per semplicità il conto tiene le stesse quattro mosse dall’inizio.

#### Tutto in un colpo

Mosse: Flèche e Powder Keg allenano la Potenza, Blaze Trail la Velocità di movimento, Flame Lance la Portata. Strada: Zanna, due volte.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 221 | 78 | 108 | 83 | 78 | 102 | 256 | 78 | 63 | 58 |

#### Incendiario

Mosse: Hot Breath e Fan the Flames allenano l’Affinità, Wildfire l’Area, e la firma Riposte la Difesa. Strada: Soffio, due volte.

| Potenza | Affinità | Velocità d’attacco | Ricarica | Area | Portata | Velocità di movimento | Vita | Difesa | Difesa magica |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 93 | 206 | 108 | 83 | 167 | 63 | 167 | 78 | 102 | 58 |

Il primo in Potenza ha 221, il secondo 93. Il secondo in Affinità ha 206, il primo 78. Hanno gli stessi punti in tutto.

### 1. Indole

Ogni mostro ne ha una, scritta nella sua pagina: l’elenco è in Indole. Così resta riconoscibile, anche se lo cresci in modo strano.

### 2. Allenamento

Sulla carta di ogni mossa c’è scritto cosa allena. Quando il mostro sale di livello, ognuna delle sue quattro mosse dà 3 punti alla sua statistica.

L’elenco completo sta in Cosa allena ogni mossa.

- Al massimo due mosse contano sulla stessa statistica. Se no converrebbe sempre metterle tutte sulla Potenza.
- I punti presi restano. Puoi tenere una mossa per qualche livello solo perché allena quello che ti serve, e poi cambiarla.
- Un posto vuoto allena l’indole.

### 3. Strada

Quando un mostro evolve, il gioco si ferma già per farti scegliere la passiva. Lì scegli anche una strada fra tre, prese a caso da queste cinque.

| | |
| --- | --- |
| Zanna | Potenza e Velocità di movimento |
| Artiglio | Velocità d’attacco e Vita |
| Occhio | Portata e Ricarica |
| Soffio | Area e Affinità |
| Guscio | Difesa e Difesa magica |

### I punti

| | |
| --- | --- |
| Ogni livello | +1 a tutte e dieci, +3 all’indole, +3 per ognuna delle quattro mosse. Sono 25 punti per tutti |
| Ogni evoluzione | +10 a tutte e dieci, +25 alle due della strada. Sono 150 punti per tutti |

### Cosa ci guadagni

- Imparare una mossa diventa una scelta doppia: cosa fa adesso, e cosa diventa il mostro.
- Due partite con lo stesso mostro finiscono diverse, perché mosse e strade non escono sempre uguali.
- Nessuna pausa in più: si decide in schermate che ci sono già.

### Il rovescio

- C’è un’altra riga da leggere sulla carta di ogni mossa.
- Chi si specializza paga: il furetto della Potenza resta con 63 in Difesa. Chi sbaglia strada lo sente.
- Le differenze fra due squadre diventano grandi: l’equilibrio col boss va misurato di nuovo.

### Le altre idee che ho guardato

| | |
| --- | --- |
| Cresce per come combatte | Usi il fuoco, cresce il fuoco. Bello, ma il giocatore finisce per fare cose assurde solo per allenarsi |
| Punti da distribuire a mano | Tanta libertà, ma una pausa a ogni livello di ogni mostro |
| Traguardi | Arrivato a 150 in una statistica si sblocca qualcosa. Si può aggiungere dopo, sopra a questo sistema |

### Da dove viene

- Final Fantasy VI: le statistiche crescono secondo la creatura che hai addosso quando sali di livello. Qui al suo posto ci sono le mosse.
- Final Fantasy II: si cresce usando le cose. È famoso perché ci si può allenare picchiando i propri compagni: per questo non l’ho scelto.
- Digimon World: l’evoluzione dipende da come hai cresciuto la creatura. Da lì l’idea della strada.

---

## Cosa allena ogni mossa

C’è già nel gioco

La statistica che una mossa fa crescere quando il mostro sale di livello.

Deciso. Ogni mossa allena una sola statistica. È scritta sulla sua carta, sotto “Cresce con”. Come funziona sta in Come crescono i mostri.

### Cresce con, e Allena

Sono due cose diverse.

| | |
| --- | --- |
| Cresce con | Cosa rende forte la mossa |
| Allena | Cosa rende forte il mostro |

Wildfire cresce con la Potenza, ma allena l’Area. Se la porti, il mostro farà zone sempre più larghe; per farle anche più male ti serve un’altra mossa, che allena la Potenza.

### L’elenco

La regola è una: una mossa allena quello che fa di più.

#### Potenza

I colpi forti: Chomp, Pinpoint, Head-On, Assalto, Powder Keg, Boulder Toss, Downdraft, Skybolt, Coup de Grâce, Grave Burst, Wither, Flèche, Unfurl, Heartpiercer, Clamp Down, Ravage, Tide Cannon, Lion’s Tooth, Pile Driver, Ballast Drop, Talon Drop, Shedding Bolt, Hothead, Rekindle, Crunch Time, Deep Dive, Bolt from the Blue, Bone to Pick, Cutting Edge, Punch-Drunk, No Stone Unturned, Heads or Tails.

#### Affinità

Chi lascia uno stato o lo sfrutta: Rend, Stuzzica, Hot Breath, Fan the Flames, Sea Spray, Ripple, Tremor, Spore Burst, Sirocco, Ball Lightning, Can Opener, Miasma, Contagion, Third Eye, Doomlight, Drifting Garden, Clay Cast, Lights Out, All Wrapped Up, Face the Music, Burst Your Bubble, Thorn in the Side.

#### Velocità d’attacco

I tanti colpi piccoli: Flurry, Crystal Shower, Thorn Volley, Needlestorm, Second Wind, Thunderhead, Wing Frenzy, Stormcatcher, Last Laugh, Buried Bolt, Hair Trigger, Spare Gill, Pins and Needles, Hot Pursuit.

#### Ricarica

Le mosse leggere e svelte, o che ricaricano: Whiplash, Flare, Wind Shear, Quick Charge, Overclock, Velvet Rub, Hall of Mirrors, Deep Breath.

#### Area

Le zone larghe: Tail Sweep, Buca, Lava Flow, Wildfire, Downpour, Upheaval, Bramble Patch, Puffball, Dust Devil, Static Pulse, Caltrops, Blight, Maelstrom, Frond Fan, Blow a Fuse, Fire Lily, Khamsin, Glass Quake, Lodestone, Corona Dash, Memory Lane, Burnout, Eye of the Storm.

#### Portata

I colpi da lontano e le file lunghe: Feather Dart, Eye Beam, Flame Lance, Water Jet, Forked Lightning, Railshot, Fault Line, Coil Shot, Snout Shot, Break New Ground.

#### Velocità di movimento

Gli scatti, i salti e le spinte: Wing Buffet, Battering Ram, Grapple, Hoist, Spallata, Blaze Trail, Rogue Wave, Ground Pound, Slipstream, Flash Step, Bayonet Charge, Undermine, Heatseeker, Full Throttle, Updraft Glide, Hot Air, Empty Nest, Ringside.

#### Vita

Le cure, le creature e le prese: Feast, Latch On, Tangle, Lecca ferite, Hot Spring, Ebb Tide, Honeypot, Sproutlings, Shadow Brood, Make a Wish, Gill Tide, Full Bloom.

#### Difesa

I muri, gli scudi e le trappole: Backlash, Bodyguard, Riparo, Bubble Guard, Sinkhole, Rampart, Flytrap, Tripwire, Ironclad, Hedgehog, Riposte, Bear Trap, Gatekeeper, Hardheaded, Puff Up, Bare Bones.

#### Difesa magica

Chi spaventa, incanta o aiuta la squadra: Evil Eye, Shriek, Incoraggia, Fairy Ring, Headwind, Bloodlust, Transfix, Harbinger, Peekaboo, Grim Visage, Frill Fright, Follow the Leader, Big Mouth, Spotlight.

### Cosa può diventare ogni mostro

Con due mosse sulla stessa statistica la cresci al massimo. Dove non ha nessuna mossa, restano l’indole e la strada che scegli quando evolve.

| Mostro | Può puntarci: almeno due mosse | Nessuna mossa |
| --- | --- | --- |
| Furetto | Potenza, Affinità, Ricarica, Area, Velocità di movimento, Difesa | Velocità d’attacco |
| Medusa | Affinità, Area, Portata, Velocità di movimento, Vita, Difesa, Difesa magica | Velocità d’attacco, Ricarica |
| Talpa | Potenza, Affinità, Velocità d’attacco, Area, Velocità di movimento, Difesa | Ricarica |
| Lumaca | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa, Difesa magica | Ricarica, Portata |
| Colibrì | Potenza, Affinità, Velocità d’attacco, Area, Velocità di movimento, Difesa magica | tutte coperte |
| Lemure | Potenza, Affinità, Ricarica, Area, Velocità di movimento | tutte coperte |
| Tartaruga | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa | Velocità d’attacco, Ricarica |
| Tasso | Potenza, Affinità, Area, Vita, Difesa magica | Velocità d’attacco, Ricarica |
| Falena | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa magica | Velocità d’attacco |
| Scarabeo | Potenza, Affinità, Area, Velocità di movimento, Difesa | Velocità d’attacco, Portata |
| Barracuda | Potenza, Affinità, Ricarica, Area, Portata, Velocità di movimento, Vita | tutte coperte |
| Sfinge | Affinità, Area, Velocità di movimento, Difesa, Difesa magica | tutte coperte |
| Coniglio | Affinità, Velocità d’attacco, Area, Vita, Difesa, Difesa magica | Portata |
| Leone | Potenza, Affinità, Velocità d’attacco, Ricarica, Area, Vita, Difesa magica | Portata |
| Lombrico | Potenza, Affinità, Velocità d’attacco, Ricarica, Area, Difesa | tutte coperte |
| Squalo | Potenza, Affinità, Area, Portata, Velocità di movimento, Vita | Velocità d’attacco, Ricarica |
| Montone | Potenza, Affinità, Area, Velocità di movimento, Difesa | Velocità d’attacco, Portata |
| Scorpione | Potenza, Affinità, Area, Velocità di movimento, Difesa | Velocità d’attacco |
| Pipistrello | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa, Difesa magica | Ricarica, Portata |
| Axolotl | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa | Ricarica, Portata |
| Cavalluccio | Affinità, Area, Portata, Vita, Difesa, Difesa magica | Velocità d’attacco, Ricarica |
| Cervo | Potenza, Affinità, Velocità d’attacco, Area, Velocità di movimento, Vita, Difesa magica | Portata |
| Scoiattolo volante | Potenza, Affinità, Velocità d’attacco, Area, Velocità di movimento | Ricarica |
| Clamidosauro | Potenza, Affinità, Ricarica, Area, Velocità di movimento, Difesa magica | Velocità d’attacco, Portata |
| Elefante d’argilla | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa, Difesa magica | Velocità d’attacco, Ricarica |
| Pesce palla | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa | Velocità d’attacco |
| Upupa | Potenza, Affinità, Area, Velocità di movimento, Vita | tutte coperte |
| Formica corazzata | Potenza, Affinità, Area, Vita, Difesa, Difesa magica | Ricarica, Portata |
| Cuculo | Potenza, Affinità, Velocità di movimento, Difesa magica | Velocità d’attacco |
| Martin pescatore | Potenza, Affinità, Ricarica, Area, Velocità di movimento, Difesa magica | tutte coperte |
| Istrice | Potenza, Velocità d’attacco, Area, Portata, Velocità di movimento, Difesa | tutte coperte |
| Lucciola | Affinità, Ricarica, Velocità di movimento, Vita, Difesa magica | tutte coperte |
| Ghepardo | Potenza, Affinità, Ricarica, Area, Velocità di movimento, Vita | Portata |
| Rana che medita | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa, Difesa magica | Portata |
| Gipeto | Potenza, Affinità, Area, Velocità di movimento, Difesa | Ricarica, Portata |
| Bruco di ferro | Potenza, Affinità, Velocità di movimento, Vita, Difesa | Velocità d’attacco, Ricarica, Portata |
| Grillo lottatore | Potenza, Affinità, Area, Velocità di movimento, Vita, Difesa magica | Velocità d’attacco, Portata |
| Canocchia | Potenza, Affinità, Area, Velocità di movimento, Difesa, Difesa magica | Ricarica |
| Casuario | Potenza, Affinità, Area, Velocità di movimento, Difesa | Ricarica |
| Diavolo spinoso | Potenza, Affinità, Area, Vita, Difesa | Portata |

### Il rovescio

- Un mostro non può diventare proprio tutto: la medusa non ha mosse che allenano la Velocità d’attacco o la Ricarica. È voluto, così i mostri restano diversi.
- Portata e Ricarica hanno poche mosse, otto o nove. Potenza ne ha quasi trenta. Se giocando si sente, si sposta qualche mossa.

---

## Indole

C’è già nel gioco

La statistica che un mostro fa crescere sempre, qualunque mossa porti.

Deciso. Ogni mostro ne ha una sola. A ogni livello le dà 3 punti, in più a quello che allenano le mosse. Come funziona il resto sta in Come crescono i mostri.

### A cosa serve

Se la crescita dipendesse solo dalle mosse, due mostri con mosse simili diventerebbero uguali. Con l’indole il furetto resta svelto anche se lo cresci da incendiario.

### L’elenco

L’ho scelta guardando la Meccanica di ognuno: è la cosa che lo rende lui.

| Indole | Mostri, e perché |
| --- | --- |
| Potenza | Talpa: scava per caricare un colpo solo Squalo: accumula pressione e la scarica Montone: più si arrabbia, più picchia Formica corazzata: le mandibole sulla preda Martin pescatore: tutto in un tuffo |
| Affinità | Medusa: blocca e cura Falena: il presagio che si avvera Elefante d’argilla: ridà quello che gli altri lasciano Bruco di ferro: la seta che chiude |
| Velocità d’attacco | Tasso: la fame che non si ferma Scoiattolo volante: si strofina e scarica di continuo Ghepardo: la corsa finché ha fiato Canocchia: un pugno dietro l’altro |
| Ricarica | Lemure: l’energia che torna Lombrico: si ricarica coi passi del domatore Lucciola: la luce che si riaccende |
| Area | Lumaca: i rovi che coprono il campo Scarabeo: più è caldo, più il colpo è grande Leone: i semi che si spargono Cervo: le corna che si allargano |
| Portata | Colibrì: il cecchino Barracuda: il cannone sul bordo Cavalluccio: guarda lontano da due parti Casuario: i sassi calciati lontano |
| Velocità di movimento | Furetto: non sta mai fermo Pipistrello: afferra e porta via Clamidosauro: corre lungo il bordo Grillo lottatore: va addosso al rivale |
| Vita | Tartaruga: fa da esca, e deve reggere Axolotl: ricresce Upupa: la cenere che diventa fiore Cuculo: li tiene tutti attorno a sé |
| Difesa | Scorpione: i pezzi di metallo addosso Pesce palla: si gonfia per difendersi Istrice: chi lo tocca si punge Gipeto: l’armatura di ossa |
| Difesa magica | Sfinge: l’enigma Coniglio: la maschera che spaventa Rana che medita: la calma Diavolo spinoso: la testa finta che regge tutto |

### Seguirla, o andarle contro

| | |
| --- | --- |
| Seguirla | Porti mosse che allenano la stessa statistica. Diventi il migliore in quella |
| Andarle contro | Alleni altro, e l’indole cresce comunque da sola. Diventi bravo in due cose |

Lo squalo che segue la sua arriva a 285 in Potenza al livello 14. Oggi il mostro più potente del gioco, la tartaruga, a quel livello equivale a circa 255: un po’ di più, ma non un altro gioco.

### Il rovescio

- Chi ha l’indole in Potenza è comodo da crescere: qualunque cosa fai, picchia. Per questo sono solo cinque, e tutti e cinque attaccano piano: hanno 45 o meno in Velocità d’attacco.

---

## Regole uguali per tutte le mosse

C’è già nel gioco

Poche regole che valgono sempre, così non serve impararle mossa per mossa.

Decise tutte, e nel gioco dal passo 5 per le mosse che ci sono già. Le mosse riviste arrivano coi passi 6 e 7. Una mossa può avere la sua eccezione, se è scritta sulla sua carta.

### Contro un élite

Su un élite, tutto quello che non è danno vale metà.

### Le altre cinque

#### 1. Quello che cresce ha un massimo

Niente può crescere per sempre in mezzo a cento nemici. Il massimo è scritto sulla carta. Vale per Flame Lance, Fan the Flames, Wildfire, Thorn Volley, Sproutlings, Forked Lightning, Shadow Brood, Doomlight, Lion’s Tooth e Cutting Edge.

#### 2. La seconda volta vale metà

Se un effetto si ripete da solo, la ripetizione vale metà. Con tanta Affinità vale di più. Vale per la mossa ripetuta da Overclock, la seconda reazione di Ripple, la crepa che si riapre di Fault Line, gli stati passati da Contagion e Shedding Bolt quando ripassa sullo stesso nemico.

#### 3. Il Focus torna una volta sola

Una mossa che ridà Focus lo ridà una volta per lancio, non per ogni nemico. E ne ridà sempre meno di quello che costa. Vale per Flare, Skybolt e Grim Visage.

#### 4. Uno stato vale chiunque l’abbia messo

Se una mossa sfrutta uno stato, conta anche quello messo da un compagno. E contano tutti, stordito compreso. Vale per esempio per Rekindle e Wind Shear.

#### 5. Le protezioni non si sommano

Due scudi sullo stesso alleato non fanno uno scudo doppio: conta il più forte. Quando finisce torna a contare l’altro, se dura ancora. Vale per Ironclad, Bubble Guard e Riparo.

### Il rovescio

- Qualche combinazione esagerata sparisce, e a volte sono le più divertenti. Per questo una firma può avere la sua eccezione, se è scritta sulla carta.

---

## Piccole scelte

Proposta. Non è ancora nel gioco

I dettagli delle mosse, decisi tutti insieme.

Sono dettagli: cosa succede in un caso particolare di una mossa. Sono tutti decisi, e ognuno è scritto anche nella scheda della sua mossa. Se giocando uno non convince, si cambia. I numeri invece non sono qui: si decidono provando nel gioco, seguendo l’ordine scritto in Come portarlo nel gioco.

#### Comuni

- Assalto. Chi combatte da lontano, come il colibrì, deve correre addosso al nemico? Abbiamo deciso che ognuno colpisca a modo suo: chi sta vicino corre, chi sta lontano tira.

#### Di corpo

- Wing Buffet. Le ali di fuoco e le ali di vento spingono uguale. Se vuoi che si sentano diverse, la mossa può lasciare il segno dell’elemento delle ali, senza danno. Deciso di no: spinge e basta, come abbiamo deciso.
- Chomp. L’Axolotl la impara solo dallo stadio 3, mentre tasso e squalo ce l’hanno dall’inizio. Abbiamo deciso di lasciarlo così: prima sorride a bocca chiusa, e i denti si vedono solo lì.
- Evil Eye. Con quale regola un occhio conta come arma: qui ho scelto quelli che brillano, che sono unici o che sono più di due. Abbiamo deciso di tenere questa regola.

#### Di Acqua

- Water Jet. Se conta anche chi è lento per sua natura, come gli élite più pesanti. Deciso di no: solo chi è stato rallentato o bloccato.
- Downpour. Ogni quanto la pioggia bagna di nuovo un nemico. Deciso: una volta sola nell’orda e una per turno nel duello, se no Ripple non serve più.
- Bubble Guard. Se chi è nella bolla può attaccare. Deciso di sì.

#### Di Terra

- Ground Pound. Se il mostro torna al suo posto da solo o resta dov’è caduto. Abbiamo deciso che torni, con calma.
- Tremor. Se il boss inciampa anche mentre fa il suo attacco speciale. Deciso di no: l’attacco speciale non si interrompe.
- Crystal Shower. Se lo scoppio ferisce anche i nemici vicini. Deciso di no: con tanti nemici insieme sarebbe troppo.
- Rampart. Se gli scudi della squadra si sommano al muro, o si consuma prima il muro. Abbiamo deciso che si consumi prima il muro, poi gli scudi.

#### Di Natura

- Bramble Patch. Se conta anche la strada che un nemico fa quando viene spinto. Deciso di sì: è la parte più divertente.
- Fairy Ring. Quanti cerchi si possono tenere insieme. Deciso: uno per mostro.
- Puffball. Se un fungo vale una spina di Thorn Volley, o se i tre insieme ne valgono una. Deciso: uno per fungo: è un bel modo di preparare la raffica di spine.

#### Di Aria

- Slipstream. Se mentre lo porta via il domatore non può essere colpito. Deciso di sì: dura un attimo.
- Slipstream. Se porta via anche i mostri della squadra. Deciso di no: nell’orda si spostano già da soli.
- Downdraft. Quanto male in più fa a chi è confuso. Nel duello oggi è quasi il doppio: abbiamo deciso lo stesso anche nell’orda.
- Needlestorm. Cosa succede se vicino non c’è un altro nemico. Abbiamo deciso che gli aghi rimasti cerchino il più vicino al domatore.
- Second Wind. Quanto corre di più il domatore. Deciso: meno dei mostri, per non perdere il controllo.

#### Di Fulmine

- Static Pulse. Come fa un nemico a “toccare” un mostro che sta lontano dal domatore. Deciso: conta chiunque gli passi vicinissimo.
- Flash Step. Se passa anche attraverso massi e muri. Deciso di sì: è un lampo, non una corsa. Sarebbe l’unica a farlo.
- Quick Charge. Se accelera anche sé stessa. Deciso di no, se no si tiene accesa da sola.
- Overclock. Se vale anche per le firme. Deciso di sì.
- Overclock. Se l’Affinità conta anche qui. Deciso di sì: la seconda volta parte da metà, e con tanta Affinità si avvicina a intera.

#### Di Metallo

- Can Opener. Se nell’orda deve prendere anche due o tre nemici vicini. Per ora resta su uno, come oggi: è la mossa contro i grossi.
- Coup de Grâce. Come sugli élite la soglia è ancora più piccola, vale anche per i guardiani. Deciso di sì.
- Caltrops. Se nel duello l’armatura del boss si rompe solo dopo il suo primo colpo, come oggi, o appena li spargi. Deciso: come oggi.

#### Di Corruzione

- Wither. Se la fetta si conta sulla vita massima o su quella che gli resta. Deciso: la massima, come oggi: è più facile da capire.
- Bloodlust. Se il danno in più vale anche per le mosse che tolgono una fetta della vita, come Wither. Deciso di no.

#### Firme

- Riposte. Quanto tempo hai per rispondere. Deciso: circa due secondi, da provare giocando.
- Undermine. Se mentre scava deve vedersi dove passa. Deciso di sì: una striscia di terra che si muove.
- Unfurl. Se strappa anche i rovi messi con Bramble Patch. Deciso di sì, come oggi con tutti i rovi della lumaca.
- Frond Fan. Se i nemici spinti devono finire sui rovi o fuori. Oggi vengono spinti lungo la foglia, quindi ci finiscono sopra. Abbiamo deciso di tenerlo così.
- Wing Frenzy. Quanti secondi il battito resta fermo. Deciso: pochi: il tempo di un Heartpiercer e qualche raffica.
- Heartpiercer. Se il battito deve restare un po’ quando il colpo finisce il nemico. Per ora no.
- Ravage. Quanto lontano può saltare. Deciso: fin dove arriva Third Eye, non di più.
- Heatseeker. Se lo scarabeo deve restare lì o tornare. Abbiamo deciso che resti: il suo posto è in mezzo ai fuochi.
- Coil Shot. Quanti anelli allo stadio 1. La scheda dice due, ma nel disegno nuovo se ne vede uno solo. Deciso: due: lo stesso anello, più luminoso.
- Tide Cannon. Se il giro in cui riposa accende anelli lo stesso. Deciso di sì: sta fermo, quindi si carica.
- Gatekeeper. Fra i boss c’è già una sfinge che fa enigmi. Abbiamo deciso che le due usino la stessa regola, così ne impari una sola.
- Last Laugh. Se il sorriso deve cominciare a calare da solo dopo un po’. Deciso di no: Peekaboo serve a questo.
- Make a Wish. Se il desiderio deve sempre curare, o se in futuro il giocatore può scegliere cosa chiedere. Abbiamo deciso che curi sempre.
- Pile Driver. Se le altre mosse di Metallo devono spendere tutta la pressione o solo una parte. Se la spendono tutta, Pile Driver resta spesso a secco. Deciso: metà.
- Ballast Drop. Quanto restano a terra i pezzi. Deciso: pochi secondi: il tempo di una raffica.
- Talon Drop. Se le prede cadute muoiono sempre. Deciso di no: prendono tanto danno, ma le più forti restano in piedi.
- Snout Shot. Nel duello quasi tutti contano delle tacche. Lui no: ha sempre due bersagli. Abbiamo deciso di lasciarlo così, è già la sua particolarità.
- Updraft Glide. Se mentre plana può essere colpito dagli élite. Deciso di sì: è lento, è il suo rischio.
- Hardheaded. Se ferma anche gli élite. Deciso di sì, ma uno alla volta.
- Spare Gill. Dallo stadio 2 le branchie sono d’acqua. Abbiamo deciso che il ciuffo staccato torni rosa: fuori dal corpo resta solo la Corruzione.
- Clay Cast. Cosa lascia se il compagno ha usato una mossa comune, senza elemento. Abbiamo deciso che l’impronta resti quella di prima.
- Memory Lane. Se contano anche i punti di trappole e aree che restano a terra. Deciso di sì.
- Puff Up. Se da gonfio può ancora spostarsi. Deciso di sì, ma piano: galleggia.
- Hot Air. Se può rimbalzare due volte sullo stesso nemico quando gli altri sono finiti. Deciso di sì.
- Crunch Time. Se contano anche i colpi delle mosse o solo gli attacchi base. Deciso: tutti e due.
- Big Mouth. Se il cuculo può continuare ad attaccare mentre lo imboccano. Deciso di sì: è un ingrato.
- Empty Nest. Se chi viene colpito da un nemico in volo può cadere a terra. Deciso di sì.
- Deep Dive. Se un élite in mezzo al banco conta come uno o come tanti. Deciso: come tanti.
- Hall of Mirrors. Se rimbalzano anche le mosse senza danno, per esempio uno stato. Deciso di no.
- Bolt from the Blue. Se gli aculei attirano anche le mosse di Fulmine dei compagni. Sarebbe bello, ma forse è troppo: da provare. Deciso di no, per ora.
- Lights Out. Se il ritmo si ferma mentre il Focus è aperto. Deciso di no: rallenta come tutto il resto, così puoi aspettare il momento.
- Burnout. Se da sfinito prende più danno dagli élite. Deciso di no: è già fermo.
- Eye of the Storm. Se le mosse dei compagni possono uscire dal ciclone senza problemi. Deciso di sì.
- Bone to Pick. Come si vedono i trofei. Abbiamo deciso che ogni osso compaia davvero addosso a lui.
- Bare Bones. Se un pezzo d’osso può fermare anche l’attacco speciale del boss. Deciso di no.
- All Wrapped Up. Se un nemico nel bozzolo può essere spinto e fatto rotolare. Deciso di sì: sarebbe divertente.
