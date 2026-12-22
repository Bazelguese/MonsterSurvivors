# Telecamera libera e colline nel gioco vero: progetto

*2026-12-22. Segue la prova di `docs/PIANO_MAPPA3D.md`, piaciuta a Davide ("Mi piace", "Colline sì, le voglio"). La proposta in quattro punti è di Claude; Davide ha risposto "Vai con la tua proposta". **Approvato il 2026-12-22 ("Approvo, parti con C1"). Fatti: C1, C2, C3 ("Vanno bene, vai con C4", Davide 2026-12-22), C4, C5, C6, C7, C8 e C9 ("Metti le colline", Davide 2026-12-22): il piano è finito.** Ciò che Claude ha aggiunto dopo quella risposta è segnato **(scelta mia)**. I numeri sono segnaposto.*

## 1. Cosa cambia per chi gioca

1. **La telecamera gira col mouse** tutto attorno al domatore, come nella prova. WASD segue lo sguardo.
2. **La mappa ha colline dolci.** Si sale da ogni lato: niente altopiani, niente pareti.
3. **L'altezza si vede e basta.** Stessa velocità, stessi danni, stesse distanze. Niente salto.
4. **Una sola mappa disegnata a mano**, grande come quella di oggi (200 × 200), con le colline ben distanziate.

**Perché:** Davide vuole una mappa "un po' 3D come Megabonk". Cosa gli manca nella mappa di oggi non l'ha detto: il progetto parte dall'idea che oggi sembri vuota e piatta da vedere. Se mancano invece posti dove scappare o cose da raggiungere, vanno aggiunti dopo, con un progetto loro.

**Resta fuori:** altopiani, nemici che cercano la strada, vantaggi dall'altezza, salto, forzieri e santuari, mappe a caso, grafica del terreno (resta la griglia, più chiara in alto). Il duello col boss non cambia.

**Sarebbe un fallimento se:** l'orda diventasse difficile da leggere, il Focus mirasse nel punto sbagliato su un pendio, o il gioco scendesse sotto i 60 fps con 300 nemici.

## 2. Strade considerate

| Strada | Pro | Contro |
|---|---|---|
| **A. Prima la telecamera, poi solo colline dolci** (scelta) | Ogni parte si prova da sola; l'orda raggiunge sempre il domatore | Nessun posto dove rifugiarsi |
| **B. Colline e altopiani insieme** | Più varietà | Nella prova circa 80 nemici su 300 restavano bloccati sotto le pareti: serve un sistema che trovi la strada |
| **C. Solo la telecamera** | Poco lavoro | Davide vuole le colline |

## 3. Telecamera

- **Mouse:** come nella prova. Restano le due maniere, "sempre" e "solo col tasto destro", con T per cambiare **(scelta mia: Davide non ha detto quale preferisce; si parte da "sempre")**.
- **Cursore:** nascosto mentre si gioca, torna nel Focus e in ogni schermata in cui si sceglie. Esc lo libera.
- **Focus e raffica:** tengono l'angolo in cui si stava guardando. La rotazione automatica di 20° verso il mostro si spegne.
- **Chi guarda dove:** mostri e nemici si specchiano verso destra e sinistra dello schermo, non più verso est e ovest.
- **"A schermo":** l'orda conta con la forma vera dell'inquadratura girata. Nella prova contava anche qualche nemico fuori dagli angoli.

**Le zone diventano rotonde.** Oggi hanno la forma dello schermo che guarda a nord. Ho misurato quanto di un giro rotondo resta in vista, con le inclinazioni permesse (35-50°):

| Raggio del giro | In vista |
|---|---|
| 7 | 91-100% |
| 9 | 77-83% |
| 10 | 74-78% |
| 12 | 50% |

**Scelta mia: 9.** Talpa e colibrì restano in vista per circa quattro quinti del giro, da qualunque parte si guardi; il pezzo che manca è alle spalle della telecamera. È più vicino di oggi in alto e ai lati (fino a 15-19) e un po' più lontano in basso (oggi 5-7). Attorno resta un cerchio di 3, e il Campo sta in mezzo.
*Se provandolo non piace:* zone con la forma di oggi che seguono lo sguardo con calma, coi mostri che ci tornano camminando. Più lavoro, e i mostri si spostano ogni volta che ci si guarda attorno.

## 4. Colline

