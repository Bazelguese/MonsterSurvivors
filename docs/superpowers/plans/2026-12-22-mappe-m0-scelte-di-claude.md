# Mappe in 3D, passo M0 — le scelte fatte da Claude durante il lavoro

*2026-12-22. Il passo M0 (la vetrina del canyon) è stato costruito da più agenti, ognuno con il suo revisore, coordinati da Claude. Lungo la strada Claude ha preso delle decisioni al posto di Davide per non fermare il lavoro. Sono tutte qui, nell'ordine in cui sono state prese, ognuna con quello che costa se è sbagliata. **Nessuna è una decisione di Davide: sono tutte da controllare e, se serve, da rifare.***

Per il progetto vedi `docs/PIANO_MAPPE.md`, per il piano `docs/superpowers/plans/2026-12-22-mappe-m0-vetrina.md`, per il racconto e per "cosa non convince ancora" il diario (`docs/DIARIO.md`, voci del 2026-12-22 sulle mappe).

## 1. Le scelte

Le più importanti per Davide sono segnate con ★.

| N. | Cosa ho deciso | Perché | Se è sbagliata |
|---|---|---|---|
| R1 | I guadi sono dati della mappa (due centri e una larghezza); il torrente resta una linea sola e "acqua" è tutto ciò che sta nel suo letto fuori dai due cerchi dei guadi. | Il piano voleva un solo torrente con due varchi ma non diceva dove tenere i varchi. | Quando si faranno le collisioni il torrente andrà diviso in un altro modo: si cambia la ricetta. |
| R2 | Oltre il bordo, e a ridosso del bordo, non si cammina. | È l'unica lettura che chiude il campo. | Poco. |
| R3 | Le impostazioni d'importazione delle immagini le crea Godot e il forno ne ritocca tre voci, invece di copiarle da uno sprite. | Copiandole si sarebbero portati dietro i riferimenti di un altro file. | Niente. |
| R4 | Le altezze si devono poter leggere anche senza schermo. | Le prove automatiche del gioco girano senza schermo. | Le prove dei passi dopo si romperebbero. |
| R5 | "Nessun errore degli shader" si controlla cercando la scritta nell'uscita del programma (oggi lo fa `tools/map_check.sh`), non da dentro Godot. | Godot non può leggere quello che scrive lui stesso. | Niente. |
| R6 | La direzione degli oggetti disegnati si chiede con la funzione comune della camera. | È una funzione "statica": non appartiene a un file di dati. | Niente. |
| R7 | Il controllo "non si esce dal campo" simula 30 secondi di cammino invece di aspettarli. | Trenta secondi veri per quattro direzioni sono lenti. | Niente. |
| R8 | Schermo largo (2560×1080) e stretto (1280×1024) si provano disegnando in un riquadro di quella misura, non ridimensionando la finestra. | Lo schermo finto è più piccolo. | Niente. |
| R9 | Ogni agente firma i commit col nome del proprio modello. | È chi ha scritto davvero quel commit. | Niente. |
| R10 ★ | **La gola a nord**, da cui entra il torrente, è accettata come forma: la grande parete lì si apre. Il controllo sulla parete nord la esclude in modo esplicito e stretto (19 unità, tetto 24). | Il progetto chiedeva una grande parete a nord e non diceva da dove arriva il torrente; da qualche parte deve entrare. | Davide chiede di chiuderla: si cambia la ricetta. |
| R11 | La camera della vetrina resta sempre sopra il terreno (si alza da sola), con un controllo apposta. | La revisione aveva trovato due punti in cui finiva sotto terra. | Niente: riguarda solo la vetrina; la camera del gioco non è stata toccata. |
| R12 | Due difetti visti nelle immagini (bordi a scalini della sabbia, riga di luce troppo vistosa) li ho fatti correggere subito a chi aveva scritto lo shader, invece di rimandarli. | Chi veniva dopo li avrebbe corretti peggio. | Niente. |
| R13 | I controlli di ogni compito stanno in un file loro, invece che tutti in uno. | Il file unico era già troppo lungo. | Niente: si riuniscono in un attimo. |
| R14 ★ | **Il bordo dev'essere roccia continua.** Lungo un decimo del bordo restava uno spazio vuoto fra dove ci si ferma e la prima roccia: l'ho fatto chiudere, con un controllo nuovo (spazio massimo 0,5; oggi il peggiore è 0,39). Nella stessa passata: rocce del bordo meno "a selciato", un masso diverso per ogni gruppo. | Il progetto chiede "un bordo naturale al posto del muro invisibile". | Il bordo ora è più pieno di pietre: se è troppo, si dirada nella ricetta. **A sud resta un punto in cui ci si ferma davanti al vuoto senza roccia.** |
| R15 | Vicino ai guadi il controllo sulla profondità dell'acqua salta una rampa di 4 unità, dove il letto risale. | Fra acqua fonda e guado il fondo deve pur salire; lì a schermo l'acqua è già disegnata come fonda. | Si rende la rampa più ripida nella ricetta. |
| R16 → R17 ★ | **Piante e ossa contano come sfondo** e quindi devono essere più spente dei mostri. La prima regola che avevo dato ("più scure del mostro più scuro") era sbagliata e impossibile: il tasso è più scuro del terreno. L'ho corretta: chiarezza al massimo 0,40 e colore al massimo 0,33, cioè più spenti di 15 dei 24 disegni dei mostri. | Il progetto: "il terreno è sempre più scuro e meno colorato dei mostri". | Sono due numeri della ricetta. Effetto visibile: **le ossa ora sono color cachi, e nel temporale quasi si confondono col terreno** (0,43 al posto di 0,40 aiuterebbe). |
| R18 ★ | **Ho fatto scurire i terreni delle tre atmosfere.** Il controllo del risalto dei mostri non passava: in crepuscolo e temporale il terreno era più chiaro del pavimento a griglia di oggi. Ho cambiato il metro (non più un numero inventato, +0,15, ma "non meno che sul pavimento di oggi, con 0,02 di tolleranza") e ho fatto scurire i terreni finché lo reggevano. Il tetto di chiarezza del terreno è sceso da 0,30 a 0,18. | Le decisioni di Davide del 2026-12-01: sfondi cupi, e la squadra si deve vedere sempre. | **È una scelta d'arte fatta prima che Davide vedesse qualcosa.** Le immagini più chiare di prima sono conservate per il confronto; i toni sono numeri della ricetta. Il "risalto" va letto come una misura, non come un esame superato con l'approvazione di Davide. |
| R19 ★ | **Non ho fatto scurire ancora.** Il risalto è misurato solo al punto di partenza; sulla sabbia più chiara (guadi, zona dei massi, bordi nord, est e ovest) è più basso (da +0,08 a +0,13 contro +0,16 di oggi), e la tartaruga lì quasi non si stacca. Ho fatto scrivere queste misure nei documenti invece di scurire anche la sabbia. | Quanto dev'essere scuro il canyon è una scelta di Davide, da fare guardando. | Si scurisce anche la sabbia nella ricetta. |
| R20 ★ | **I passi M1-M7 sono sospesi.** Lo stesso giorno, da un'altra sessione, sono entrate nel gioco la telecamera libera e le colline. Il canyon è pensato per la camera che guardava a nord, e il gioco ha già un suo file del rilievo. La vetrina resta valida; il resto va ridiscusso. | Due progetti approvati che si sovrappongono. | Niente è perso: M0 non tocca il gioco. |
| R21 | Dopo la revisione finale, un solo giro di correzioni: camera della vetrina libera come nel gioco, fps a schermo, avvisi nei documenti, nomi degli shader diversi da quelli delle colline, forno più robusto. Rimandati al prossimo piano: dividere il file della mappa in "forma" e "aspetto", collegare il canyon al rilievo del gioco, ridisegnare orlo sud e cielo per la camera che gira. In `docs/DESIGN.md` ho aggiunto **una riga, segnata come nota di Claude**, sotto la voce "Mappe": dice che quella voce e la voce "Colline" sono dello stesso giorno, di due sessioni diverse, e non vanno d'accordo sugli ostacoli. | Tenere onesta la vetrina senza ridisegnare prima della scelta di Davide. | Il ridisegno sarebbe arrivato comunque. |

