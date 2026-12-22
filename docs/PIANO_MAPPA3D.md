# Mappa con rilievo e telecamera libera: progetto della prova

*2026-12-22. L'idea è di Davide ("la mappa un po' 3D come Megabonk in un certo senso e poter muovere la telecamera"); la forma è la proposta di Claude, a cui Davide ha risposto "Vai, scrivi il progetto della scena di prova". **Approvato da Davide il 2026-12-22, con le due scene.** Fatti: T1, T2 (a Davide la telecamera libera piace: "Mi piace, vai con T3") e T3. T4: a Davide piacciono anche le colline ("Colline sì, le voglio", 2026-12-22); mancano gli fps letti sul suo PC. Il seguito è in `docs/PIANO_RILIEVO.md`: dal passo C1 la telecamera libera è nel gioco vero, e i file di T1 non ci sono più. Dal passo C4 lo stesso vale per la prova delle colline (T3): al suo posto c'è `scenes/tests/test_hills_game.tscn`. Ciò che Claude ha aggiunto dopo quel sì è segnato **(scelta mia)**. Tutti i numeri sono segnaposto.*

## 1. A cosa serve

Rispondere a tre domande prima di toccare il gioco vero:

1. Girare la telecamera rende la partita più bella o la confonde?
2. Le colline aggiungono qualcosa, anche se non cambiano le regole?
3. Con 300 nemici il PC di Davide resta a 60 fps?

È una prova **da buttare se non diverte**. Se piace, il lavoro vero avrà un progetto suo.

**Resta fuori:** salto, scivolate, forzieri, santuari, danni da caduta, vantaggi dall'altezza, mappe generate a caso, modelli 3D, grafica del terreno. Nessuna modifica alla scena di gioco e ai suoi sistemi.

## 2. Come si può fare

Ho controllato il codice. La telecamera sa già girare, e gli sprite la seguono. Il rilievo invece manca ovunque: orda, ombre, effetti, mira, barre e segni danno tutti per scontato che il terreno sia a quota zero.

| Strada | Pro | Contro |
|---|---|---|
| **A. La partita vera sulle colline** | È la prova più fedele | Bisogna modificare quasi tutti i sistemi che disegnano: è già il lavoro vero, fatto prima di sapere se piace |
| **B. Una sola scena semplificata** | Veloce | La telecamera si proverebbe senza Focus e senza mosse, cioè senza la parte che può confondere di più |
| **C. Due scene: telecamera nella partita vera (in piano), colline in una scena semplice** | Ogni domanda ha una risposta onesta; il gioco vero non si tocca | Non si vedono mai insieme colline e mosse |

**Proposta: la C (scelta mia).** Cambia una cosa rispetto a quanto detto in chat: lì la scena era una sola.

## 3. Scena 1: telecamera libera nella partita vera

La partita di oggi, completa e in piano: scelta della squadra, orda, mosse, Focus, patto, riserva.

- **Mouse:** a destra e sinistra gira la telecamera tutto attorno al domatore. In su e in giù cambia l'inclinazione, solo fra 35° e 50° (oggi è fissa a 45°), così l'orda resta leggibile. La distanza resta quella di oggi.
- **Cursore:** nascosto mentre si gioca. Ricompare nel Focus e in ogni schermata in cui si sceglie qualcosa.
- **Seconda maniera (scelta mia):** un tasto passa a "gira solo tenendo premuto il tasto destro", per confrontarle giocando. Una scritta dice quale è attiva.
- **WASD:** segue lo sguardo. W va sempre verso il fondo dello schermo.
- **Focus (scelta mia):** si apre dall'angolo in cui si stava guardando e lo mantiene, anche nella raffica. La piccola rotazione automatica di oggi (20° verso il mostro) qui è spenta, altrimenti la telecamera tornerebbe di colpo verso nord. Avvicinamento, mira e raffica restano come sono.
- **Nemici:** continuano a comparire appena fuori dallo schermo, da qualunque parte si guardi.
- **Radar:** resta orientato a nord; il riquadro di ciò che si inquadra gira al suo interno, come già fa.

**Trovato costruendo T1:**

- **Le zone dei mostri restano girate a nord.** Sono disegnate sulla forma dello schermo di oggi. Con la telecamera girata, il giro del Perimetro (talpa e colibrì) resta in vista solo per il 40-60%; il resto è fuori schermo. Farle girare con lo sguardo da fuori non si può: i mostri verrebbero rimessi al loro posto di colpo. Se la telecamera piace, è la prima cosa da decidere: zone che girano con lo sguardo, o zone rotonde uguali da ogni lato.
- **"A schermo" è un po' più largo del vero.** A telecamera girata l'orda conta anche qualche nemico appena fuori dagli angoli: l'All-Out può colpirlo, un mostro può mirarlo.
- **Chi guarda dove.** Nel gioco mostri e nemici si specchiano verso est e ovest; qui si specchiano verso destra e sinistra dello schermo. Le creature evocate lo facevano già.

## 4. Scena 2: colline

Una scena semplice: domatore, 3 mostri che lo seguono e 300 nemici che lo inseguono. Niente mosse, danni, Focus o schermate.

