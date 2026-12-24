# Gli otto luoghi della brughiera

*2026-12-22. Chiesto da Davide: ogni luogo con una battaglia sua. Completa `docs/PIANO_ZONE.md`. **Gli otto luoghi gli piacciono tutti** ("Mi piacciono tutti", 2026-12-22); i numeri sono segnaposto di Claude. Costruiti forma, disegno e direzioni dell'orda di tutti e otto (pezzo C1, 2026-12-23); la cosa che succede solo lì (terza colonna) è costruita dal 2026-12-24 (pezzo C2): i numeri veri sono nell'elenco `TRICKS` di `tools/moor_data.py`.*

## 1. L'idea

Finora i luoghi cambiavano solo nome e disegno. Ora ognuno ha **due cose fisse, che si imparano partita dopo partita**:

- **da dove arriva l'orda**, cioè dove conviene stare;
- **una cosa che succede solo lì**, sempre uguale, che il giocatore può girare contro i nemici.

Elemento, esercito, ostacolo e premio restano a sorteggio. Così la stessa Quercia è un posto conosciuto con un problema nuovo.

Da dove viene: in Vampire Survivors la mappa Tiny Bridge è un corridoio stretto, e basta quello a cambiare modo di giocare ([Rogueranker](https://rogueranker.com/vampire-survivors-stages/)); in Dynasty Warriors 8 una battaglia ha il suo evento solo suo, come l'allagamento di Fan Castle ([Wikipedia](https://en.wikipedia.org/wiki/Dynasty_Warriors_8)).

## 2. Gli otto luoghi

| Luogo | Da dove arriva l'orda | Cosa succede solo lì | Come si gioca |
| --- | --- | --- | --- |
| **Cerchio di pietre** | Da ogni lato, fra una pietra e l'altra | Una tecnica che tocca una pietra **riparte dalla pietra di fronte**, a metà danno | Si mira: nel Focus si cerca la linea che prende due folle |
| **Quercia folgorata** | Da ogni lato | Ogni 20 secondi un fulmine cade sulla quercia e la scossa corre tutto attorno. Tre secondi prima i rami si accendono | Si porta l'orda sotto l'albero, poi si esce |
| **Fonte calda** | Da due lati, fra le pozze | Le tre pozze eruttano a turno, e bollono prima: chi c'è sopra vola e ricade a terra | Si gira da una pozza all'altra, un passo avanti al getto |
| **Cresta di ferro** | Solo dalle due punte: è una striscia lunga e stretta | I nemici arrivano **in fila** | Avanti e indietro, coi colpi in linea |
| **Grande nido** | Da ogni lato | Ogni 30 secondi la madre passa in volo: la sua ombra attraversa il campo e spazza via chi ci sta sotto | Si guarda da che parte arriva l'ombra e ci si lascia dietro la folla |
| **Torre caduta** | A gruppi piccoli e radi, finché non suoni | C'è una **campana**: la suoni tu (E), e 100 nemici arrivano tutti insieme. Poi 10 secondi di calma | Si prepara la raffica, poi si suona |
| **Torbiera** | Sbucano da quattro pozze di fango | Una pozza **si prosciuga** quando ci sono caduti attorno abbastanza nemici, e da lì non esce più nessuno. Il fango rallenta tutti, tranne chi vola | Si chiudono le pozze una alla volta |
| **Mulino spezzato** | Da ogni lato | Una pala striscia a terra e gira come una **lancetta**: spinge via tutto, nemici e domatore | Si cammina davanti alla pala, e lei pulisce dietro |

Otto ritmi diversi: mirare, attirare, girare, correre avanti e indietro, schivare, chiamare, chiudere, camminare in tondo.

## 3. Le regole

1. **Si vede prima.** Ogni colpo del luogo è segnato a terra almeno 2 secondi prima.
2. **Al domatore fa poco, ai nemici tanto.** Il luogo è un'arma da imparare, non una trappola. I mostri della squadra non li tocca.
3. **Liberato, il luogo è tuo.** Continua a fare la sua cosa, ma solo ai nemici: una colonna che ci passa si fa male da sola. La campana chiama la colonna più vicina.
4. **Funziona anche nei tre luoghi che non sono roccaforti.** Lì non c'è esercito, quindi ci si può portare un élite vagante o la Caccia.
5. **Mai troppa roba insieme.** Ostacolo e luogo stanno in punti diversi. Il temporale sulla Quercia non aggiunge i suoi fulmini: fa cadere più spesso quello dell'albero. L'Imboscata non esce alla Torbiera (sbucano già), la Palude di miasmi nemmeno.

## 4. Gli incontri belli

Sono quelli da raccontare dopo una partita, e nascono dal sorteggio:

- **Torre + Sciame:** ogni rintocco ne chiama 150 invece di 100.
- **Quercia + Rovi rotti col Fuoco:** la scossa prende nemici già scottati.
- **Mulino + Corazzati:** la pala fa il primo colpo, la squadra il secondo.
- **Cresta + Di corsa:** arrivano in fila e veloci, l'incubo e il sogno dei colpi in linea.
- **Nido + La caccia:** il guardiano che ti segue finisce sotto l'ombra.

## 5. In che ordine

- **Prova 1** (Cerchio, Quercia, Fonte): solo forma e direzioni dell'orda. La domanda è se consumare un esercito diverte, e i trucchi del luogo confonderebbero la risposta.
- **Prova 2:** la cosa speciale di questi tre, poi gli altri cinque luoghi, in quest'ordine: Torre, Cresta, Mulino, Torbiera, Nido.

La **Torre** viene prima perché è la più semplice (un tasto e un gruppo che nasce) e la più da musou: decidi tu quando arriva l'onda.

## 6. Scartati

- **Il luogo decide l'elemento** (Quercia sempre Fulmine): toglierebbe metà del caso.
- **Muri e strettoie vere:** l'orda oggi va dritta. La Cresta ottiene la fila scegliendo dove nascono i nemici.
- **Uova da difendere al Grande nido:** è già l'attività Nido assediato, e difendere stanca presto (vedi Temtem: Swarm in `PIANO_ZONE.md`).
- **Un luogo che cura:** farebbe tornare indietro ad aspettare.

## 7. Note per chi costruisce

- Un luogo è un file di dati: punti e direzioni di nascita, forma del bordo (la Cresta è un ovale 80 × 26, gli altri un cerchio di raggio 29), e un'azione scelta fra poche. Quercia, Fonte, Nido e Mulino sono la stessa: "un'area segnata a terra che colpisce a tempo", ferma o in movimento.
- Oggi i nemici nascono fuori dallo schermo attorno al domatore: qui nascono ai punti del luogo, se sono fuori vista, altrimenti al più vicino che lo è.
- Le pendenze restano sotto i 30°: la Cresta è un dosso lungo, non una parete.
- Il Cerchio ripete un colpo da un altro punto: le mosse che si spostano, evocano o restano a terra vanno escluse o provate una per una.
- Chi galleggia e non sente il fango si legge da `floats`.