Altre due scelte piccole, prese senza numero: i numeri che servono solo alla vetrina (posizioni delle figure di prova, velocità dei tasti) stanno negli script della vetrina e non nei file di dati, come nelle altre scene di prova; le forme di roccia sono 16 e non 6 come diceva il piano, perché servivano cinque massi diversi e i pezzi del bordo.

## 2. Cose piccole rimandate

Trovate dai revisori, giudicate non urgenti e non corrette. La revisione finale le ha divise così.

**Da fare prima della prossima sfornata**

- `_water_edge` in `scripts/systems/map_terrain.gd` prende come orlo della cascata il primo gradino ripido lungo tutto il torrente: uno scalino aggiunto a nord trasformerebbe il fiume in un getto.
- La larghezza dei guadi è misurata a passi di 0,2 e risulta un po' più larga del vero (6,02 contro 6,2): conterà quando i guadi saranno collisioni.
- `scripts/ui/map_view_test.gd` ha superato le 1000 righe: vanno portate fuori le misure sulle immagini (cattura dei fotogrammi scritta tre volte, una funzione di confronto doppia).
- Il controllo del manifesto del forno passa anche con un manifesto vuoto o rovinato.
- `CLAUDE.md` non dice che il controllo del forno **fallisce apposta** su una macchina con un'altra versione di Python, numpy o Pillow: una sessione futura potrebbe scambiarlo per una mappa rotta.