- **Il rilievo è un file di dati** (`data/terrain/`): un elenco di colline con posto, raggio e altezza. Per cambiare la mappa si cambia il file.
- **Forma:** alte fino a 3, mai più ripide di 30°. Una collina lontana può coprire qualcosa in cima allo schermo; vicino al domatore non succede.
- **Come lo sanno gli altri sistemi (scelta mia):** ogni sistema che disegna a terra riceve lo stesso file e gli chiede la quota di un punto. È un dato condiviso, come le forme a terra di oggi, e non una domanda da un sistema all'altro: la regola 6 resta com'è. **Senza il file tutto è piatto come adesso**, così le scene di prova di oggi continuano a valere.
- **I conti restano in piano:** spinte, colpi, aree e distanze non cambiano. Cambia solo dove si disegna e dove cade la mira del mouse.

## 5. Passi

**Prima parte: telecamera**

| Passo | Cosa | Come si capisce che funziona |
|---|---|---|
| **C1** (fatto) | Telecamera libera nel gioco vero: mouse, WASD, cursore, chi guarda dove, inquadratura vera per l'orda | Gli stessi controlli della prova, sulla scena di gioco; le prove di camera, Focus e orda passano |
| **C2** (fatto) | Zone rotonde | Prova nuova: talpa e colibrì in vista per almeno tre quarti del giro a ogni angolo; nessun mostro salta di posto girando la camera |
| **C3** (fatto) | Davide gioca qualche partita | Suo giudizio |

**Seconda parte: colline.** Si costruiscono in una scena a parte con la partita intera, e arrivano nel gioco solo all'ultimo passo: a metà strada il gioco vero resta sempre giocabile.

| Passo | Cosa | Come si capisce che funziona |
|---|---|---|
| **C4** (fatto, mancano gli fps) | Il file del rilievo, il terreno, domatore, telecamera, orda e mostri con le loro ombre | Piedi e ombre sul terreno ovunque; fps misurati da Davide |
| **C5** (fatto) | Barre della vita, segni sugli élite, segnali d'attacco a terra, oggetti, creature evocate, rovi e barriere | Ognuno alla quota giusta in cima a una collina e a metà pendio |
| **C6** (fatto) | Colpi e mosse: proiettili, effetti piatti e a volume | I disegni a terra seguono il pendio; si riguardano le mosse una per una, su una collina |
| **C7** (fatto) | Focus: mira col mouse, anteprima, costellazione, raffica, filtro e radar | Il punto mirato sta sotto il cursore anche sui pendii |
| **C8** (fatto, fps esclusi) | La mappa vera e la prova generale: partita automatica fino al duello, fps, video | Nessun errore, nessun nemico bloccato |
| **C9** (fatto) | Davide gioca; se va bene le colline entrano in `scenes/main.tscn` | Suo giudizio. Poi si cancellano le scene di prova |

A ogni passo si rilanciano le prove dei sistemi toccati.

**Come è fatto C1.** Il sistema nuovo `CameraLook` (`scripts/systems/camera_look.gd`) legge il mouse e lo dice alla camera. Sa quando si sta scegliendo qualcosa dal segnale `choosing_changed` del Tempo. La camera del gioco gira se ha il file `data/config/free_camera.tres`, che oggi è dato solo in `scenes/main.tscn`: nelle altre scene resta quella di prima. I file della prova T1 sono stati tolti già qui, e non a C3, perché facevano le stesse cose del gioco vero **(scelta mia)**. La scena `scenes/tests/test_free_camera.tscn` ora è il controllo automatico sulla partita vera.

**Come è fatto C2.** I raggi stanno in `data/config/zones_round.tres` (Attorno 3, Campo 7,5, giro del Perimetro 9), dato alle zone solo in `scenes/main.tscn`: le altre scene di prova tengono la forma dello schermo. I mostri sanno se le zone sono rotonde dai punti che ricevono, e l'orda conta i nemici sui lati delle zone e non più su quelli dello schermo. Misurato nella prova `scenes/tests/test_round_zones.tscn`: il giro si vede per l'83% a 35° e per il 77% a 50°, uguale da ogni parte; girando di continuo la telecamera nessun mostro salta. Il tasso affamato esce ancora dalla sua zona: è la sua regola.