- **Terreno:** un campo di 80 × 80 unità con 5 o 6 colline dolci (fino a 3 unità, il doppio di un mostro) e 2 altopiani alti 2,5 con due rampe ciascuno. La griglia di oggi segue il rilievo, con un colore più chiaro in alto per leggere l'altezza.
- **Pareti:** dove la pendenza supera i 40° non si passa, né il domatore né i nemici né i mostri. Chi ci sbatte ci scivola lungo.
- **Altezza:** solo da vedere. La velocità è uguale in salita e in discesa.
- **Telecamera:** la stessa della scena 1, con in più due regole: segue la quota del domatore con dolcezza, senza sobbalzi, e non entra mai dentro una collina.
- **Nemici:** gli sprite corrotti di oggi, disegnati tutti insieme come nell'orda vera, con le ombre appoggiate al pendio.
- **Scritta in alto:** fps e nemici a schermo. Due tasti tolgono e aggiungono 100 nemici.

**Limite della misura:** l'orda è quella vera del gioco, con i suoi conti e i suoi disegni **(scelta mia: il progetto prevedeva un'orda semplificata, che avrebbe dato fps meno onesti)**. Mancano però mosse, effetti e danni: se va piano già così, il rilievo è troppo costoso; se va bene, è un buon segno ma non una garanzia.

**Trovato costruendo T3:**

- **L'orda si ammucchia davvero.** Col domatore fermo in cima a un altopiano, dopo 25 secondi circa 80 nemici su 300 restano fermi sotto le pareti; una quarantina arriva in cima, gli altri sono ancora sulla rampa o in coda. Nel gioco vero servirebbe un sistema che trovi la strada, oppure un terreno senza pareti.
- **Costo:** tenere i nemici fuori dalle pareti aggiunge circa 1 ms a fotogramma con 300 nemici (i conti dell'orda ne prendono circa 3,5). È misurato sul computer di Claude, senza scheda video: gli fps veri si leggono sul PC di Davide.
- **Chi sta dietro un altopiano sparirebbe:** domatore e mostri coperti dal terreno si vedono in trasparenza **(scelta mia)**. I nemici coperti no.
- **I mostri seguono la strada fatta dal domatore**, in fila, così salgono dalle rampe e non restano sotto **(scelta mia)**.
- **I nemici nascono anche fuori dal campo**, sulla pianura attorno: il campo è più piccolo della distanza a cui compaiono.

**Rischio noto:** i nemici vanno dritti verso il domatore, senza cercare la strada. Dietro un altopiano possono ammucchiarsi. Le forme sono tonde perché ci scivolino attorno. Se si ammucchiano lo stesso, nel gioco vero servirebbe un sistema che trovi la strada, e va messo nel conto.

## 5. Passi

| Passo | Cosa | Come si capisce che funziona |
|---|---|---|
| **T1** (fatto) | Telecamera libera, nella scena 1: `scenes/tests/test_free_camera.tscn` | Controllo automatico: W va in fondo allo schermo a ogni angolo; nemici sempre fuori vista quando compaiono; il Focus mira nel punto giusto con la telecamera girata; il cursore torna quando serve |
| **T2** (fatto: gli piace) | Davide prova la scena 1 | Suo giudizio. Se la telecamera non piace, ci si ferma e si decide se le colline hanno senso da sole |
| **T3** (fatto) | Colline, nella scena 2: `scenes/tests/test_hills.tscn` | Controllo automatico: nessuno attraversa le pareti, piedi e ombre stanno sul terreno, la telecamera non entra nelle colline. Video per Davide |
| **T4** | Davide prova la scena 2 sul suo PC | Suo giudizio, con gli fps letti a schermo |

Tutto sta in file nuovi: scene in `scenes/tests/`, numeri in `data/config/`. Il gioco vero non cambia: dopo ogni passo si rilanciano le prove di telecamera, Focus e orda per confermarlo.

## 6. Cosa guardare mentre si prova

- Nella scena 1: ti capita di perdere l'orientamento? Riesci a scappare guardando da un'altra parte? Quale delle due maniere del mouse preferisci?
- Quando apri il Focus dopo aver girato, capisci subito dove sono i mostri?
- Gli sprite piatti danno fastidio quando la telecamera gira?
- Nella scena 2: useresti le colline per scappare o per vedere meglio, o sono solo sfondo?

## 7. Dopo la prova

- **Piace solo la telecamera:** si porta nel gioco vero. È il lavoro piccolo. Cambia la regola 4 di `CLAUDE.md` (oggi la camera gira solo in Focus e raffica).
- **Piacciono tutte e due:** si scrive il progetto del rilievo vero. È il lavoro grande: orda, squadra, ombre, effetti, mira, barre e segni devono conoscere la quota del terreno. Lì si decide anche se l'altezza cambia le regole e se servono salto e cose da raggiungere.
- **Non piace niente:** si cancellano le scene di prova.

**Domanda ancora aperta:** cosa manca a Davide nella mappa di oggi. La risposta decide il progetto vero, non questa prova.