**Possono aspettare**

- Forno: il controllo "ripetibile" non confronta guadi, partenza, rocce e luce; il controllo "nord" scrive un minimo fuorviante e si rompe se tutte le colonne sono escluse.
- Terreno: la guardia sui gradini del rilievo nelle zone quasi piatte non ha un controllo che fallisca senza di lei.
- Rocce: nel controllo "bordo chiuso" il tratto escluso a sud non ha un limite di lunghezza, e una roccia appena dentro il campo conta come chiusura; numeri scritti dentro `tools/map_rocks.py` invece che nella ricetta; una trappola nel modo in cui è scritta la riga di luce delle rocce.
- Acqua: numeri scritti dentro `shaders/map_water.gdshader` e una soglia della schiuma scritta due volte in `map_terrain.gd`; alle rive l'acqua è disegnata 0,2 più "verso la camera", e potrebbe velare i piedi di chi guada.
- Oggetti: `tools/map_props.py` mescola disegno e disposizione; proporzioni delle forme e onda del vento scritte nel codice; le altezze degli oggetti ricalcolate a ogni giro di camera (126 oggetti: trascurabile); il controllo "si vedono" nasconde insieme oggetti e ombre.
- Vetrina: `--tour --only-at` senza `--at` non salva niente ed esce senza errore; il controllo della camera si ferma a 2 unità dal bordo sud; i tasti Z/X non fanno niente di visibile nelle viste Focus e rincorsa, e il testo per Davide non lo dice; `--orbit-report` lascia l'inclinazione a metà.
- Vetrina: le figure di prova non hanno l'alone che la squadra ha nel gioco.

**Già corrette lungo la strada, o non più valide** (per completezza)

- Corrette in un compito successivo o nel giro finale: il controllo finale della vetrina che accettava qualunque numero di controlli; le prove ai bordi della mappa troppo deboli; conti inutili nel terreno e un commento sbagliato; `--tour` che usciva senza errore anche senza schermo; `--mood` applicato prima dei controlli; il forno che scriveva i file senza fare i suoi controlli e non ricordava di reimportare; gli ostacoli presi per posizione nell'elenco invece che per nome; la frase vecchia in fondo alla sezione 7 del progetto; una frase del design attribuita a Davide che era una proposta di Claude; "bordi" al posto di "bordi nord, est e ovest" in `CLAUDE.md`.
- Non più valide o solo di forma: il controllo "contorno" del forno che confronta con la formula che ha costruito la mappa (la misura vera è controllata dal lato di Godot); un calcolo doppio dell'estensione del campo; una conversione di immagini scritta due volte; il canale blu vuoto di un'immagine (ora è usato); un rapporto che citava un risultato senza riportare il comando; una frase imprecisa in un rapporto.

**Non verificato da nessuno**

- **La velocità su una scheda video vera** (qui c'era solo un disegno fatto dal processore). Davide può leggere gli fps nella vetrina.
- **Il movimento di acqua e vento**, giudicato solo su fotogrammi fermi.
- Che due sfornate su macchine diverse diano gli stessi file (per questo c'è il manifesto).

## 3. Trovato e non corretto, per scelta

- Guardando verso sud dall'orlo sud si vede il vuoto: il cielo non è disegnato (un quarto dello schermo con la camera bassa, un decimo con quella normale).
- Guardando verso est o verso ovest lungo l'orlo sud, con la camera bassa, il terreno finisce con un taglio dritto contro il nero.
- Con la camera dietro una parete, le pietre riempiono il basso dello schermo (dal 47 al 77% dell'ultimo quarto), proprio dove stanno i nemici vicini e la striscia dell'HUD.
- I 44 controlli della vetrina guardano ancora solo verso nord.

Sono tutte conseguenze della camera che ora gira tutto attorno: si sistemano nel prossimo piano, dopo la decisione di Davide.