**Come è fatto C4.** Il rilievo è `data/terrain/hills.tres` (60 colline tonde, alte fino a 3, la più ripida di 27°): è una mappa di prova, quella vera arriva a C8. Si gioca in `scenes/tests/test_hills_game.tscn`, che è la scena del gioco con in più il rilievo; prova `scenes/tests/test_terrain.tscn`. I nemici e le loro ombre li alza la scheda video, quindi l'orda non fa nessun conto in più. Il terreno è a lastre, e si disegnano solo quelle inquadrate. I file della prova T3 (colline e altopiani) sono stati tolti **(scelta mia)**: la scena nuova fa le stesse cose sul gioco intero, e gli shader di T3 si appoggiavano a quelli del gioco, che ora sono cambiati.

**Come è fatto C5.** Barre, segni, aree degli élite, oggetti, fiori, creature evocate, rovi e barriere chiedono la quota allo stesso file. Le aree a terra si dividono in quadretti e si piegano sul pendio; anelli e fiori piccoli si inclinano con lui; il cerchio del rialzo si piega. Prova `scenes/tests/test_terrain_marks.tscn`, a metà pendio (27°) e in cima.

**Come è fatto C6.** I disegni a terra si piegano sul pendio; fiamme, spuntoni e scoppi partono dalla quota del loro punto; scintille e sassi rimbalzano sul terreno che hanno sotto; un colpo lungo (getto, stoccata) segue la pendenza e passa sopra le gobbe; il proiettile vola sempre alla stessa altezza da terra. Prova `scenes/tests/test_terrain_effects.tscn`: tutti i 68 effetti a volume attorno a una collina, guardati nelle schermate.

**Come è fatto C7.** Lo sguardo del mouse si segue passo passo finché tocca il terreno: il punto mirato sta sotto il cursore (errore misurato: 0,2 pixel), e una collina davanti ferma la mira sulla sua faccia. Cerchi, linee, coni, aree in coda, stelle della costellazione, luce del filtro, scritte e lucine seguono il pendio; il radar mostra il pezzo inquadrato vero. Prova `scenes/tests/test_terrain_focus.tscn`. Sistemato anche un difetto di prima: quando nel Focus la camera guardava un mostro fuori dal radar, il riquadro si intrecciava e Godot scriveva un errore a ogni fotogramma; ora in quel caso il riquadro non si disegna.

**Come è fatto C8.** La mappa vera è in `data/terrain/hills.tres`: 50 colline messe a mano, la più ripida di 25°, un quarto del terreno in rilievo. **Le zone sono una scelta mia**, da cambiare liberamente (i nomi servono solo a parlarne):

| Zona | Dove | Cosa c'è |
|---|---|---|
| Radura | centro | si parte in piano, con quattro colline attorno |
| Le gemelle | nord-ovest | le due più larghe, vicine |
| La schiena | nord-est | quattro in fila, una cresta lunga |
| La conca | sud-ovest | sette in cerchio attorno a un piano |
| Le dune | sud-est | nove basse e fitte |
| Il colle lungo | sud | tre attaccate |
| I guardiani | nord | due ai lati di un passaggio |

Prova generale con la partita automatica sulle colline: dieci minuti di gioco, duello vinto al secondo giro, nessun errore. I conti dell'orda in pianura e sulle colline costano uguale al processore; quanto pesa il disegno sulla scheda video lo dicono solo gli fps di Davide. Nessun nemico può restare bloccato, perché l'orda si muove ancora in piano.

**Come è fatto C9.** Il rilievo è dato a tutti i sistemi in `scenes/main.tscn`; la scena di prova con le colline e la sua partita automatica sono state tolte, perché ora il gioco vero e `scenes/tests/test_autoplay.tscn` fanno le stesse cose. Per tornare al piatto basta togliere da `scenes/main.tscn` le righe `terrain = …`.

## 6. Cosa serve da Davide

- **Gli fps** che legge nel gioco vero (F5) con 300 nemici (F1 mostra il pannello, F2 aggiunge 100 nemici). Non li ha ancora misurati: se sono sotto 60 si alleggerisce il terreno.
- **A C3 e C9:** giocare e dire se va.

## 7. Cosa comporta l'ok

- Cambia la **regola 4** di `CLAUDE.md` (oggi la camera gira solo nel Focus e nella raffica).
- In `docs/DESIGN.md` si aggiornano "Zone di combattimento" e "Decisioni prese durante lo sviluppo".
- L'arte della fase 3 resta ferma finché si lavora qui.
