# Diario di lavoro

Una voce per ogni compito: data, cosa è stato fatto, cosa resta aperto.

## 2026-12-01 — Fase 0, passo 0: scheletro del progetto

- Fatto: progetto Godot 4.7 (renderer Compatibility), cartelle di `CLAUDE.md`, `docs/DESIGN.md`, scena `scenes/main.tscn` ancora vuota.
- Aperto: nell'export del design mancano i diagrammi (ciclo dei tipi, zone, ciclo di combattimento, piano a 4 fasi con i gate). I gate delle fasi 1-3 vanno riscritti a parole prima della fase 1.
- Prossimo: passo 1, arena, camera e domatore.

## 2026-12-01 — Fase 0, passo 1: arena, camera e domatore

- Fatto: pavimento a griglia di 200×200 unità, domatore (capsula bianca) che si muove con WASD e si ferma al bordo, camera fissa in diagonale che lo segue. Angolo, distanza e apertura della camera sono in `data/config/camera.tres`; HP e velocità del domatore in `data/config/tamer.tres`; lato dell'arena in `data/config/arena.tres`. Scena di prova: `scenes/tests/test_tamer.tscn`.
- Verificato da riga di comando: nessun errore di script, velocità 6 unità/s, schermo largo 24 unità al centro (32 in alto, 19 in basso, perché la camera è prospettica).
- Aperto: gli HP del domatore esistono ma non si vedono ancora (l'overlay arriva al passo 2). I numeri di domatore, arena e camera sono proposte iniziali, non vengono dal design.
- Prossimo: passo 2, sistema Tempo e overlay di debug.

## 2026-12-01 — Fase 0, passo 2: sistema Tempo e overlay di debug

- Fatto: sistema Tempo (`scripts/systems/time.gd`) che possiede `sim_speed` e la comunica agli altri sistemi con un segnale; tasto F1 che la porta a 0.15 e ritorno; overlay di debug con fps, HP del domatore, `sim_speed`, tempo reale e tempo di gioco. Le due velocità sono in `data/config/time.tres`. Scena di prova: `scenes/tests/test_time.tscn`.
- Deciso da Davide: con il tempo rallentato rallenta anche il domatore.
- Verificato da riga di comando: nessun errore di script; il domatore passa da 6 a 0,9 unità/s con F1 e torna a 6; l'overlay continua a tempo reale; `Engine.time_scale` resta a 1.
- Aperto: l'overlay non mostra ancora il numero di nemici (arriva con l'orda al passo 3). Da decidere prima del passo 4: se i nemici si spingono tra loro, cosa succede a 0 HP; prima del passo 6: se il Golem blocca i nemici.
- Prossimo: passo 3, l'orda.

## 2026-12-01 — Fase 0, passo 3: l'orda

- Fatto: sistema Orda (`scripts/systems/horde.gd`). I nemici sono righe di dati in array (posizione, velocità, HP, tipo, stato), mossi da un solo ciclo e disegnati da un solo `MultiMeshInstance3D` come quad inclinati verso la camera. Nascono in una fascia appena fuori dallo schermo e vanno verso il domatore; F2 ne aggiunge 100; l'overlay mostra quanti sono vivi. La camera comunica con un segnale quale pezzo di terreno inquadra. Dati: `data/enemies/basic.tres`, `data/config/horde.tres`. Scena di prova: `scenes/tests/test_horde.tscn`.
- Verificato da riga di comando: nessun errore di script; nessun nemico nasce dentro lo schermo; velocità 2,5 unità/s, 0,375 con F1; il ciclo dell'orda costa circa 0,06 ms a frame con 300 nemici e 0,4 ms con 2000 (misura senza scheda grafica: gli fps veri vanno misurati sul PC di Davide).
- Numeri proposti e non presi dal design: raggio di nemico e domatore 0,4; 50 nemici all'avvio; capienza 2000; fascia di nascita da 2 a 8 unità oltre il bordo dello schermo.
- Aperto: i nemici arrivati al domatore si fermano e si sovrappongono (macchia scura al centro) e non fanno ancora danno; non muoiono, quindi si accumulano.
- Deciso da Davide per il passo 4: i nemici si spingono leggermente tra loro; a 0 HP compare "KO" nell'overlay e R fa ricominciare.
- Prossimo: passo 4, griglia spaziale e contatto con il domatore.

## 2026-12-01 — Fase 0, passo 4: griglia spaziale, spinta, contatto, KO

- Fatto: griglia spaziale (`scripts/systems/spatial_grid.gd`) usata dall'orda per trovare i vicini senza la fisica di Godot. I nemici sovrapposti si spingono: dei due si sposta quello più lontano dal domatore, così chi sta dietro fa la fila e la folla non schiaccia chi sta davanti. Il domatore è un ostacolo per i nemici; quelli che lo toccano gli tolgono HP (2 al secondo ciascuno). A 0 HP il domatore si ferma e compare "KO"; R ricomincia da capo (sistema Run minimo, `scripts/systems/run.gd`). Scena di prova: `scenes/tests/test_contact.tscn`.
- Verificato da riga di comando: nessun errore di script; con 350 nemici addensati 5-6 toccano il domatore (10-12 HP/s), nessuno gli entra dentro, sovrapposizione massima tra nemici 0,1-0,2 unità; con F1 il danno scende al 15%; KO e R funzionano. Il ciclo dell'orda costa circa 1 ms a frame con 350 nemici, 3 ms con 1000, 5 ms con 2000 (senza scheda grafica: gli fps veri vanno misurati sul PC di Davide).
- Numeri proposti e non presi dal design: forza della spinta 20 (provati 8, 20, 40, 60, 120: a 8 si comprimono molto, da 120 in su tremano), celle della griglia da 1 unità. Entrambi in `data/config/horde.tres`.
- Scelta da confermare con Davide: R ricomincia in qualsiasi momento, non solo dopo il KO (comodo per azzerare lo stress test).
- Aperto: i nemici non muoiono ancora (passo 7). Prima del passo 6 serve la risposta sul Golem: blocca fisicamente i nemici o si mette solo in mezzo?
- Prossimo: passo 5, le tre zone di combattimento.

## 2026-12-01 — Fase 0, passo 5: le tre zone di combattimento

- Fatto: sistema delle zone (`scripts/systems/zones.gd`). Attorno è un cerchio di raggio 3 attorno al domatore; Perimetro è la fascia esterna dello schermo, 15% su ogni lato; Campo è quello che sta in mezzo. Le forme sono relative al domatore e vengono comunicate con un segnale (serviranno ai mostri). Disegno di debug con le tre etichette, acceso e spento da F3. Le misure sono in `data/config/zones.tres`. La geometria "punto dello schermo → punto del terreno" ora sta in un posto solo (`camera_config.gd`) ed è usata sia dalla camera sia dalle zone. Scena di prova: `scenes/tests/test_zones.tscn` (zone già accese, senza orda).
- Verificato da riga di comando: nessun errore di script; i bordi del Campo cadono esattamente al 15% e all'85% dello schermo; il Campo è largo 20 unità in alto e 14 in basso, profondo 12; le zone seguono il domatore; l'orda nasce ancora tutta fuori schermo.
- Deciso da Davide per il passo 6: il Golem si mette solo in mezzo tra domatore e nemico più vicino, non blocca fisicamente i nemici.
- Aperto: le zone per ora si vedono soltanto; i mostri che le usano arrivano al passo 6.
- Prossimo: passo 6, i 3 mostri con i loro comportamenti.

## 2026-12-01 — Fase 0, passo 6: i tre mostri

- Fatto: dati dei mostri in `data/monsters/` (Golem, Salamandra, Kitsune: tipi, zona, comportamento, velocità, danno e cadenza dell'attacco base) e dei 4 tipi in `data/types/` (per ora solo nome e colore). Sistema Squadra (`scripts/systems/squad.gd`) con i tre comportamenti approvati da Davide: il Golem sta a 1,5 unità dal domatore verso il nemico più vicino; la Salamandra attraversa il Campo da un lato all'altro a un'altezza ogni volta diversa, girando attorno al cerchio dell'Attorno; la Kitsune corre al centro della fascia del Perimetro verso il lato con più nemici, ricontrollando ogni secondo. Aspetto: sfera del colore del primo tipo, anello del secondo, alone bianco a terra. L'orda comunica con un segnale il nemico più vicino al domatore e quanti nemici ci sono verso ogni lato. Scena di prova: `scenes/tests/test_squad.tscn` (con le zone accese).
- Scelta tecnica: i mostri si muovono rispetto al domatore, non rispetto al terreno, perché le zone lo seguono; così restano sempre nella loro zona anche quando il domatore corre.
- Verificato da riga di comando: nessun errore di script; in 40 secondi la Salamandra non esce mai dal Campo e non entra mai nel cerchio (17 attraversamenti); la Kitsune cambia lato in 3,5 secondi quando i nemici si spostano; il Golem resta a 1,5 unità allineato al nemico più vicino; con F1 rallentano tutti.
- Numeri proposti e non presi dal design: raggio dei mostri 0,5; colori dei tipi (rosso, verde, ocra, blu).
- Aperto: i mostri non attaccano ancora. Per il passo 7 servono da Davide i numeri del proiettile e una decisione su come il combattimento interroga l'orda (un segnale non può restituire una risposta).
- Prossimo: passo 7, attacco base con proiettili in un pool.

## 2026-12-01 — Fase 0, passo 7: attacco base con proiettili in un pool

- Fatto: sistema Proiettili (`scripts/systems/projectiles.gd`): 64 proiettili creati all'avvio e riusati, tenuti come dati in array e disegnati da un solo MultiMesh; nessun nodo viene creato o distrutto quando un mostro spara. La squadra lancia l'attacco base in automatico: ogni mostro, finita la ricarica, spara in linea retta verso il nemico più vicino a lui entro 9 unità. Il proiettile colpisce il primo nemico che tocca (cercandolo nella griglia spaziale) e sparisce. I nemici a 0 HP vengono tolti dall'orda. L'overlay mostra nemici sconfitti e proiettili in volo. Numeri in `data/config/projectile.tres`. Scena di prova: `scenes/tests/test_projectiles.tscn`.
- Deciso da Davide: l'orda offre due funzioni di domanda (`nearest_enemy_position`, `hit_first_enemy`) che gli altri sistemi possono chiamare; eccezione scritta nella regola 6 di `CLAUDE.md`. Numeri del proiettile approvati: gittata 9, velocità 14, raggio 0,2, pool da 64.
- Verificato da riga di comando: nessun errore di script; cadenza misurata 2,5 colpi al secondo in tutto (attesa 2,58), 0,4 con F1; circa 0,9 nemici sconfitti al secondo con la folla addosso; almeno l'80% del danno sparato va a segno; mai più di 3 proiettili in volo, e chiedendone 200 insieme ne partono 64; il numero di nodi nella scena non cambia mentre si spara. Orda + squadra + proiettili costano circa 1 ms a frame con 340 nemici (senza scheda grafica).
- Numero proposto e non preso dal design: altezza di volo del proiettile 0,5 unità.
- Aperto: nessun effetto visivo quando un nemico viene colpito; il proiettile non anticipa il movimento del bersaglio; i nemici nascono solo all'avvio e con F2, quindi i mostri non riescono a tenere il passo con lo stress test (è voluto: serve a misurare il gate).
- Prossimo: passo 8, stress test e misura del gate sul PC di Davide.

## 2026-12-01 — Passi 1-7 uniti in main

- Su richiesta di Davide le pull request dalla 1 alla 7 sono state unite in `main`, in ordine.
- Prima misura sul PC di Davide (da una sua immagine, a mano con F2): **117 fps con 1670 nemici vivi**, domatore, 3 mostri e overlay accesi. Non so ancora che PC sia né la frequenza del suo schermo.

## 2026-12-01 — Fase 0, passo 8: test del gate

- Fatto: scena `scenes/tests/test_gate.tscn` che misura il gate da sola. Porta a schermo 300 nemici (più 20 di riserva), rimpiazza quelli sconfitti, aspetta che restino sopra i 300 per 2 secondi, poi misura per 15 secondi e scrive il verdetto a schermo e nel pannello Output: fps medi, secondo peggiore, nemici a schermo minimi e massimi. Durante il test il blocco degli fps dello schermo (vsync) viene tolto, per vedere il margine vero. Il domatore del test ha HP altissimi per non andare KO. L'orda ora conta anche i nemici dentro il terreno inquadrato e l'overlay mostra "Nemici a schermo". Numeri in `data/config/gate_test.tres`.
- Verificato da riga di comando: nessun errore di script nelle nove scene; il test arriva in fondo e tiene 316-320 nemici a schermo; dà "superato" senza scheda grafica (144 fps, che però non misura il disegno) e "non superato" con il disegno fatto dal processore (29 fps), quindi entrambi i verdetti funzionano.
- Nessuna ottimizzazione fatta: con 117 fps a 1670 nemici sul PC di Davide non ce n'è bisogno.
- Aperto: manca il risultato del test sul PC di Davide. La fase 0 si chiude quando lo dice lui; solo allora si aggiorna "Fase attuale" in `CLAUDE.md`. Prima della fase 1 vanno riscritti a parole i gate delle fasi 1-3, che nell'export del design sono andati persi insieme ai diagrammi.

## 2026-12-01 — Fase 0 chiusa

- Davide ha eseguito il test del gate sul suo PC: superato. La pull request 8 è stata unita in `main` su sua richiesta, poi Davide ha dichiarato chiusa la fase 0. Aggiornata la sezione "Fase attuale" di `CLAUDE.md`.
- Non ho i numeri del test (fps medi e secondo peggiore): l'unica misura scritta resta quella a mano, 117 fps con 1670 nemici vivi.
- Cosa c'è alla fine della fase 0: arena e camera fissa, domatore con HP, sistema Tempo con `sim_speed`, orda in array con MultiMesh e griglia spaziale, tre zone, tre mostri con i loro comportamenti, attacco base con proiettili in un pool, overlay di debug, test del gate.
- Aperto, da decidere con Davide prima della fase 1:
  - i numeri proposti da Claude e non presi dal design, elencati nelle voci dei passi 1, 3, 4, 6 e 7;
  - R ricomincia in qualsiasi momento, non solo dopo il KO;
  - dopo il KO nemici e mostri continuano a muoversi;
  - il proiettile non anticipa il bersaglio e non c'è effetto visivo quando un nemico viene colpito.

## 2026-12-01 — Recuperati i diagrammi del design

- Davide ha mandato il PDF del design, che contiene i quattro diagrammi mancanti nell'export in Markdown: ciclo dei tipi, zone di combattimento, ciclo di combattimento, piano del prototipo con le 4 fasi e i 4 gate.
- Contenuto e gate delle fasi 1, 2 e 3 sono ora scritti nella sezione "Fase attuale" di `CLAUDE.md`.
- Il diagramma delle zone conferma quello che è stato costruito nella fase 0: Perimetro come fascia esterna, Campo in mezzo, Attorno come cerchio attorno al domatore.
- Aperto: `docs/DESIGN.md` ha ancora i segnaposto "embedded content" al posto dei diagrammi; va chiesto a Davide se sostituirli con una versione a parole. Il piano a passi della fase 1 va approvato da Davide.

## 2026-12-01 — Piano della fase 1 (approvato da Davide)

Fase 1 — Il cuore: Focus. Gate: in 10 run il Focus si usa da solo ogni 15-30 s, senza restare sempre acceso.

1. Barra e tasto Focus. **Fatto.**
2. Dati delle 6 tecniche di Golem, Salamandra e Kitsune in file `.tres`, con ricarica visibile a schermo. **Fatto.**
3. Ruota delle tecniche in Focus. **Fatto.**
4. Mira: gittata tratteggiata attorno al mostro, area che segue il cursore e si ferma sul bordo, conteggio dei nemici dentro l'area. **Fatto.**
5. Coda: massimo 3, una per mostro; il mostro resta fermo finché non lancia; all'uscita partono a 0,25 s l'una dall'altra. **Fatto.**
6. Effetti delle tecniche, due per volta: Frana ed Eruzione, Colata e Scatto di volpe, Inganno e Corteccia. **Fatto.**
7. Lancio diretto fuori dal Focus, in tempo reale. **Fatto.**
8. Run di prova (orologio, ondate semplici senza tipi, sconfitta) e file di log sull'uso del Focus. **Fatto.**
9. Gate: 10 run di Davide.

Domande aperte, fatte a Davide insieme al piano e non ancora risposte:

- Tasti: proposti Spazio tenuto premuto per il Focus (già usato al passo 1, provvisorio), clic sinistro per scegliere e confermare, clic destro per annullare.
- Ricarica del Focus: nella fase 1 c'è solo quella passiva del design (+1 al secondo), perché i knockdown sono della fase 2. Va bene o serve una ricarica provvisoria più alta?
- Eruzione: senza nemici a terra (fase 2) fa solo il danno normale.
- Riposizionare un mostro in Focus per 15 Focus: non è nel riquadro della fase 1; proposto di lasciarlo fuori.
- Sostituire in `docs/DESIGN.md` i segnaposto "embedded content" con una versione a parole dei diagrammi: serve il sì di Davide.
- Da proporre al loro passo: danno e ricarica di ogni tecnica (passo 2), durata e ondate delle run di prova (passo 8).

## 2026-12-01 — Fase 1, passo 1: barra e tasto Focus

- Fatto: il sistema Tempo ora possiede anche la barra del Focus. Tenendo premuto Spazio il tempo scende a 0.15 e la barra cala di 25 al secondo reale; rilasciando torna normale e la barra risale di 1 al secondo. Quando la barra si svuota il Focus si chiude e bisogna rilasciare il tasto prima di rientrare. In Focus il domatore sta fermo. HUD nuovo (`scripts/ui/hud.gd`) con la barra in basso e un velo blu sullo schermo mentre il Focus è attivo; l'overlay mostra il valore. Tolto il tasto di debug F1. Numeri in `data/config/time.tres`. Scena di prova: `scenes/tests/test_focus.tscn`.
- Verificato da riga di comando: nessun errore di script nelle dieci scene; consumo 25,0 al secondo, ricarica 1,00 al secondo, barra piena svuotata in 4,01 s reali; in Focus il domatore non si sposta; dopo lo svuotamento il Focus non rientra finché il tasto resta premuto; `Engine.time_scale` resta a 1.
- Scelte non prese dal design: tasto Spazio (provvisorio, in attesa di Davide); barra piena all'inizio; velo blu durante il Focus; si può entrare in Focus con qualsiasi quantità sopra zero.
- Aperto: in Focus per ora non si può fare niente, la ruota arriva al passo 3.
- Prossimo: passo 2, dati delle tecniche. Prima serve la proposta di danno e ricarica per le 6 tecniche.

## 2026-12-01 — Fase 1: il Focus cambia, deciso da Davide

- Deciso da Davide, al posto di quanto scritto nel design: Spazio apre e richiude il Focus e non va tenuto premuto; a Focus aperto il tempo rallenta al 15%; aprire e chiudere è gratis e ogni tecnica confermata costa 25 Focus (niente più consumo di 25 al secondo); dopo una tecnica la ruota resta aperta per metterne in coda fino a 3, una per mostro, e si esce con Spazio.
- Fatto: il sistema Tempo è stato rifatto così. Il costo per tecnica si applicherà quando esisterà la conferma (passo 5). Le decisioni sono scritte anche in `CLAUDE.md`, sezione "Fase attuale".
- Scelta tecnica: la ricarica passiva (+1 al secondo) segue il tempo di gioco, quindi a Focus aperto sale a 0,15 al secondo reale. Altrimenti restare al rallentatore riempirebbe la barra.
- Verificato da riga di comando: un colpo di Spazio apre, il Focus resta aperto a tasto rilasciato, un secondo colpo chiude; a Focus aperto il domatore non si sposta; ricarica 1,00 al secondo a Focus chiuso e 0,15 a Focus aperto.
- Aperto, da far notare a Davide: ora niente obbliga a richiudere il Focus, mentre il gate della fase 1 chiede che non resti "sempre acceso". Il design (`docs/DESIGN.md`) descrive ancora il vecchio Focus: serve il sì di Davide per aggiornarlo.
- Altre risposte di Davide: i numeri delle sei tecniche vanno bene. Restano senza risposta: scudo di Corteccia (proposto: blocca tutto il danno per 3 s), clic sinistro per scegliere e confermare e clic destro per annullare, Eruzione col solo danno normale, riposizionamento fuori dalla fase 1, diagrammi a parole nel design.

## 2026-12-01 — Fase 1, passo 2: dati delle tecniche

- Fatto: `TechniqueData` (`scripts/resources/technique_data.gd`) e un file per ognuna delle sei tecniche in `data/techniques/`: Frana e Corteccia (Golem), Colata ed Eruzione (Salamandra), Scatto di volpe e Inganno (Kitsune). Forma, dimensione e gittata vengono dalla tabella del design; danno e ricarica dalla tabella approvata da Davide. Ogni mostro elenca le sue due tecniche nel proprio file. La squadra tiene la ricarica di ogni tecnica, in tempo di gioco. L'HUD mostra sei caselle con mostro, tecnica, colore del tipo e ricarica. Scena di prova: `scenes/tests/test_techniques.tscn`.
- Verificato da riga di comando: nessun errore di script nelle undici scene; i sei file si leggono con i valori giusti; le sei caselle compaiono; la ricarica scende di 1,00 al secondo, di 0,15 a Focus aperto, e a zero la casella torna "pronta".
- Aperto: le tecniche non si possono ancora lanciare, quindi nel gioco le caselle dicono sempre "pronta". La ricarica si vedrà scorrere dal passo 5.
- Prossimo: passo 3, la ruota delle tecniche a Focus aperto.

## 2026-12-01 — Fase 1, passo 3: la ruota delle tecniche

- Fatto: `scripts/ui/technique_wheel.gd`. A Focus aperto compare una ruota attorno al centro dello schermo con uno spicchio per tecnica, raggruppati per mostro, con il bordo del colore del tipo e lo stato ("pronta", secondi di ricarica, "serve 25 Focus"). Clic sinistro su uno spicchio disponibile: sceglie la tecnica, la ruota si chiude e in alto compare il nome. Clic destro: annulla e riapre la ruota. Spazio chiude il Focus e annulla la scelta. La ruota comunica scelta e annullamento con due segnali, che useranno mira e coda. Costo per tecnica (25) in `data/config/time.tres`. Scena di prova: `scenes/tests/test_wheel.tscn`.
- Deciso da Davide: clic sinistro per scegliere e confermare, clic destro per annullare.
- Verificato da riga di comando: nessun errore di script nelle dodici scene; ogni spicchio risponde al suo punto dello schermo, anche con la finestra ridimensionata; a Focus chiuso i clic non fanno niente; tecnica in ricarica o Focus sotto 25 non si scelgono; clic destro e Spazio annullano.
- Aperto: scegliere una tecnica per ora mostra solo il nome; la mira arriva al passo 4, coda e costo al passo 5. La ruota copre il centro del campo mentre è aperta.
- Prossimo: passo 4, la mira.

## 2026-12-01 — Fase 1, passo 4: la mira

- Fatto: `scripts/ui/aim_preview.gd`. Scelta una tecnica dalla ruota, a terra compaiono la gittata (cerchio tratteggiato attorno al mostro) e l'area nel colore del tipo. Cerchi (Frana, Eruzione, Inganno): l'area segue il cursore e oltre la gittata si ferma sul bordo. Linee (Colata, Scatto di volpe): partono dal mostro, si orientano verso il cursore e sono lunghe quanto la gittata. Corteccia è senza mira e non disegna niente. I nemici dentro l'area vengono schiariti e contati dall'orda, e sopra l'area compare "N colpiti". Clic destro o Spazio tolgono tutto. La squadra comunica dove sono i mostri a ogni frame. Scena di prova: `scenes/tests/test_aim.tscn`.
- Scelta tecnica: il conteggio non usa una nuova funzione di domanda. La mira manda l'area all'orda con un segnale, l'orda schiarisce e conta nel suo ciclo e risponde con un altro segnale: così resta dentro la regola 6.
- Scelte non prese dal design: un nemico conta come colpito se tocca l'area, non solo se ha il centro dentro; le linee sono sempre lunghe quanto la gittata, anche se il cursore è più vicino; i nemici nell'area vengono schiariti verso il bianco.
- Verificato da riga di comando: nessun errore di script nelle tredici scene; con il cursore dentro la gittata il centro dell'area coincide con il cursore, fuori si ferma esattamente a 9 unità nella direzione giusta; il conteggio dell'orda coincide con quello calcolato a mano per cerchio e linea; annullando, colori e conteggio tornano a zero.
- Non fatto: la forma a cono, che serve solo a Ondina e Driade (fase 2).
- Aperto: in una folla fitta l'area a terra resta coperta dai nemici e si legge soprattutto dai nemici schiariti; i trattini della gittata sono sottili. La conferma e la coda arrivano al passo 5.
- Prossimo: passo 5, la coda.

## 2026-12-01 — Fase 1, passo 5: la coda

- Fatto: a tecnica scelta e mirata il clic sinistro la conferma. La squadra la mette in coda (massimo 3, una per mostro), il sistema Tempo toglie 25 Focus e la ruota si riapre per sceglierne un'altra. Il mostro con una tecnica in coda resta fermo nel mondo finché non la lancia. Le aree in coda restano disegnate a terra, più tenui; ruota e caselle mostrano "in coda (1)", "(2)", "(3)" e "mostro in attesa" per l'altra tecnica dello stesso mostro. Clic destro a ruota aperta: toglie l'ultima tecnica in coda e restituisce i 25 Focus. Chiudendo il Focus con Spazio le tecniche partono in ordine, una ogni 0,25 secondi di gioco: l'area lampeggia e la ricarica comincia. Regole della coda in `data/config/squad.tres`. Scena di prova: `scenes/tests/test_queue.tscn`.
- Deciso da Davide: clic destro a ruota aperta per togliere l'ultima tecnica in coda, con rimborso.
- Verificato da riga di comando: nessun errore di script nelle quattordici scene; ogni conferma toglie 25 Focus e ogni rimozione li restituisce; l'altra tecnica dello stesso mostro non è selezionabile; il mostro in coda non si sposta di un millimetro in 1,5 secondi; a coda piena niente è selezionabile; all'uscita le tre tecniche partono in ordine a 0,01, 0,26 e 0,52 secondi, dalla posizione e verso il bersaglio fissati in Focus; a coda vuota Spazio non lancia niente.
- Scelta tecnica: le scene di prova della fase 1 (`test_focus`, `test_techniques`, `test_wheel`, `test_aim`, `test_queue`) hanno tutte gli stessi collegamenti della scena di gioco, perché ruota, mira e coda funzionano solo insieme.
- Aperto: le tecniche partono ma non fanno ancora niente (passo 6). Se il domatore si sposta mentre un mostro è fermo in attesa del lancio, il mostro resta dov'è e poi rientra nella sua zona; la Kitsune rientra sull'anello di corsa.
- Senza risposta da Davide, servono al passo 6: scudo di Corteccia (proposto: blocca tutto il danno per 3 s), Eruzione col solo danno normale.
- Prossimo: passo 6, gli effetti delle tecniche, due per volta.

## 2026-12-01 — Fase 1, passo 6: gli effetti delle tecniche

- Fatto: sistema Combattimento (`scripts/systems/combat.gd`), che riceve il lancio dalla squadra e applica l'effetto chiedendo a orda e domatore con dei segnali. Frana ed Eruzione: danno a tutti i nemici che toccano il cerchio. Colata: danno sulla linea, poi striscia di terreno ardente per 4 secondi di gioco che colpisce a scatti ogni 0,25 s. Scatto di volpe: danno sulla linea e la Kitsune la percorre a 40 unità al secondo, poi torna nella sua zona. Inganno: per 3 secondi i nemici dentro il raggio vanno verso l'illusione invece che verso il domatore. Corteccia: per 3 secondi il domatore non prende danno e ha un anello verde attorno. Gli effetti che durano sono disegnati a terra. Il disegno di cerchi e strisce è ora in un posto solo (`scripts/ui/ground_shapes.gd`), usato da mira e combattimento. Scena di prova: `scenes/tests/test_combat.tscn`.
- Deciso da Davide: lo scudo di Corteccia blocca tutto il danno per 3 secondi; Eruzione fa solo il danno normale finché non esistono i nemici a terra.
- I sei effetti sono stati fatti e provati insieme, non due per volta come diceva il piano, perché passano tutti dallo stesso sistema.
- Verificato da riga di comando: nessun errore di script nelle quindici scene. Frana: 56 nemici nell'area, 56 sconfitti. Eruzione: 55 su 55. Colata: 38 nella linea, 5 sconfitti subito (quelli già feriti), 40 dopo un secondo, 70 in tutto contando chi entra nella striscia; la striscia si spegne dopo 4 secondi. Scatto di volpe: 24 su 24, Kitsune in fondo alla linea in 0,24 secondi e poi libera. Inganno: i nemici vicini al centro passano da 8 a 15 in 1,5 secondi e l'illusione si spegne dopo 3. Corteccia: 12 HP persi in un secondo senza scudo, 0 in 2,5 secondi con lo scudo, di nuovo 12 dopo.
- Numeri proposti e non presi dal design: velocità dello scatto 40 unità al secondo; scatto del terreno ardente ogni 0,25 s.
- Aperto: nessun effetto visivo sui nemici colpiti ma non uccisi; lo Scatto di volpe fa tutto il danno all'istante del lancio, non man mano che la Kitsune passa; i nemici attirati dall'Inganno non fanno niente all'illusione, ci si ammassano attorno.
- Prossimo: passo 7, lancio diretto fuori dal Focus. Serve decidere i tasti: il design dice "tasti 1-2-3" ma le tecniche sono 6.

## 2026-12-01 — Fase 1, passo 7: lancio diretto fuori dal Focus

- Fatto: a Focus chiuso i tasti da 1 a 6 lanciano subito una tecnica verso il cursore, nell'ordine delle caselle: 1 Frana, 2 Corteccia, 3 Colata, 4 Eruzione, 5 Scatto di volpe, 6 Inganno. La mira è la stessa del Focus: i cerchi si fermano sul bordo della gittata, le linee partono dal mostro verso il cursore. Il lancio diretto non passa dalla coda e non costa Focus; parte la ricarica. Le caselle mostrano il numero del tasto. A Focus aperto i tasti non fanno niente. Scena di prova: `scenes/tests/test_direct_cast.tscn`.
- Deciso da Davide: sei tasti, uno per tecnica; lancio diretto gratis.
- Verificato da riga di comando: nessun errore di script nelle sedici scene; tutti e sei i tasti lanciano la tecnica giusta; Frana cade esattamente sul cursore, Eruzione oltre la gittata si ferma a 6 unità; il Focus resta a 100 dopo sei lanci; una tecnica in ricarica non riparte; a Focus aperto i tasti non lanciano. Ripetute le prove di mira, coda ed effetti: invariate.
- Aperto: fuori dal Focus non c'è nessuna anteprima dell'area prima del lancio, si vede solo il lampo quando parte. Con il lancio gratis e la ricarica come unico limite, il Focus serve soprattutto a mirare con calma e a decidere l'ordine: da tenere d'occhio per il gate.
- Prossimo: passo 8, run di prova e file di log. Vanno proposti a Davide durata e ondate delle run.

## 2026-12-01 — Fase 1, passo 8: run di prova e registro

- Fatto: il sistema Run ora ha orologio, ondate e fine. Le ondate sono in `data/waves/prova_fase_1.tres`: run da 5 minuti di gioco, nemici tutti uguali che nascono di continuo, da 1,5 a 6 al secondo, con un tetto di 300 vivi. La run finisce per KO (sconfitta) o a tempo scaduto (sopravvissuto); a quel punto il gioco si ferma, non si possono più aprire il Focus né lanciare tecniche, e R ne comincia un'altra. L'HUD mostra l'orologio in alto a destra. Nuovo registro di playtest (`scripts/ui/playtest_log.gd`): a fine run mostra un riepilogo a schermo, lo stampa nel pannello Output e lo aggiunge al file `registro.txt` nella cartella utente di Godot (il percorso esatto compare nell'Output). Nel riepilogo: esito e durata, quante volte è stato aperto il Focus e quante con almeno una tecnica, ogni quanti secondi reali in media viene usato (con il confronto con il bersaglio del gate, 15-30 s), quota di tempo con il Focus aperto, aperture al minuto, tecniche dalla coda e con i tasti, nemici sconfitti. Scena di prova: `scenes/tests/test_run.tscn`.
- Deciso da Davide: run da 5 minuti, ondate da 1,5 a 6 al secondo con tetto 300, niente boss, contenuto del registro.
- Scelte tecniche: l'orologio della run segue il tempo di gioco, quindi a Focus aperto rallenta, e il registro riporta anche la durata reale. Il Focus "usato" conta solo le aperture in cui è stata confermata almeno una tecnica. Nella scena di gioco i 50 nemici iniziali non nascono più: ci pensano le ondate. Le scene di prova senza run restano come prima, con i 50 nemici e F2.
- Verificato da riga di comando: nessun errore di script nelle diciassette scene; nei primi 4 secondi nascono 6 nemici (attesi 6); il tetto dei vivi viene rispettato; a tempo scaduto `sim_speed` va a 0, compare il riepilogo, Spazio e i tasti non fanno più niente e i nemici non si muovono; con 3 aperture (una a vuoto), 3 tecniche dalla coda e 2 con i tasti il riepilogo riporta esattamente quei numeri; il KO chiude la run come sconfitta; R fa ripartire una run nuova; le due run finiscono nello stesso file.
- Aperto: l'equilibrio delle ondate non è stato provato da un giocatore, solo misurato. È il primo numero da ritoccare se le run risultano troppo facili o troppo dure.
- Prossimo: passo 9, il gate. Servono 10 run di Davide e il contenuto del registro.

## 2026-12-01 — Fase 1 chiusa, design aggiornato

- Davide ha provato la fase 1 ("mi sembra divertente") e l'ha dichiarata chiusa. Il gate (Focus usato ogni 15-30 s in 10 run) è stato giudicato da lui giocando: le 10 run misurate con il registro non sono state fatte. Davide ha anche detto che per ora il bilanciamento non interessa, perché è una versione di prova: i numeri non sono stati ritoccati.
- Prova fatta da Claude prima della chiusura, con un giocatore automatico e il tempo accelerato: quattro run intere da 5 minuti arrivano in fondo senza errori di script. Fermo senza tecniche: KO a 0:24. Fermo con le tecniche: KO a 1:19. In fuga in tondo senza tecniche: sopravvive con 12 HP. In fuga con le tecniche: KO a 4:48. Sono solo indicazioni: il giocatore automatico non usa il Focus e mira sempre sul domatore.
- `docs/DESIGN.md` aggiornato con il permesso di Davide: i quattro diagrammi persi nell'export sono ora scritti a parole; la sezione Sistema Focus descrive il Focus a interruttore, il costo di 25 per tecnica, la coda che resta aperta, il clic destro e il lancio diretto con i tasti 1-6; in fondo c'è la nuova sezione "Decisioni prese durante lo sviluppo" con le altre scelte delle fasi 0 e 1 e la tabella di danno e ricarica delle sei tecniche.
- `CLAUDE.md`: fase 1 chiusa, fase 2 in preparazione; tolto l'elenco delle decisioni che superavano il design, ora che il design le contiene.
- Deciso da Davide per la fase 2: ogni mostro avrà il suo attacco base, come nel roster del design.
- Cosa c'è alla fine della fase 1: Focus con Spazio, ruota delle tecniche, mira con gittata e area, coda di 3, effetti delle sei tecniche di Golem, Salamandra e Kitsune, lancio diretto con i tasti 1-6, run di prova da 5 minuti, registro di playtest.
- Rimasto aperto dalla fase 1: niente obbliga a richiudere il Focus; fuori dal Focus non c'è anteprima dell'area; nessun effetto visivo sui nemici feriti; riposizionamento dei mostri in Focus non fatto; forma a cono non fatta (serve a Ondina e Driade).
- Prossimo: piano a passi della fase 2, da far approvare a Davide.

## 2026-12-01 — Ambientazione e stile

- Fatto: nuovo documento `docs/AMBIENTAZIONE.md` con tono (folk horror fisico), mondo in breve (patto pagato con il corpo, orda di creature "slegate" dalla morte del loro domatore, élite che si possono legare di nuovo), tipi in chiave horror e stile: pixel art in campo sul modello di Legionbound, interfaccia sui principi di Persona 3. Nessuna regola del gioco cambiata, `DESIGN.md` non toccato.
- Deciso da Davide: direzione cupa con corpi e sangue; sangue e gore solo negli effetti in codice, perché Midjourney li vieta.
- Aperto: chi è il domatore, nome del gioco, mostri a 64 px o più piccoli, blu dell'interfaccia contro blu dell'Acqua, Shin Megami Tensei e Persona nel controllo somiglianze.

## 2026-12-01 — Ambientazione: cambio di direzione

- Fatto: `docs/AMBIENTAZIONE.md` riscritto. Deciso da Davide: niente folklore; mostri della squadra carini e colorati in stile Coromon, orda horror (le stesse creature corrotte). Restano sangue e gore solo negli effetti in codice e l'interfaccia sui principi di Persona 3. Mondo (corruzione, legame, élite che tornano carini col patto) e versione corrotta dei tipi sono proposte da confermare.
- Deciso poi da Davide: orda con sprite suoi disegnati a parte (non shader), sfondi cupi.
- Aperto: `DESIGN.md` da aggiornare per l'orda con sprite suoi (serve il permesso di Davide); nomi e concetti dei 6 mostri senza folklore e regola della pipeline (toccano `DESIGN.md`); Legionbound resta o no; domatore; nome del gioco.

## 2026-12-01 — Piano della fase 2 (approvato da Davide)

Fase 2 — Squadra e tipi. Gate: vincono sia una squadra monotipo sia una mista, con classi diverse.

1. Tipi e debolezze: nemici con uno o due tipi, danno ×1,5 sulla debolezza. **Fatto.**
2. Knockdown: una tecnica sulla debolezza manda a terra per 2,5 s (+25% di danno subito) e ricarica 5 Focus; Eruzione fa danno doppio sui nemici a terra. **Fatto.**
3. Attacchi base diversi per Golem, Salamandra e Kitsune. **Fatto.**
4. Ondina: orbita attorno al domatore, bolla che rimbalza, Marea e Fonte termale; forma a cono. **Fatto.**
5. Driade: si radica al Perimetro, radice che rallenta, Rovi e Nebbia; stati rallentato, stordito, bagnato. **Fatto.**
6. Kappa: si lancia sul gruppo più denso, getto in linea, Gorgo e Inchino. **Fatto** (l'effetto dell'Inchino e il tratto firma aspettano l'All-Out del passo 8).
7. Scelta a inizio run: classe del domatore e 3 mostri su 6. **Fatto** (i mostri al passo 7, la classe al passo 10).
8. All-Out Attack: carica da 0 a 100, lancio, danno a tutto lo schermo. **Fatto**, con una regola di carica provvisoria uguale per tutti (le classi arrivano al passo 10).
9. Passaggio agli 8 elementi (aggiunto da Davide il 2026-12-01): debolezze e resistenze dalla tabella, segni e reazioni, colori e icona dell'elemento sopra i nemici. I 6 mostri tengono i loro elementi. **Fatto.**
10. Le tre classi: Specialista, Stratega, Cacciatore. Prima va deciso come ripensare lo Specialista. **Fatto**, con lo Specialista com'è scritto oggi nel design: resta da ripensare.
11. Ondate tipizzate: elemento dominante che cambia ogni 60 s, annunciato 5 s prima; run da 10 minuti. **Fatto.**
12. Level-up: carte, potenziamenti delle reazioni, rimescolate. **Fatto.**
13. Gate: vittorie con squadra monotipo e mista, con classi diverse, e registro esteso. **Preparato** (registro e conto delle vittorie): mancano le run giocate da Davide.

Decisioni di Davide per la fase 2:

- "Vincere" vuol dire sopravvivere fino a 10:00: il boss è della fase 3.
- I tratti firma dei mostri entrano nella fase 2, ciascuno insieme al sistema da cui dipende. Sono praticamente segnaposto, come il resto dei contenuti: non vanno rifiniti.
- Ogni mostro avrà il suo attacco base.
- Il bilanciamento per ora non interessa.

## 2026-12-01 — Fase 2, passo 1: tipi e debolezze

- Fatto: la regola dei tipi sta in `data/types/chart.tres` (`TypeChart`): il ciclo Fuoco → Natura → Terra → Acqua → Fuoco e il moltiplicatore 1,5. I nemici hanno ora uno o due tipi (`types` in `EnemyData`). Quattro sciami nuovi, uno per tipo, in `data/enemies/`, più uno Fuoco/Natura di esempio; il colore è quello del tipo, spento verso il grigio, e per i doppi tipi la fascia esterna del disco ha il colore del secondo tipo. Ogni colpo porta il suo tipo: l'attacco base quello del primo tipo del mostro, la tecnica il proprio. Se il nemico è debole a quel tipo, il danno vale ×1,5. In mira i nemici deboli diventano quasi bianchi, gli altri si schiariscono appena, e l'etichetta dice "73 colpiti · 16 deboli". Nella scena di gioco le ondate fanno nascere i quattro sciami a caso. Scena di prova: `scenes/tests/test_types.tscn` (senza run, 50 nemici misti e F2).
- Scelta tecnica: la regola dei tipi è un dato (`TypeChart`), ma il danno lo applica l'orda, perché è lei a scorrere i nemici. Per farlo in fretta ogni specie di nemico ha già pronto l'elenco dei tipi a cui è debole.
- Verificato da riga di comando: nessun errore di script nelle diciotto scene; il ciclo dà le quattro coppie giuste; le debolezze delle dieci combinazioni di tipi tornano, compreso l'esempio del design (Fuoco/Natura debole solo ad Acqua); un colpo da 4 di tipo Terra toglie 6 allo sciame d'Acqua e 4 agli altri, uno di Fuoco toglie 6 a quello di Natura; un'area da 12 di Terra lascia 2 HP su 20 all'Acqua e 8 agli altri; in mira i nemici evidenziati forte sono esattamente quelli deboli. Ripetute le prove della fase 1 su coda, effetti, lancio diretto e run: invariate.
- Aperto: con la squadra attuale si colpiscono le debolezze di Natura (col Fuoco) e di Acqua (con la Terra); contro Fuoco e Terra non c'è nessun colpo forte finché non arrivano gli altri mostri. Colpire la debolezza per ora si vede solo dal danno: il knockdown arriva al passo 2. Le ondate mescolano i tipi a caso; quelle a tipo dominante sono il passo 10.
- Prossimo: passo 2, knockdown.

## 2026-12-01 — Fase 2, passo 2: knockdown

- Fatto: una tecnica che prende la debolezza di un nemico lo manda a terra per 2,5 secondi di gioco. A terra il nemico non avanza, non viene spinto, non fa danno al domatore, prende il 25% di danno in più ed è disegnato schiacciato e più scuro; non può essere rimandato a terra finché non si rialza. Gli attacchi base non mandano mai a terra. Ogni knockdown ricarica 5 Focus. Eruzione fa danno doppio sui nemici a terra. Tratto firma della Salamandra: i knockdown delle sue tecniche ricaricano il doppio del Focus. In mira l'etichetta dice ora "N colpiti · M a terra", dove M sono i nemici che quella tecnica manderebbe a terra. Regole in `data/config/combat.tres`, Focus per knockdown in `data/config/time.tres`. Scena di prova: `scenes/tests/test_knockdown.tscn`.
- Deciso da Davide: il nemico a terra non fa danno; non si può rimandare a terra chi lo è già; a terra il disco è schiacciato e più scuro.
- Scelta di Claude, da confermare: con i numeri attuali una tecnica sulla debolezza quasi sempre uccide i nemici comuni (10 HP) invece di mandarli a terra. Per non spegnere la ricarica del Focus, il knockdown conta anche quando il colpo uccide. È un interruttore in `data/config/combat.tres` (`knockdown_counts_on_kill`).
- Scelta tecnica: i dati di un colpo (danno, tipo, se manda a terra, moltiplicatori) viaggiano insieme in un oggetto `AttackInfo`, invece che in una fila di parametri.
- Verificato da riga di comando: nessun errore di script nelle diciannove scene. Frana su nemici con tanti HP: vanno a terra tutti e soli quelli d'Acqua. Un nemico a terra non si sposta e dopo 2,5 secondi si rialza con l'aspetto di prima. Seconda Frana su Acqua a terra: 22,5 di danno (12 × 1,5 × 1,25) e nessun Focus in più. Eruzione su Acqua a terra: 52,5 (14 × 1,5 × 1,25 × 2); su Natura a terra: 35. Attacco base sulla debolezza: 9 di danno, nessun knockdown. Focus: +15 per tre knockdown con Frana, +20 per due con Colata (tratto della Salamandra), +10 per due con lo Scatto di volpe. Con i nemici a terra il domatore non perde HP. Ripetute le prove di coda, effetti e mira: invariate.
- Aperto: nelle ondate normali i knockdown si vedono poco, perché i nemici deboli muoiono sul colpo; si vedono bene con il terreno ardente della Colata, che ferisce a poco a poco.
- Prossimo: passo 3, attacchi base diversi per Golem, Salamandra e Kitsune.

## 2026-12-01 — Fase 2, passo 3: attacchi base diversi

- Fatto: ogni mostro ha ora il suo attacco base, scelto nei suoi dati (`base_attack_kind`). Golem: colpo a terra che prende tutti i nemici entro 2 unità, ogni 2 secondi, solo se ce n'è almeno uno a tiro. Salamandra: cono di brace lungo 4 unità e aperto 70 gradi verso il nemico più vicino, ogni 1,2 secondi. Kitsune: fuoco fatuo che insegue il nemico con più HP a schermo passando sopra gli altri, ogni 0,8 secondi. Gli attacchi ad area passano dal combattimento, che ne mostra per un attimo la forma a terra; il fuoco fatuo è un proiettile del pool che cambia direzione. L'orda comunica nel suo segnale di ogni frame dov'è il nemico con più HP a schermo, e sa applicare il danno a un cono. Resta disponibile il vecchio colpo dritto (`PROJECTILE`). Scena di prova: `scenes/tests/test_base_attacks.tscn`.
- Verificato da riga di comando: nessun errore di script nelle venti scene. Golem: nessun colpo con i nemici lontani; con i nemici vicini 6 di danno a quello di Fuoco, 9 a quello d'Acqua, 0 a quello appena fuori dal raggio; nessun knockdown. Salamandra: 5 al nemico davanti, 7,5 a quello di Natura dentro il cono, 0 a quelli fuori dall'apertura, dietro o oltre la lunghezza. Kitsune: il fuoco fatuo fa 12,7 unità, salta i sei nemici in mezzo e toglie 8 al bersaglio con più HP. Ripetute le prove di coda, effetti, knockdown e run: invariate.
- Conseguenza sul bilanciamento, da segnalare a Davide: nella folla i soli attacchi base ora sconfiggono circa 13 nemici al secondo, contro gli 0,9 di prima, perché due attacchi su tre colpiscono ad area con il danno pensato per un colpo singolo (6 e 5). I numeri non sono stati toccati.
- Sistemato di conseguenza il test del gate della fase 0: con mostri così forti non riusciva più a tenere 300 nemici a schermo. La riserva è passata da 20 a 130 (`data/config/gate_test.tres`) e il test torna a dare "superato" con 343-425 nemici a schermo. Alle scene di prova della fase 0 con la squadra (`test_gate`, `test_projectiles`) è stato aggiunto il sistema Combattimento, senza il quale Golem e Salamandra non colpirebbero.
- Numeri proposti e non presi dal design: raggio del colpo a terra 2; cono lungo 4 e aperto 70 gradi; strada massima del fuoco fatuo 30.
- Prossimo: passo 4, Ondina.

## 2026-12-01 — Fase 2, passo 4: Ondina

- Fatto: quarto mostro, l'Ondina (Acqua / Fuoco, zona Attorno), tutto nei dati (`data/monsters/ondina.tres`, `data/techniques/marea.tres`, `data/techniques/fonte_termale.tres`). Gira in tondo attorno al domatore a 2 unità. Attacco base: una bolla verso il nemico più vicino che dopo il primo colpo rimbalza fino a 2 volte sul nemico più vicino entro 5 unità. Marea (Acqua): cono di 120 gradi lungo 5 che fa danno e respinge i nemici di 4 unità lontano dall'Ondina. Fonte termale (Fuoco): senza mira, restituisce al domatore il 15% degli HP massimi e scotta i nemici entro 2 unità da lui. Tratto firma: ogni tecnica messa in coda dopo una dell'Ondina ricarica 3 Focus; se la si toglie dalla coda, i 3 tornano indietro insieme al costo.
- Fatta anche la forma a cono nella mira (rimasta aperta dalla fase 1): gittata tratteggiata, spicchio che segue il cursore, conteggio dei nemici dentro. Servirà anche alla Nebbia della Driade.
- La squadra del gioco (`main.tscn`) non cambia: resta Golem, Salamandra, Kitsune finché non c'è la scelta a inizio run (passo 7). L'Ondina si prova in `scenes/tests/test_ondina.tscn`, al posto del Golem.
- Scelte tecniche: la funzione di domanda `nearest_enemy_position` ha un parametro in più, facoltativo (distanza minima), che serve alla bolla per non ritrovare il nemico appena colpito; non è una funzione nuova. La spinta della Marea è un dato in più per nemico dentro l'orda, percorso a velocità fissa. La cura passa da un segnale del combattimento al domatore.
- Verificato da riga di comando: nessun errore di script nelle ventuno scene. Orbita: distanza dal domatore sempre 2,00, 344 gradi in 2 secondi. Bolla: 4 di danno a colpo; con un nemico solo colpisce una volta; con due nemici a più di 5 unità non rimbalza. Marea: 6 di danno ai nemici nel cono (9 e knockdown a quello di Fuoco), 0 a quelli fuori dall'apertura, dietro o oltre la lunghezza; i colpiti si spostano di 4 unità. Fonte termale: HP da 50 a 65, da 95 a 100 (non supera il massimo); 8 di danno ai nemici entro 2 unità, 0 a quello a 3. Tratto firma: Marea, Colata, Scatto in coda portano il Focus a 75, 53, 31; togliendole si torna a 100. Con mouse e tasti simulati: mira a cono, conferma, lancio dalla coda e Fonte termale col tasto 2 funzionano; dopo le tecniche l'Ondina torna sul suo giro. Ripetute le prove di attacchi base, knockdown, coda e run: invariate.
- Limite noto: la bolla può rimbalzare di nuovo sul primo nemico colpito (A, B, poi ancora A) invece di passare a un terzo: sa solo qual è il nemico più vicino, non quali ha già toccato. Per impedirlo servirebbe una funzione di domanda nuova all'orda: da chiedere a Davide.
- Numeri proposti e non presi dal design (segnaposto): raggio dell'orbita 2 e velocità 6; bolla danno 4, una al secondo, rimbalzo entro 5 unità; Marea danno 6, ricarica 8 s, spinta 4 unità; Fonte termale danno 8, ricarica 12 s. Dal design: cono di 120 gradi e gittata 5, raggio 2, cura del 15%, 3 Focus, 2 rimbalzi.
- Da confermare con Davide: il tratto firma dà 3 Focus una volta per tecnica anche se in coda ci sono già tutte e due le tecniche dell'Ondina, e vale anche per la sua seconda tecnica messa dopo la prima. Lo stato "bagnato" dei colpi d'Acqua arriva al passo 5.
- Prossimo: passo 5, Driade.

## 2026-12-01 — Ambientazione: lezioni delle prime prove con Midjourney

- Fatto: in `docs/AMBIENTAZIONE.md` la sezione "Prove con Midjourney": riferimento di stile (il furetto evoluto, scelto da Davide), risultati della riduzione a 64 px su fondo scuro, sette lezioni per i prompt e la struttura del prompt da riusare.
- Aperto: il link Midjourney del furetto evoluto va annotato nel documento; lo script di post-processing (pixel chiari sul bordo, ombre) non esiste ancora. Prossimo: ripensare gli elementi, che oggi sono segnaposto.

## 2026-12-01 — Fase 2, passo 5: Driade e stati dei nemici

- Risposte di Davide alle due domande del passo 4 (bolla che torna sul primo nemico, lettura del tratto firma dell'Ondina): non importa, è roba segnaposto. Restano come sono.
- Fatto: quinto mostro, la Driade (Natura / Acqua, zona Perimetro), tutto nei dati (`data/monsters/driade.tres`, `data/techniques/rovi.tres`, `data/techniques/nebbia.tres`). Si pianta in un punto a caso del lato del Perimetro con più nemici e ogni 10 secondi si ripianta. Attacco base: una radice di raggio 1 sotto il nemico più vicino entro 8 unità, che ferisce e rallenta del 30% per 3 secondi. Rovi (Natura): cerchio di raggio 3 che resta a terra 5 secondi e fa danno a scatti. Nebbia (Acqua): cono di 60 gradi lungo 6 che stordisce per 1,5 secondi e bagna. Tratto firma: le tecniche di tutta la squadra fanno +15% di danno ai nemici rallentati.
- Fatti i tre stati a tempo dei nemici, che si sommano tra loro e al knockdown. Rallentato: avanza più piano. Stordito: non avanza e non ferisce il domatore. Bagnato: 4 secondi, messo da ogni colpo d'Acqua, anche dalla bolla dell'Ondina (la durata è nei dati del tipo, `data/types/water.tres`); per ora non cambia niente, servirà ai tratti di coppia del passo 11. A schermo: bordo verde = rallentato, punto giallo al centro = stordito, anellino azzurro = bagnato.
- La squadra del gioco (`main.tscn`) non cambia. La Driade si prova in `scenes/tests/test_driade.tscn`, al posto del Golem.
- Scelte tecniche: il Perimetro segue lo schermo, quindi la Driade "piantata" resta ferma rispetto allo schermo e si sposta insieme al domatore, come la Kitsune; non è inchiodata a un punto del mondo. Rovi usa lo stesso effetto del terreno ardente della Colata, che ora vale per ogni forma. Il colpo di un attacco base ad area ora lo prepara la squadra e lo passa al combattimento già pronto (`AttackInfo`), invece di una fila di numeri. Nessuna funzione di domanda nuova.
- Verificato da riga di comando: nessun errore di script nelle ventidue scene. Driade: con i nemici a destra va sul lato destro e lì resta ferma (spostata di 0,000 in un secondo), con i nemici in basso va in basso. Radice: 3 di danno al nemico più vicino e a quello accanto, 0 agli altri; nessuna radice se il nemico è a 9 unità. Rallentato: 1,75 unità in un secondo contro 2,5; dopo 3 secondi torna normale. Rovi: 20 di danno in 5 secondi, 23 al rallentato, 0 fuori dal cerchio, 37,5 e knockdown a quello di Terra. Nebbia: storditi e bagnati i due nel cono, non quello a 45 gradi né quello a 7 unità; quello di Fuoco va anche a terra; stordito fermo per 1,5 secondi, bagnato per 4. Stordito a contatto col domatore: 0 danni. Proiettile d'Acqua: bagna; di Fuoco: no. Eruzione su rallentato: 16,1 contro 14; attacco base su rallentato: nessun aumento. Con tasti simulati e immagine vera: Rovi e Nebbia partono coi tasti 1 e 2, i segni degli stati si vedono. Ripetute le prove di Ondina, attacchi base, knockdown, coda e run: invariate.
- Numeri proposti e non presi dal design (segnaposto): radice danno 3, una ogni 1,5 secondi, raggio 1, portata 8, rallentamento di 3 secondi; Rovi 4 danni al secondo, ricarica 10 s; Nebbia nessun danno, ricarica 9 s; velocità della Driade 6. Dal design: rallentamento del 30%, ripianto ogni 10 s, Rovi raggio 3 gittata 8 per 5 s, Nebbia 60 gradi gittata 6 e stordimento di 1,5 s, bagnato 4 s, +15%.
- Aperto: nella scena di prova il riquadro di debug in alto a sinistra copre la Driade quando si pianta su quel lato.
- Prossimo: passo 6, Kappa.

## 2026-12-01 — Elementi: proposta nuova

- Fatto: proposta scritta in `docs/ELEMENTI.md` (poi integrata in `docs/DESIGN.md`, vedi voce successiva), decisa con Davide: 8 elementi (Fuoco, Acqua, Terra, Natura, Aria, Fulmine, Metallo, Corruzione), tabella di debolezze fatta a mano (2 per elemento), resistenze a specchio, e un secondo livello di reazioni (segno lasciato dai colpi, reazione quando una tecnica colpisce un segno di un altro elemento). La debolezza fa il knockdown, la reazione l'effetto. `docs/AMBIENTAZIONE.md` aggiornato: orda viola (può confondersi con lo sfondo), colori degli 8 elementi, Aria azzurrina, Metallo grigio, Corruzione rosa e possibile anche per gli alleati.
- Non toccati: `docs/DESIGN.md` e il codice. Il sistema attuale (4 tipi in ciclo) resta finché Davide non approva il passaggio.
- Aperto: particolarità della Corruzione, nuovo Specialista, nomi ed effetti delle reazioni, nuovo roster, quando passare al nuovo sistema nel codice (i passi 9-11 della fase 2 dipendono dagli elementi).

## 2026-12-01 — Elementi integrati nel design, piano della fase 2 aggiornato

- Fatto, con il permesso di Davide: la proposta degli elementi è ora in `docs/DESIGN.md` (sezione "Elementi, debolezze e reazioni", che sostituisce "Tipi e debolezze"); toccate anche anteprima del Focus, Specialista (da ripensare), ondate, boss, level-up (i tratti di coppia diventano potenziamenti delle reazioni), tabella delle fasi, domande aperte e decisioni della fase 2. `docs/ELEMENTI.md` tolto, per avere una sola fonte. `CLAUDE.md`: colori degli 8 elementi e orda viola.
- Piano della fase 2: nuovo passo 9 "Passaggio agli 8 elementi", prima delle classi; i passi successivi scalano di uno (classi 10, ondate 11, level-up 12, gate 13). I passi 6-8 restano come prima.
- Aperto: prima del passo 10 va deciso come ripensare lo Specialista; particolarità della Corruzione; `DESIGN.md` dice ancora che l'orda è fatta degli sprite dei mostri passati in uno shader, mentre Davide ha deciso sprite a parte (manca il suo ok per correggerlo).

## 2026-12-01 — Concept delle prime prove nel progetto

- Fatto: gli 8 PNG originali di Midjourney mandati da Davide (furetto, talpa e medusa, versioni carine, corrotte ed evolute; manca la medusa carina) sono in `art/concept/` con nomi brevi, con un `.gdignore` perché Godot non li importi. `docs/AMBIENTAZIONE.md` e `CLAUDE.md` indicano dove sono.
- Aperto: script di post-processing e palette fissa (arte, fase 3: serve l'ok di Davide per anticiparli); in `DESIGN.md` la frase sull'orda fatta con lo shader va corretta (serve l'ok di Davide).

## 2026-12-01 — Fase 2, passo 6: Kappa

- Fatto: sesto e ultimo mostro, il Kappa (Acqua / Terra, zona Campo), tutto nei dati (`data/monsters/kappa.tres`, `data/techniques/gorgo.tres`, `data/techniques/inchino.tres`). Scatta verso il gruppo di nemici più fitto a schermo, restando nel Campo e fuori dal cerchio dell'Attorno; arrivato fa una pausa di un secondo e sceglie di nuovo. Attacco base: un getto dritto lungo 7 e largo 1 verso il nemico più vicino, che colpisce tutti quelli sulla linea (e li bagna, perché è d'Acqua). Gorgo (Acqua): cerchio di raggio 3,5 che per 2 secondi trascina i nemici al centro, anche quelli a terra o storditi; al lancio bagna e manda a terra chi è debole all'Acqua, senza fare danno.
- Fatto a metà, perché dipende dall'All-Out del passo 8: Inchino (Terra) si lancia, ha la sua ricarica e tiene in serbo il raddoppio per la tecnica successiva, che lo consuma; un anello tratteggiato attorno al domatore mostra che è in attesa. Ma la carica dell'All-Out non esiste ancora, quindi per ora non cambia niente. Lo stesso vale per il tratto firma del Kappa (All-Out +20% più in fretta): il numero è nei dati, verrà usato al passo 8.
- Per trovare il gruppo più fitto l'orda divide lo schermo in riquadri di 3 unità (`density_cell_size` in `data/config/horde.tres`), conta i nemici di ognuno e comunica il punto medio del riquadro più pieno nel segnale che già manda a ogni frame. Nessuna funzione di domanda nuova. L'élite, a cui il design dice che il Kappa dà la precedenza, arriva nella fase 3.
- La squadra del gioco (`main.tscn`) non cambia. Il Kappa si prova in `scenes/tests/test_kappa.tscn`, con Golem e Kitsune.
- Verificato da riga di comando: nessun errore di script nelle ventitré scene. Gruppo più fitto: con 12 nemici da una parte, 4 dall'altra e 21 fuori schermo, è quello da 12. Kappa: lo raggiunge in 0,4 secondi e si ferma; se il gruppo si sposta riparte entro un secondo; con il gruppo addosso al domatore resta a 3,5 unità (bordo dell'Attorno); con il gruppo sul bordo dello schermo resta dentro il Campo. Getto: 5 di danno al nemico davanti, 7,5 a quello di Fuoco, 0 a quello di lato, oltre la lunghezza o dietro; bagna e non manda a terra. Gorgo: nessun danno; dopo 1,25 secondi i nemici nel raggio sono tutti contro il centro, compreso quello stordito; dopo 2 secondi finisce e i nemici ripartono. Inchino: valore in serbo da 1 a 2, torna a 1 alla tecnica successiva. Con tasti simulati e immagine vera: Gorgo e Inchino partono coi tasti 1 e 2, 71 nemici ammucchiati nel gorgo dopo un secondo. Ripetute le prove di Driade, Ondina, attacchi base, knockdown, coda e run: invariate (la prova della coda si è fermata una volta su cinque per un clic simulato finito nel posto sbagliato: è un difetto della prova, non del gioco).
- Numeri proposti e non presi dal design (segnaposto): velocità del Kappa 12, pausa tra gli scatti 1 s; getto danno 5, uno ogni 1,2 secondi, lungo 7 e largo 1; Gorgo velocità di trascinamento 6, ricarica 10 s; Inchino ricarica 12 s; riquadri di 3 unità. Dal design: Gorgo raggio 3,5, gittata 7, durata 2 s; Inchino senza mira e raddoppio; +20%.
- Prossimo: passo 7, scelta a inizio run della classe del domatore e di 3 mostri su 6.

## 2026-12-01 — Sprite: script di post-processing e palette (anticipati dalla fase 3)

- Fatto, con l'ok di Davide: `tools/sprite_pipeline.py` porta i concept di `art/concept/` a sprite da 64 px in `art/sprites/` (sfondo, ombre e scintille tolti; colori della palette; riduzione senza sfumature; contorno di 1 px; anteprima su fondo scuro). Palette proposta di 32 colori in `art/palette.hex` (immagine `art/sprites/_palette.png`). `art/sprites/` ha un `.gdignore`: gli sprite non sono nel gioco. `DESIGN.md`: orda con sprite propri e viola (ok di Davide), palette e script nella pipeline; `CLAUDE.md` e `AMBIENTAZIONE.md` aggiornati.
- Scelte tecniche: lo script è in Python (Pillow e numpy) e lo lancio io; la riduzione dà a ogni pixel il colore più frequente del suo blocco invece di prendere un pixel a caso, perché i concept hanno "pixel" finti di grandezza irregolare; gli sprite sono appoggiati in basso, centrati.
- Verificato: gli 8 concept passano tutti; corretti in tre giri i casi difficili (cupola della medusa corrotta dello stesso colore dello sfondo, ombre azzurrine, buchi dentro la coda del furetto, ombre cremisi del furetto evoluto che finivano sul rosa della Corruzione).
- Aperto: approvare la palette; pose (riposo, lancio, colpito); versioni corrotte da rigenerare viola; medusa carina mancante.
- Poi: Davide ha approvato la palette (da ora non cambia più) e mandato la medusa carina, aggiunta in `art/concept/medusa.png` e passata dallo script con gli altri: 9 sprite in `art/sprites/`.

## 2026-12-01 — Fase 2, passo 7: scelta della squadra a inizio run

- Davide alle due domande sul passo 7 (classi subito o dopo; cosa fa R a fine run) ha risposto di procedere. Scelte fatte da Claude, da cambiare se non vanno: la schermata fa scegliere solo i 3 mostri, e la classe si aggiunge al passo 10 insieme alle classi (lo Specialista è ancora da ripensare); R ricomincia con la stessa squadra, C riporta alla schermata di scelta.
- Fatto: il gioco (`scenes/main.tscn`) ora si apre su una schermata con una carta per ognuno dei 6 mostri: nome, tipi con i loro colori, ruolo, zona e le due tecniche. Si scelgono 3 mostri con il clic o con i tasti da 1 a 6; un quarto non entra finché non se ne toglie uno. Con la squadra piena si parte con Invio o con il pulsante. Finché la schermata è aperta il gioco è fermo e i suoi tasti non fanno niente. La squadra va sempre nell'ordine del roster, così i tasti delle tecniche non dipendono dall'ordine dei clic.
- R ricomincia subito con la stessa squadra, senza schermata. C (tasto nuovo) riporta alla schermata, con la squadra di prima già segnata. Il riepilogo di fine run e il registro di playtest riportano la squadra usata.
- Il roster e la dimensione della squadra sono dati (`data/config/roster.tres`); ogni mostro ha ora il suo ruolo scritto nel suo file.
- Scelte tecniche: squadra, run e tempo aspettano il segnale della schermata prima di partire, solo dove glielo si chiede (un interruttore per sistema, acceso in `main.tscn`): le scene di prova continuano a partire subito con la squadra scritta dentro. La scelta fatta si ricorda in una variabile fuori dalla scena, perché ricominciare la run ricarica la scena e azzera tutto il resto. Scena di prova: `scenes/tests/test_squad_select.tscn` (schermata di scelta, senza ondate).
- Verificato da riga di comando: nessun errore di script nelle ventiquattro scene. Con mouse e tasti simulati e immagine vera: all'avvio schermata aperta, gioco fermo, nessun nemico; Spazio, F2 e movimento non fanno niente; due clic e un tasto scelgono tre mostri; Invio con due soli non parte; il quarto è rifiutato; si può togliere e rimettere; il pulsante fa partire la run con Golem, Ondina e Kappa e le loro sei tecniche nelle caselle; R riparte con la stessa squadra senza schermata; C riapre la schermata con i tre già segnati. Ripetute le prove di Kappa, Driade, Ondina, attacchi base, knockdown, coda e run: invariate.
- Notato rileggendo il design: i tratti firma della Kitsune (la prima tecnica di ogni raffica in coda fa +30% di danno) e del Golem (contrattacco quando il domatore prende danno, una volta ogni 8 s) non sono ancora stati fatti. I sistemi da cui dipendono esistono già: sono un piccolo passo a parte, da fare quando Davide vuole.
- Aperto: durante la run niente a schermo ricorda che C cambia squadra (lo dicono la schermata di scelta e il riepilogo di fine run).
- Prossimo: passo 8, All-Out Attack (con l'effetto dell'Inchino e il tratto del Kappa).

## 2026-12-01 — Sprite nel gioco come segnaposto

- Fatto, con l'ok di Davide (piano approvato): i dati di mostri e nemici hanno un campo `sprite` e `sprite_size`; se lo sprite manca resta la forma di prima. Mostri: lo sprite sta su un riquadro inclinato come la camera (niente billboard) e appoggia i piedi a terra; l'alone bianco resta e l'anello del secondo tipo scende a terra. Nemici: lo shader dell'orda disegna lo sprite preso da una pila di immagini (una sola per tutto il MultiMesh); in mira si schiariscono, a terra sono schiacciati e scuriti, gli stati diventano una velatura (verde rallentato, giallo stordito, azzurro bagnato). Abbinamenti (scelti con Davide): Salamandra furetto, Kitsune furetto evoluto, Ondina medusa, Kappa medusa evoluta, Golem talpa, Driade talpa evoluta; sciami di Fuoco, Acqua e Terra con le versioni corrotte. Sciami di Natura, nemico base e Fuoco/Natura restano dischi. Scena di prova: `scenes/tests/test_sprites.tscn` (Ondina, Kappa e Driade, con i quattro sciami e F2).
- Scelte tecniche: tolto `.gdignore` da `art/sprites/`; nei file `.import` `detect_3d/compress_to=0`, così Godot non comprime gli sprite quando li vede in 3D. Lato del riquadro: 1,6 unità per i mostri, 1,0 per i nemici (nei dati). Le collisioni non cambiano.
- Verificato con Godot 4.7 da riga di comando: import senza errori; la scena di gioco e le 24 scene di prova (contando quelle del passo 7, arrivate nel frattempo) partono senza errori di script; disegnando su uno schermo virtuale (OpenGL software) si vedono gli sprite dritti, i mostri con anello e alone, i nemici corrotti e le velature degli stati.
- Aperto: gli sprite guardano tutti a sinistra (non si girano verso dove vanno); i corrotti sono grigi, da rigenerare viola; servono uno sprite di Natura e uno corrotto di Natura.

## 2026-12-01 — Sprite nella scelta della squadra

- Fatto, su richiesta di Davide: ogni carta della scelta della squadra mostra lo sprite del mostro (64 px ingranditi due volte, senza sfumature) sotto le fasce dei tipi; le carte sono più alte per fargli spazio. Un mostro senza sprite ha la carta di prima. File: `scripts/ui/squad_select.gd`.
- Verificato con Godot 4.7: la scena di gioco e le 24 scene di prova partono senza errori di script; la schermata, disegnata su uno schermo virtuale, mostra i 6 sprite sulle carte.

## 2026-12-01 — Sprite girati verso dove vanno

- Fatto, su richiesta di Davide: mostri e nemici con sprite si specchiano per guardare verso dove si muovono, e da fermi tengono l'ultima direzione. Mostri: si guarda di quanto si spostano nel mondo da un frame all'altro (Sprite3D `flip_h`). Nemici: si guarda la velocità; lo shader dell'orda riceve "specchiato sì o no" al posto della fascia del secondo tipo, che per gli sprite non serve. I nemici nascono guardando verso il domatore. Nuovo campo `sprite_faces_right` nei dati, acceso per le tre talpe (Golem, Driade, sciame di Terra), che nei concept guardano a destra.
- Verificato con Godot 4.7: 25 scene senza errori di script; disegnando la scena `test_sprites.tscn` i nemici ai due lati del domatore guardano verso di lui, talpe comprese.

## 2026-12-01 — Fase 2, passo 8: All-Out Attack

- Fatto: l'All-Out ha il suo sistema (`scripts/systems/all_out.gd`) e i suoi numeri in `data/config/all_out.tres`. La carica va da 0 a 100 e si vede in una barra in alto al centro; a 100 compare l'invito "ALL-OUT PRONTO: premi Q", che non scade. Con Q la squadra corre attorno al domatore per 0,4 secondi, poi ogni nemico a schermo prende la somma degli attacchi base dei tre mostri per 3, il doppio se è a terra; lampo bianco, carica a zero, e ognuno torna nella sua zona. A Focus aperto l'All-Out non parte. Durante la raccolta i mostri non fanno attacchi base e la carica non sale.
- Focus regalato come da design: +15 quando la carica arriva a 100, +30 quando l'All-Out colpisce.
- Regola di carica provvisoria, scelta da Claude perché le classi arrivano al passo 10: ogni tecnica lanciata dà 10 di carica, da qualunque mostro e in qualunque modo sia lanciata. Con le classi ognuna caricherà a modo suo, come dice il design.
- Completati i due pezzi del Kappa rimasti a metà al passo 6. Inchino: la tecnica lanciata dopo vale il doppio per la carica (la barra lo ricorda con "prossima tecnica x2"). Tratto firma: con il Kappa in squadra tutta la carica vale il 20% in più. L'anello tratteggiato attorno al domatore del passo 6 non c'è più: il raddoppio ora si legge sulla barra.
- L'All-Out è senza tipo: non prende debolezze e non manda a terra. Tasti nuovi: Q lancia, F4 (debug) riempie la carica. L'overlay di debug mostra la carica. Il riepilogo e il registro di playtest contano gli All-Out lanciati.
- Scelta tecnica: sistema a parte invece che dentro il combattimento, per non ingrossare un file già lungo; parla con squadra, orda, tempo e HUD solo con segnali. Scena di prova: `scenes/tests/test_all_out.tscn` (senza schermata di scelta né ondate); il sistema è anche in `main.tscn`, `test_kappa.tscn` e `test_squad_select.tscn`. Nelle altre scene di prova la barra non compare.
- Corretto di passaggio nell'orda: una linea o un cono di lunghezza zero colpiva tutti i nemici della mappa. In gioco non può succedere, perché la mira dà sempre una direzione; è saltato fuori da una prova scritta male. Ora non colpisce nessuno.
- Verificato da riga di comando: nessun errore di script nelle venticinque scene. Carica: 10 per tecnica, 100 alla decima, Q a 90 non fa niente, a 100 compare l'invito e il Focus sale di 15; oltre 100 non sale. Lancio: non parte a Focus aperto; a Focus chiuso il colpo arriva dopo 0,39 secondi con i mostri entro 1,06 unità dal domatore; 57 di danno ai nemici a schermo (19 × 3), 142,5 a quello a terra, 0 ai due fuori schermo; carica a 0, Focus +30; due secondi dopo i mostri sono tornati nelle loro zone. Su 60 nemici normali di cui 40 a schermo: sconfitti 40. Col Kappa: 12 per tecnica, 24 dopo un Inchino. Nel gioco vero con immagine: 164 nemici su 167 a schermo sconfitti dal colpo. Ripetute le prove di scelta della squadra, Kappa, Driade, Ondina, attacchi base, knockdown, coda e run: invariate.
- Numeri proposti e non presi dal design (segnaposto): 10 di carica per tecnica; raccolta di 0,4 secondi a 1 unità dal domatore. Dal design: carica 0-100, somma degli attacchi base ×3, doppio a terra, +15 e +30 di Focus, Inchino doppio, Kappa +20%.
- Prossimo: passo 9, passaggio agli 8 elementi. È un compito grande: prima un piano a passi.

## 2026-12-01 — Fase 2: tratti firma di Kitsune e Golem

- Fatto, perché erano rimasti indietro e i sistemi da cui dipendono esistono: i due tratti firma che mancavano. Ora tutti e sei i mostri hanno il loro.
- Kitsune: la prima tecnica di ogni raffica uscita dalla coda del Focus fa il 30% di danno in più, di qualunque mostro sia, finché la Kitsune è in squadra. Vale anche per il danno nel tempo che quella tecnica lascia a terra. Le tecniche lanciate coi tasti non lo prendono.
- Golem: quando il domatore perde HP, il Golem risponde con un'onda d'urto attorno a sé (raggio 3, danno 10), al massimo una volta ogni 8 secondi. Se lo scudo ferma il colpo, l'onda non parte. Come gli attacchi base, non manda a terra.
- Verificato da riga di comando: nessun errore di script nelle venticinque scene. Raffica Frana + Eruzione: 15,6 e 14 (12 × 1,3 alla prima); Frana lanciata col tasto: 12; raffica Eruzione + Frana: 18,2 e 12. Onda d'urto: 10 ai nemici a 2 e 2,8 unità dal Golem, 0 a quello a 4; un secondo colpo subito dopo non la fa ripartire; con lo scudo niente; a ricarica finita riparte. Ripetute tutte le prove dei passi precedenti: invariate.
- Numeri proposti e non presi dal design (segnaposto): onda d'urto raggio 3 e danno 10. Dal design: +30%, una volta ogni 8 secondi.
- Scelta di lettura: il +30% vale per la prima tecnica della raffica di chiunque sia, non solo per quelle della Kitsune.

## 2026-12-01 — Fase 2, passo 9, pezzo 1: tabella degli 8 elementi

- Piano del passo 9 approvato da Davide, in quattro pezzi: 1) tabella degli elementi, 2) segni, 3) reazioni, 4) anteprima in Focus. Davide ha chiesto tutte e 12 le reazioni subito, anche quelle che i sei mostri attuali non possono far scattare (hanno solo Fuoco, Acqua, Terra e Natura).
- Fatto: il ciclo dei 4 tipi è sostituito dalla tabella degli 8 elementi del design. La tabella sta in `data/types/chart.tres`: una riga per elemento con le sue due debolezze; le resistenze sono calcolate a specchio. Quattro elementi nuovi nei dati (Aria, Fulmine, Metallo, Corruzione) con i loro colori, e quattro sciami nuovi, uno per elemento. Nel gioco ora nascono nemici di tutti e 8 gli elementi.
- Regole: colpo sulla debolezza ×1,5; colpo su una resistenza ×0,5 e mai knockdown; per i nemici con due elementi si somma (+1 debolezza, −1 resistenza) e un nemico non è mai debole a un suo elemento.
- Mira: i nemici che resistono alla tecnica quasi non si accendono, e il conteggio li dice ("8 colpiti · 2 a terra · 2 resistono").
- Verificato da riga di comando: nessun errore di script nelle ventisette scene. La tabella calcolata coincide con quella del design in tutte le 64 caselle (debolezze e resistenze confrontate una per una). Doppi elementi: Acqua su Fuoco/Natura neutro, Terra su Fuoco/Fulmine debolezza, Fuoco su Acqua/Terra resistenza, Fuoco su Fuoco/Natura neutro. In gioco, Frana (Terra, 12) su una specie per elemento: 18 e a terra Fuoco e Fulmine, 6 Natura e Aria, 12 gli altri. Attacco base di Terra (6): 9, 3, 6, nessun knockdown. Ripetute le prove vecchie: cambiano solo i numeri che dipendevano dal ciclo (per esempio la Frana manda a terra il Fuoco e non più l'Acqua; i Rovi fanno metà danno al Fuoco).
- Conseguenza: con la tabella nuova Terra non colpisce più la debolezza dell'Acqua. I sei mostri restano con i loro elementi, come deciso.
- Scena di prova: `scenes/tests/test_elements.tscn` (tutti gli 8 sciami, senza scelta della squadra né ondate).
- Prossimo: pezzo 2, i segni.

## 2026-12-01 — Fase 2, passo 9, pezzo 2: segni

- Fatto: ogni colpo con un elemento lascia sul nemico il segno di quell'elemento per 4 secondi (la durata è in `data/types/chart.tres`). Un nemico porta un solo segno: uno nuovo sostituisce il vecchio e fa ripartire il tempo. I nemici nascono senza segno. Lasciano il segno anche gli attacchi base e i colpi da 0 danni (Nebbia, Gorgo); un colpo senza elemento, come l'All-Out, non lo lascia e non toglie quello che c'è.
- Lo stato "bagnato" del passo 5 non esiste più: era il caso particolare dell'Acqua, ora è il segno dell'Acqua. Rallentato e stordito restano e convivono con il segno.
- A schermo: il segno è un rombo del colore dell'elemento in alto a destra del nemico. I nemici disegnati con uno sprite, che non mostrano l'elemento con il colore, hanno in alto a sinistra uno o due tondini con i colori dei loro elementi. I nemici a disco lo dicono già con il colore del disco e non hanno tondini.
- Verificato da riga di comando: nessun errore di script nelle ventisette scene. Attacco base di Terra: segno di Terra; tecnica d'Acqua da 0 danni un secondo dopo sul secondo e sul terzo: segno d'Acqua (sostituito sul secondo); proiettile di Fuoco: segno di Fuoco; ogni segno sparisce 4 secondi dopo il suo colpo; un colpo senza elemento non cambia niente; rallentato, stordito e segno insieme danno allo shader il codice atteso. Con immagine vera: rombi e tondini si vedono, con i colori giusti.
- Prossimo: pezzo 3, le reazioni.

## 2026-12-01 — Fase 2, passo 9, pezzo 3: reazioni

- Fatto: le 12 reazioni del design, una per file in `data/reactions/`, elencate nella tabella degli elementi. Una reazione scatta quando il colpo di lancio di una tecnica trova su un nemico il segno di un altro elemento che reagisce col suo, in qualunque ordine. Il segno si consuma e la tecnica non ne lascia uno nuovo. Gli attacchi base non fanno mai reazioni, e nemmeno il danno che una tecnica continua a fare dopo il lancio (terreno ardente, rovi). La reazione scatta anche se il colpo uccide il nemico.
- Ogni reazione è fatta di numeri nei dati, non di codice suo: raggio, danno, fermo, rallentamento, più danno subito, danno nel tempo, scossa a catena, cura, area che resta a terra. Il danno delle reazioni è senza elemento: niente debolezze, niente segni, niente altre reazioni.
- Gli effetti, tutti segnaposto: Vapore ferma i nemici entro 2 unità per 1,5 s; Incendio fa 6 danni entro 1,5 unità; Vampata 4 danni entro 3 unità; Arroventato 4 danni al secondo per 4 s; Folgorazione scossa a catena di 3 salti da 6 danni; Fango rallenta del 40% per 4 s; Fioritura cura l'1% degli HP del domatore per ogni nemico che reagisce; Ruggine +25% di danno subito per 5 s; Radici ferma per 2 s; Tempesta di sabbia entro 2,5 unità ferma per 0,8 s e rallenta del 40% per 3 s; Conduttore catena di 6 salti da 4 danni; Temporale area di raggio 2,5 che fa 6 danni al secondo per 3 s.
- Due stati nuovi dei nemici: "prende più danno" (bordo o velatura color ruggine) e "danno nel tempo" (anello o velatura arancione).
- A schermo: lampo a terra dove i nemici hanno reagito, tratti della scossa a catena, e in alto per un attimo il nome della reazione con il numero di nemici ("Vapore x5"). Il registro di playtest conta i nemici che hanno fatto una reazione.
- Con i sei mostri di adesso (Fuoco, Acqua, Terra, Natura) in gioco possono scattare 5 reazioni: Vapore, Incendio, Fango, Fioritura, Radici. Le altre 7 chiedono Aria, Fulmine o Metallo. Per vederle tutte c'è `scenes/tests/test_reactions.tscn`: il tasto T fa scattare la reazione successiva attorno al cursore.
- Limite voluto: quando reagiscono in tanti insieme, ognuno prende il proprio effetto, ma gli effetti sui vicini partono al massimo da 12 nemici e le scosse a catena da 4, per non rallentare il gioco.
- Verificato da riga di comando: nessun errore di script nelle ventotto scene. Tutte e 12 le reazioni provate una per una nei due ordini, con l'effetto atteso sul nemico e sui vicini. Non reagiscono: due attacchi base, due tecniche dello stesso elemento, una coppia senza reazione (Terra poi Fulmine: il segno viene solo sostituito). Dopo una reazione il segno è consumato. Una tecnica che uccide il nemico segnato fa scattare lo stesso l'Incendio sui vicini. Sessanta nemici che reagiscono insieme: tutti e 60 fermi, 0,34 millisecondi. Con immagine vera: le 12 reazioni col tasto T, nome a schermo e stati visibili. Ripetute le prove vecchie: invariate.
- Prossimo: pezzo 4, il conteggio delle reazioni nell'anteprima della mira.

## 2026-12-01 — Fase 2, passo 9, pezzo 4: reazioni nell'anteprima della mira

- Fatto: mirando una tecnica in Focus il conteggio dice anche quanti nemici farebbero una reazione, come nell'esempio del design: "14 colpiti · 6 a terra · 3 reazioni". Se ci sono nemici che resistono lo aggiunge in coda ("· 2 resistono"). Il numero si aggiorna da solo mentre i segni scadono.
- Verificato da riga di comando: su otto nemici (tre col segno d'Acqua, due di Terra, uno di Fuoco) la mira di Fuoco conta 3 reazioni, d'Acqua 3, di Natura 6, di Terra 3, di Fulmine 3, di Corruzione 0; dopo 4,2 secondi di gioco, scaduti i segni, 0.
- Il passo 9 è finito: tabella degli elementi, segni, reazioni e anteprima. `CLAUDE.md` aggiornato: gli 8 elementi ora sono nel codice.
- Aperto dal passo 9: i nemici a disco non hanno i tondini dell'elemento (lo dicono col colore); le 7 reazioni con Aria, Fulmine e Metallo in gioco non possono scattare finché nessun mostro ha quegli elementi; la particolarità della Corruzione e le sue reazioni sono ancora da decidere nel design; lampi e scosse delle reazioni sono disegnati a terra e nella folla si vedono poco.
- Prossimo: passo 10, le tre classi. Prima va deciso con Davide come ripensare lo Specialista.

## 2026-12-01 — Fase 2, passo 10: le tre classi del domatore

- Davide ha detto di aggiungere le classi. Lo Specialista è fatto com'è scritto oggi nel design, anche se il design stesso dice che va ripensato (una serie dello stesso elemento rinuncia alle reazioni): quando Davide decide, cambiano i suoi numeri o la sua regola, non il resto.
- Fatto: tre classi nei dati (`data/classes/`), scelte nella schermata di inizio run sotto i mostri, con il clic o con i tasti 7, 8 e 9. Per partire servono tre mostri e una classe. R ricomincia con la stessa squadra e la stessa classe. La classe compare sopra la barra dell'All-Out, nel riepilogo e nel registro di playtest.
- Specialista. Carica: le tecniche dello stesso elemento in fila valgono 5, 8, 12, 17, 25 e poi sempre 25; un elemento diverso fa ripartire da 5. Bonus: ogni passo della serie dà +5% di danno alle tecniche, fino a +25%. All-Out: prende l'elemento della serie e manda a terra chi gli è debole (chi gli resiste prende metà danno).
- Stratega. Carica: +10 per ogni tecnica di un mostro diverso dal precedente, +15 in più quando tutti e tre lanciano entro 2 secondi di gioco. Bonus: l'ultima tecnica di una raffica dalla coda in cui lanciano tutti e tre i mostri fa +30% di danno. All-Out: ogni nemico debole a uno degli elementi della squadra prende il colpo sulla debolezza; gli altri prendono il danno normale, senza resistenze.
- Cacciatore. Carica: +4 per ogni nemico mandato a terra; le tecniche da sole non caricano. Bonus: i nemici restano a terra 3,5 secondi invece di 2,5. All-Out: elimina subito i nemici a terra sotto il 30% degli HP massimi.
- La regola provvisoria del passo 8 (10 di carica per tecnica) resta solo dove non c'è una classe, cioè nelle scene di prova senza schermata di scelta. L'Inchino e il tratto del Kappa valgono con tutte le classi; col Cacciatore l'Inchino raddoppia la carica dei knockdown fatti dopo la tecnica successiva.
- Non fatto, perché gli élite sono della fase 3: i +20 del Cacciatore per un élite a terra.
- Scelta tecnica: il conto della serie dello Specialista è tenuto due volte, dal sistema All-Out per la carica e dal combattimento per il danno, con la stessa regola letta dagli stessi dati; così nessuno dei due dipende dall'ordine in cui sentono il lancio. Scena di prova: `scenes/tests/test_classes.tscn` (schermata di scelta, senza ondate).
- Verificato da riga di comando: nessun errore di script nelle ventinove scene. Specialista: carica 5, 13, 25, 42, 67, 92 con sei tecniche di Terra, poi +5 con una di Fuoco; danno della Frana 12,6, 13,8, 15 ai passi 1, 3 e 5; All-Out con la serie di Fuoco: 85,5 e a terra il nemico di Natura, 28,5 quelli di Terra e d'Acqua, 57 quello di Fuoco. Stratega: Golem +10, ancora Golem +0, Salamandra +10, Kitsune +10 e +15 di premio; tre mostri in 2,6 secondi niente premio; raffica di tre 15,6, 14, 20,8, raffica di due senza bonus all'ultima; All-Out 85,5 a tutti i nemici deboli a un elemento della squadra. Cacciatore: 0 dalle tecniche a vuoto, +12 per tre knockdown, 3,5 secondi a terra; l'All-Out elimina il nemico a terra con 2 HP su 10 e non gli altri. Con mouse e tasti simulati: senza classe non si parte, clic e tasto 9 scelgono la classe, R la tiene, C riapre la schermata. Ripetute le prove vecchie: invariate.
- Aperto: come ripensare lo Specialista; i numeri sono quelli del design e non sono stati provati giocando.
- Prossimo: passo 11, ondate con l'elemento dominante che cambia ogni 60 secondi e run da 10 minuti.

## 2026-12-01 — Fase 2, passo 11: ondate con l'elemento dominante, run da 10 minuti

- Fatto: la run del gioco dura ora 10 minuti e segue una scaletta di dieci tratti da un minuto, scritta in `data/waves/fase_2.tres`. Minuti 0-2: ondate di un solo elemento, poche e più lente (velocità ×0,8). Minuti 2-9: un elemento dominante, il 70% dei nemici, che cambia a ogni minuto. Minuto 9-10: ondata mista più fitta. L'elemento di ogni tratto è scelto a caso tra gli 8, mai uguale a quello appena finito. Chi arriva a 10:00 ha vinto, come deciso per la fase 2.
- Il cambio è annunciato 5 secondi prima. In alto a destra, sotto l'orologio: l'ondata in corso ("Ondata di Fuoco", "Ondata: soprattutto Acqua", "Ondata mista") con un quadratino del colore dell'elemento, e sotto l'annuncio che lampeggia ("Tra 3 s: Terra"). Il conto alla rovescia segue il tempo di gioco: a Focus aperto rallenta.
- Ogni tratto della scaletta è fatto di quattro numeri nei dati: durata, nemici al secondo, quota dell'elemento dominante, velocità dei nemici. Per cambiare la scaletta si cambia il file, non il codice. La vecchia scaletta della fase 1 (salita regolare, senza elementi) funziona ancora e resta nella scena `test_run.tscn`.
- Numeri proposti e non presi dal design (segnaposto): nemici al secondo da 1 al primo minuto a 5,5 al nono, 8 nell'ultimo; 70% di dominante; velocità ×0,8 nei primi due minuti; tetto di 300 nemici vivi. Dal design: tratti da 60 secondi, annuncio 5 secondi prima, primi due minuti di un solo elemento, ultimo minuto misto e fitto, 10 minuti.
- Non fatto, perché è della fase 3: élite ai minuti 3, 5, 7 e 9, e boss al minuto 10.
- Scena di prova: `scenes/tests/test_waves.tscn`, la stessa scaletta in piccolo (tratti da 12 secondi, due minuti in tutto), senza schermata di scelta.
- Verificato da riga di comando: nessun errore di script nelle trenta scene. Una run intera fatta scorrere accelerata: dieci tratti, elemento sempre diverso dal precedente, annuncio a 5,0 secondi da ogni cambio, 100% di nemici dell'elemento nei primi due tratti e tra il 56% e l'86% nei tratti a dominante (su 30-66 nemici per tratto), 0% nell'ultimo, velocità 2,0 nei primi due e 2,5 dopo, fine a 2:00 con esito "sopravvissuto". Con immagine vera: scritte e quadratini in alto a destra; a Focus aperto il conto scende di 0,16 in un secondo reale. Ripetute le prove vecchie: invariate.
- Aperto: 10 minuti con questi numeri non sono stati giocati da nessuno; la curva va guardata al passo del gate.
- Prossimo: passo 12, level-up con le carte.

## 2026-12-01 — Fase 2, passo 12: level-up con le carte

- Piano approvato da Davide: esperienza e livelli, carte, effetti delle carte. Le tre cose che il design non dice le ha lasciate decidere a Claude: quanta esperienza serve (20 nemici per il primo livello, 20 in più a ogni livello), quante carte (21, tutte segnaposto), e "al massimo 4 tratti per mostro" letto come al massimo 4 carte per mostro.
- Fatto: sistema Progressione (`scripts/systems/progression.gd`) con i suoi numeri in `data/config/progression.tres`. Ogni nemico sconfitto dà esperienza; una barra in fondo allo schermo, sotto il Focus, dice il livello. A ogni livello il gioco si ferma del tutto e compaiono 3 carte: se ne sceglie una col clic o con i tasti 1, 2, 3. Il tasto 4 rimescola, due volte per run. Scelta la carta il gioco riparte com'era, anche se si era in Focus. Due livelli presi insieme danno due scelte di fila.
- Le carte escono con le quote del design: 60% una tecnica di un mostro in squadra, 25% una reazione (solo se la squadra ha i suoi due elementi), 15% il domatore. Mai due carte uguali nella stessa proposta. Un mostro che ha già preso 4 carte non ne riceve altre. La stessa carta può uscire di nuovo e si somma.
- Ogni carta è un file in `data/cards/` e cambia un numero solo: dodici per le tecniche (una ciascuna: durata, raggio, danno, ricarica), cinque per le reazioni che i mostri di adesso possono fare, quattro per il domatore (+20 di Focus massimo, +10% di velocità, +20 HP massimi, Focus che si ricarica più in fretta). Per aggiungere una carta si crea un file, non si scrive codice.
- Il registro di playtest riporta il livello raggiunto, le rimescolate usate, le carte scelte e quelle scartate, come chiede il design.
- Scelta tecnica: tecniche, reazioni, domatore e Focus lavorano ora su una copia dei loro dati fatta a inizio run, e le carte cambiano la copia. Così i file restano intatti e ricominciare la run riparte dai valori veri. La carta scelta viene annunciata con un segnale e a cambiare il numero è il sistema che lo possiede. Tasto di debug: L sale di livello subito. Scena di prova: `scenes/tests/test_level_up.tscn`.
- Fatto in un commit solo invece dei tre annunciati: i tre pezzi non stanno in piedi da soli.
- Verificato da riga di comando: nessun errore di script nelle trentuno scene. Diciannove nemici: livello 1; il ventesimo: livello 2, gioco fermo, schermata aperta con tre carte adatte alla squadra; Spazio non apre il Focus. Due rimescolate danno carte tutte diverse, la terza è rifiutata. Ogni carta cambia il suo numero (per esempio Colata da 4 a 6 secondi, Focus massimo da 100 a 120, HP da 100 a 120 con i 20 in più subito) e il file resta com'era. Su 3000 proposte: 61% tecniche, 25% reazioni, 15% domatore, nessun doppione, solo le 12 carte che hanno senso per Golem, Salamandra e Kitsune. Golem con 4 carte: nessuna sua carta in 500 proposte. Due livelli insieme a Focus aperto: due scelte, poi il gioco riparte a velocità 0,15. Ricaricata la scena: tutto ai valori dei file. Con mouse e immagine vera: schermata leggibile, clic su Rimescola e su una carta. Nel gioco vero, una run corta: livello 2, una carta scelta e due scartate nel registro. Ripetute le prove vecchie: invariate (quelle che giocano una run sono state aggiornate perché scelgano una carta).
- Aperto: gli effetti delle carte sono segnaposto e nessuno li ha provati giocando; le 7 reazioni con Aria, Fulmine e Metallo non hanno carte; il design parla di carte che allargano raggio e gittata, e di "tratti" dei mostri che qui sono solo potenziamenti delle tecniche.
- Prossimo: passo 13, il gate della fase 2.

## 2026-12-01 — Linee evolutive: proposta da provare su Midjourney

- Scelte di Davide: 8 linee, una per elemento, 3 stadi ciascuna, l'elemento non cambia evolvendo; furetto, talpa e medusa restano e si rifanno.
- Fatto: `docs/LINEE_EVOLUTIVE.md` con le 8 linee (furetto Fuoco, medusa Acqua, talpa Terra, lumaca Natura, colibrì Aria, lemure catta Fulmine, istrice Metallo, tarsio Corruzione), i tratti fissi di ogni sagoma, il rischio somiglianze da controllare e i 24 prompt pronti. Procedura per tenere la stessa creatura tra gli stadi: Edit Model della V8.2 con gli stadi precedenti come riferimento, piano B `--oref` della V7. Le pagine della documentazione di Midjourney non si aprivano da qui: le informazioni vengono dai riassunti della ricerca, da confermare. Rimando in `AMBIENTAZIONE.md`.
- Nessun codice toccato; `DESIGN.md` non toccato (evoluzioni ancora fuori dal prototipo).
- Aperto: prova di fattibilità di Davide (prima talpa e lemure), misura degli stadi nel gioco, quali stadi usa l'orda, se le linee diventano il nuovo roster, nomi, link del riferimento di stile.

## 2026-12-01 — Linee evolutive: prompt corretti, si parte dal lemure

- Perché le prime prove erano lontane dai prompt: i PNG di Midjourney hanno il prompt scritto dentro. Evoluti fatti prima delle forme base e solo a parole (nessuna immagine di riferimento), `--chaos 20` in tutti, `--profile` in sei su otto, prompt con 6-9 dettagli. Da qui le correzioni in `docs/LINEE_EVOLUTIVE.md` ("Regole" e "Prima di generare"): prompt corti con la creatura all'inizio, niente chaos, personalizzazione spenta, `--stylize 50`. Lezione 8 in `AMBIENTAZIONE.md`.
- Deciso da Davide: una linea alla volta, si parte dal lemure; le altre sette restano nel file come bozze. Design del lemure: la coda ad anelli è una batteria che si accende stadio dopo stadio; tre sagome (palla, a quattro zampe con la coda alzata, seduto a braccia aperte con la coda ad antenna), dalla posa al sole e dalle sfide di coda dei lemuri veri.
- Aperto: prova del lemure su Midjourney (Davide), poi anteprima a 64 px; link del riferimento di stile; account autore dei PNG delle prime prove (adam_samson) da chiarire.

## 2026-12-01 — Lemure: prima prova riuscita

- Fatto: i 3 stadi del lemure generati da Davide con i prompt nuovi, piaciuti, salvati in `art/concept/lemure_1.png`, `lemure_2.png`, `lemure_3.png` (convertiti in PNG). Passati dallo script in una cartella di prova: la coda come batteria si legge a 64 px, le tre sagome sono diverse, niente Pikachu. Non messi in `art/sprites/`, perché vanno ancora ritoccati.
- Lista dei ritocchi in `docs/LINEE_EVOLUTIVE.md` (sezione del lemure), con le richieste in inglese da dare a un programma che modifica le immagini: faccia bianca con maschera nera allo stadio 3, pelo più chiaro e scintilla più grande allo stadio 2, una scintilla gialla allo stadio 1. Davide prova con ChatGPT.
- Aperto: ritocchi; occhi ambra che spariscono a 64 px; prossima linea; account autore dei PNG delle prime prove (adam_samson).

## 2026-12-01 — Linee evolutive: talpa dal naso a stella

- Scelta di Davide: seconda linea la talpa. Proposta in `docs/LINEE_EVOLUTIVE.md` (sezione 3): talpa dal naso a stella (animale vero, 22 appendici attorno alle narici); il naso sboccia e, con gli artigli, passa da carne rosa ad arenaria; il corpo resta velluto marrone; occhi sempre chiusi a mezzaluna (gli occhi piccoli spariscono a 64 px). Sagome: pallina con le manone alzate, in piedi che annusa, bassa e larga con gli artigli a terra. Il rosa solo da cucciolo, per non confondersi con la Corruzione. I vecchi concept della talpa corazzata non fanno più da riferimento.
- Aperto: ok di Davide sul cambio di animale e prova su Midjourney.
- Poi: Davide ha scartato la talpa dal naso a stella ("è semplicemente una talpa": il gioco è di mostri). Deciso: talpa-geode (testa e zampe di talpa, corpo di pietra che si crepa e si apre in una corona di cristalli giallo-ocra), e da ora tutte le linee più mostro che animale, lemure escluso. Regola scritta in `LINEE_EVOLUTIVE.md` e in `AMBIENTAZIONE.md`. Somiglianze alte da controllare: Geodude, Roggenrola, Boldore, Carbink.
- Poi: Davide ha scartato lo stadio 2 della talpa-geode in piedi ("in piedi e poi di nuovo a quattro zampe non ha senso"). Ora tutti e tre gli stadi sono bassi a terra: palla, ovale a quattro zampe con una crepa lungo la schiena, adulta larga con la corona di cristalli. Regola nuova in `LINEE_EVOLUTIVE.md`: la postura cambia in una direzione sola.
- Poi, da Davide: stadio 2 senza corpo a geode, la pietra solo sulla schiena come uno scudo, e muso a trivella (rischio Drilbur/Excadrill segnalato). Di conseguenza allo stadio 3 la corona di cristalli esce dallo scudo. Aperto: il muso degli stadi 1 e 3 rispetto alla trivella.
- Deciso da Davide: la trivella compare allo stadio 2 e resta, più grande, allo stadio 3; lo stadio 1 tiene il muso a punta col naso rosa.
- Poi, da Davide, stadio 3: occhi aperti e agguerriti, trivella che occupa tutta la faccia, corpo che è un unico geode coi cristalli. Lettura scritta nel file: il cucciolo nasce nel geode, da giovane se lo porta sulla schiena come scudo, da adulta la pietra la ricopre tutta.
- Poi: lo stadio 3 generato da Davide è cambiato troppo poco rispetto allo stadio 2. Causa probabile: i riferimenti (stadi 1 e 2) vengono copiati, e il prompt diceva "same creature as the references". Nuovo prompt che comincia da ciò che cambia, senza quella frase e senza pelo; lo stadio 3 si genera senza immagini di riferimento, solo `--sref`. Regola aggiunta alla procedura: più il cambio è grande, meno riferimenti.

## 2026-12-01 — Talpa-geode: forme scelte

- Fatto: i 3 stadi della talpa-geode generati e scelti da Davide, salvati in `art/concept/talpa_geode_1.png`, `talpa_geode_2.png`, `talpa_geode_3.png`. Passati dallo script in una cartella di prova, accanto al lemure.
- Annotati in `docs/LINEE_EVOLUTIVE.md` tre ritocchi: stadio 3 blu con crepe rosse (a 64 px sembra Acqua o Fuoco, non Terra), zampe dello stadio 1 che diventano rosa Corruzione, stadi 2 e 3 con la stessa sagoma.
- Prossimo: terza linea.

## 2026-12-01 — Linee evolutive: medusa-ciclope

- Scelta di Davide: terza linea la medusa. Proposta in `docs/LINEE_EVOLUTIVE.md` (sezione 2): i tre stadi sono le tre forme vere della vita di una medusa (polipo attaccato a terra, efira a stella, medusa adulta), con un occhio solo grande al centro come tratto da mostro e filo tra stadi così diversi; tentacoli d'acqua allo stadio 3. Si generano tutti e tre senza immagini di riferimento. Somiglianze da controllare: Jellicent, Tentacruel, Lileep.
- Aperto: prova su Midjourney.

## 2026-12-01 — Medusa-ciclope: forme scelte

- Fatto: i 3 stadi generati e scelti da Davide, salvati in `art/concept/medusa_ciclope_1.png`, `medusa_ciclope_2.png`, `medusa_ciclope_3.png`. A 64 px l'occhio si legge in tutti e tre. Ritocchi annotati in `docs/LINEE_EVOLUTIVE.md`: ombre lilla che diventano viola orda (stadi 1 e 3), bordi rosa Corruzione (stadio 2), tentacoli d'acqua e occhio agguerrito (stadio 3, facoltativo).
- Prossimo: quarta linea.

## 2026-12-01 — Linee evolutive: lumaca-felce

- Scelta di Davide: quarta linea la lumaca. Proposta in `docs/LINEE_EVOLUTIVE.md` (sezione 4): al posto del guscio una felce viva arrotolata a spirale (i germogli delle felci hanno la forma di un guscio), che stadio dopo stadio si srotola (spirale, uncino, ventaglio); corpo a foglia preso dalla lumaca di mare Elysia chlorotica; occhi grandi sulle antenne; sempre bassa. Si genera senza immagini di riferimento. Idea per la corrotta dal parassita Leucochloridium (antenne gonfie a strisce che pulsano). Somiglianze da controllare: Bulbasaur, Torterra.
- Aperto: prova su Midjourney.

## 2026-12-01 — Sprite lisci a 256 px, senza palette

- Deciso da Davide: gli sprite restano come li genera Midjourney. Confronto fatto prima di decidere: a 1920×1080 un mostro è alto circa 128 px sullo schermo (camera a 18,5 di distanza, campo di 40°, sprite alto 1,6), quindi la riduzione a 64 px buttava via metà del dettaglio; la palette cambiava i colori (lilla in viola orda, rosa in rosa Corruzione, grigio chiaro del lemure in scuro).
- Fatto: `tools/sprite_pipeline.py` ora toglie solo sfondo, ombre e pezzetti staccati e riduce a 256 px in modo liscio, coi colori originali; l'anteprima mostra anche la grandezza a schermo. Rigenerati i 18 sprite di `art/sprites/` (i 9 vecchi e i 9 delle linee evolutive). Nel gioco gli sprite si disegnano lisci con le mipmap: `scenes/monster.tscn` (filtro lineare con mipmap), `shaders/enemy_disc.gdshader` e `scripts/systems/horde.gd` (pila degli sprite dei nemici con le mipmap), `scripts/ui/squad_select.gd` (ritratti delle carte), import degli sprite con le mipmap. `DESIGN.md` (style bible e pipeline), `AMBIENTAZIONE.md`, `CLAUDE.md` e `LINEE_EVOLUTIVE.md` aggiornati.
- Verificato con Godot 4.7 da riga di comando: import senza errori; la scena di gioco e le 27 scene di prova partono senza errori di script; disegnando `test_sprites.tscn` su uno schermo virtuale mostri e nemici si vedono lisci e nitidi, coi colori originali.
- Aperto: élite e boss in proporzione (circa 384 e 640 px) quando arriveranno; i ritocchi delle linee causati dalla palette non servono più (segnati nel file).

## 2026-12-01 — Lumaca-felce: stadio 2 che cambia di più

- Da Davide: allo stadio 2 cambiava solo la felce. Ora anche le antenne si allungano con foglioline e il corpo si allunga con balze di foglia ondulate sui fianchi; allo stadio 3 crescono ancora. Prompt degli stadi 2 e 3 aggiornati in `docs/LINEE_EVOLUTIVE.md`.

## 2026-12-01 — Lumaca-felce: forme scelte

- Fatto: i 3 stadi generati e scelti da Davide, in `art/concept/lumaca_felce_1.png`, `_2`, `_3`, e i loro sprite da 256 px in `art/sprites/` (importati con le mipmap). La felce si legge nei tre stadi. Ritocco annotato: gli occhi cambiano colore a ogni stadio e allo stadio 3 sono rosa-rossi, vicini alla Corruzione.
- Prossimo: quinta linea.

## 2026-12-01 — Linee evolutive: istrice-calamita

- Scelta di Davide: quinta linea l'istrice. Proposta in `docs/LINEE_EVOLUTIVE.md` (sezione 7): il corpo è una calamita e gli aculei schegge di ferro; stadio dopo stadio gli aculei passano da distesi, ad archi come la limatura di ferro, a sospesi attorno al corpo (l'istrice vero non lancia gli aculei: questo sì). Coda a sonaglio di tubi di metallo, dall'istrice crestato vero. Somiglianze da controllare: Togedemaru, Ferrothorn, Magnemite.
- Aperto: se allo stadio 3 gli aculei sospesi spariscono nello script (toglie i pezzetti staccati), va cambiato lo script.
- Poi: Davide ha scartato l'istrice-calamita. Al suo posto la tartaruga alligatore che diventa cyborg (sezione 7 di `docs/LINEE_EVOLUTIVE.md`): un bullone allo stadio 1, metà guscio d'acciaio, occhio meccanico e mascella d'acciaio allo stadio 2, tutta armatura, pistoni ed esca di metallo allo stadio 3; luci bianche. Somiglianze alte da controllare: Chewtle e Drednaw (niente corno), Blastoise (niente cannoni).

## 2026-12-01 — Linee evolutive: gli stadi crescono, la tartaruga cambia sagoma

- Da Davide: gli stadi non possono restare grandi uguali, e tra stadio 1 e 2 della tartaruga cambiava troppo poco. Errore mio: la regola 1 di `docs/LINEE_EVOLUTIVE.md` diceva che gli stadi si riconoscono dalle proporzioni e non dalla grandezza. Ora gli stadi crescono: 70%, 100%, 140% di un mostro di oggi (1,1 / 1,6 / 2,2 unità, circa 90, 128 e 180 px a 1080p), da mettere nei dati (`sprite_size`) quando le evoluzioni entreranno nel gioco; numeri segnaposto. Regola nuova: ogni stadio cambia la sagoma, non solo i dettagli.
- Fatto: `tools/sprite_pipeline.py` crea anche `art/sprites/_linee.png`, con i tre stadi di ogni linea affiancati alla loro grandezza. Tartaruga cyborg riscritta: tonda e piccola; poi lunga e bassa, testa in un elmo con un solo occhio meccanico, pinne d'acciaio alte, coda lunga a segmenti; poi cupola enorme di punte, tagliola spalancata, esca-luce su un cavo, pistoni.

## 2026-12-01 — Tartaruga cyborg: forme scelte

- Fatto: i 3 stadi generati e scelti da Davide, in `art/concept/tartaruga_cyborg_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). In `_linee.png` la crescita si legge. Ritocchi annotati: troppo scura sul fondo scuro; bocca rossa e artigli gialli allo stadio 3 (colori di Fuoco e Fulmine); stadio 1 già con occhio meccanico.
- Prossimo: sesta linea.

## 2026-12-01 — Linee evolutive: colibrì-vortice

- Scelta di Davide: sesta linea il colibrì. Proposta in `docs/LINEE_EVOLUTIVE.md` (sezione 5): le ali si moltiplicano (2, 4, 6, fino a un anello di vento), il becco diventa una lancia (dal colibrì spadaccino, l'unico uccello col becco più lungo del corpo), allo stadio 3 il corpo finisce in un vortice. Azzurrino e bianco, niente verde e rosso. Somiglianze da controllare: Swablu, Altaria, Tornadus, Ninjask.

## 2026-12-01 — Colibrì-vortice: forme scelte

- Fatto: i 3 stadi generati e scelti da Davide, in `art/concept/colibri_vortice_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Le sagome cambiano bene e il vortice resta dopo lo script. Ritocchi annotati: stadio 3 con ombre lilla e viola (colore dell'orda); allo stadio 2 si vedono due ali invece di quattro.
- Prossimo: settima linea.

## 2026-12-01 — Linee evolutive: furetto-miccia

- Scelta di Davide: settima linea il furetto. Proposta in `docs/LINEE_EVOLUTIVE.md` (sezione 1): il corpo si allunga a ogni stadio (pallina che dorme, arco della danza di guerra, S avvolta) e mette zampe con le fiamme in punta (4, 6, 8); fuoco su zampe e coda, strisce di brace sulla schiena. Dal furetto vero: corpo lungo, sonni lunghi, danza di guerra. Il furetto evoluto resta il riferimento di stile, non è più uno stadio. Somiglianze da controllare: Furret, Quilava, Centiskorch.
- Poi, da Davide: niente figure che dormono, sono difficili da animare. Stadio 1 del furetto ora sveglio e curioso; regola aggiunta in `docs/LINEE_EVOLUTIVE.md`.
- Poi, da Davide: il furetto è lungo anche da piccolo, niente pallina. Stadio 1 ora lungo e dritto, basso a quattro zampe; le sagome cambiano per come si piega il corpo (dritto, arco, S).
- Poi, da Davide: furetto-miccia scartato. Nuovo furetto mascherato: stadio 1 con una piccola maschera di fuoco, stadio 2 maschera e metà coda in fiamme, stadio 3 maschera, pizzetto, mantello di fiamme e coda in fiamme. Corpo sempre lungo, pelo rosso scuro e crema. Da controllare Typhlosion (mantello su collo e spalle).
- Poi, da Davide: stadio 2 del furetto molto più lungo, ma sempre con quattro zampe, e con un ciuffo ribelle sulla testa, che resta di pelo (più grande) allo stadio 3.

## 2026-12-02 — Furetto mascherato: forme scelte

- Fatto: i 3 stadi generati e scelti da Davide, in `art/concept/furetto_mascherato_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Ritocchi annotati: il ciuffo è venuto di fuoco invece che di pelo; ombre lilla e grigio-azzurre sul pelo crema.
- Prossimo: ultima linea, Corruzione. Davide vuole un tasso o un procione al posto del tarsio.

## 2026-12-02 — Linee evolutive: tasso degli occhi

- Scelte di Davide: per la Corruzione un tasso (al posto del tarsio), con gli occhi in più come cosa che cresce. Proposta in `docs/LINEE_EVOLUTIVE.md` (sezione 8): la striscia del muso è rosa acceso e su di essa si aprono occhi (uno chiuso sulla fronte; quello aperto più due sulla schiena; una fila dal naso alla coda); sempre basso, cresce in larghezza. Dal tasso vero: strisce del muso, tane abitate per generazioni. Somiglianze da controllare: Zigzagoon, Linoone e Obstagoon di Galar.
- Ora tutte le 8 linee hanno la loro idea; nel file non restano bozze. Domande aperte aggiornate.
- Poi, da Davide: niente occhi sulla schiena allo stadio 3, e più tasso. Stadio 3 ora un tasso vero (testa a cuneo, orecchie piccole, schiena brizzolata, zampe nere, artigli enormi) con tre occhi in più sulla faccia. Da decidere se togliere gli occhi sulla schiena anche allo stadio 2.
- Poi, da Davide: stadio 3 del tasso in piedi sulle zampe dietro, con una bocca mostruosa spalancata.

## 2026-12-02 — Tasso degli occhi: forme scelte, tutte le linee fatte

- Fatto: i 3 stadi del tasso generati e scelti da Davide, in `art/concept/tasso_occhi_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Allo stadio 2 gli occhi in più sono sulla faccia, non sulla schiena: la questione è chiusa così. Ritocchi annotati: strisce rosse e occhi arancio negli stadi 2 e 3 (colori del Fuoco invece del rosa della Corruzione); pelo quasi nero.
- Tutte e 8 le linee evolutive sono fatte: 24 concept e 24 sprite, più i 9 delle prime prove. `art/sprites/_linee.png` le mostra tutte alla loro grandezza. Verificato con Godot 4.7: import senza errori; scena di gioco, `test_sprites.tscn` e `test_squad_select.tscn` partono senza errori.
- Aperto: i ritocchi segnati linea per linea; le domande aperte in fondo a `docs/LINEE_EVOLUTIVE.md` (cosa usa l'orda, nuovo roster, nomi, link del riferimento di stile).

## 2026-12-02 — Fase 2, passo 13: preparazione del gate

- Il gate della fase 2 lo decide Davide giocando: vincere, cioè arrivare a 10:00, sia con una squadra monotipo sia con una mista, con classi diverse. Qui è stato preparato quello che serve per giudicarlo.
- Registro di playtest completato con tutto quello che il design chiede di registrare. Già c'erano: tempo in Focus e aperture al minuto, classe, carte scelte e scartate. Aggiunti: esito scritto come VITTORIA o SCONFITTA con il minuto; causa della sconfitta (quanti nemici vivi e durante quale ondata); squadra scelta con scritto se è monotipo (e di quale elemento) o mista; squadra finale (per ora sempre la stessa: il patto è della fase 3); quante volte l'All-Out si è caricato, oltre a quante è stato lanciato.
- Conto del gate: nel gioco vero, a fine run, l'ultima riga del riepilogo dice con quali classi si è già vinto con una squadra monotipo e con una mista, e se il gate è superato. Le vittorie si ricordano tra una run e l'altra in un file accanto al registro (`gate_fase_2.cfg`). Le scene di prova non contano. Una squadra è monotipo quando c'è un elemento che hanno tutti e tre i mostri.
- Verificato da riga di comando, con run accorciate a 6 secondi: vittoria monotipo di Fuoco con lo Specialista, "non ancora"; sconfitta mista, con causa e ondata; vittoria mista con la stessa classe, ancora "non ancora"; vittoria mista con lo Stratega, "SUPERATO". Nessun errore di script nelle trentuno scene.
- Run intere da 10 minuti fatte dal giocatore automatico, col tempo accelerato cinque volte. Il giocatore automatico gira in tondo o sta fermo, lancia ogni tecnica appena pronta verso il nemico più vicino, lancia l'All-Out appena carico, sceglie sempre la prima carta e non usa mai il Focus: sono indicazioni, non un giudizio.
  - Salamandra, Kitsune, Ondina (monotipo Fuoco), Specialista, in fuga: vittoria con 116 HP su 120, livello 15, 2210 nemici sconfitti, 21 All-Out.
  - Golem, Ondina, Kappa (mista), Stratega, in fuga: vittoria con 99 HP su 100, livello 15, 48 All-Out.
  - Golem, Ondina, Kappa, Stratega, fermo: vittoria con 131 HP su 140, 50 All-Out.
  - Golem, Salamandra, Kitsune (mista), Cacciatore, in fuga: KO a 8:37, 9 All-Out.
  - Salamandra, Kitsune, Ondina, Specialista, fermo e senza tecniche: KO a 2:16.
- Cosa dicono queste run, da segnalare a Davide (i numeri non sono stati toccati): si può vincere sia con una squadra monotipo sia con una mista, quindi il gate è alla portata; chi lancia tutto e ha l'Ondina che cura arriva in fondo quasi a HP pieni, anche stando fermo; lo Stratega carica l'All-Out molto più in fretta delle altre classi (uno ogni 12 secondi contro uno ogni 30-60); senza cure, col Cacciatore, la stessa condotta non basta; chi non fa niente dura poco più di due minuti. In nessuna run ci sono stati errori di script, e i level-up arrivano a 13-15 in 10 minuti.
- Aperto: le run vere di Davide; la fase 2 si chiude solo quando lo dice lui.

## 2026-12-02 — Versioni corrotte con uno shader

- Deciso da Davide: le versioni corrotte (orda ed élite) le fa uno shader sugli sprite dei mostri, non immagini generate a parte; cambia la decisione del 2026-12-01. Scritto in `docs/DESIGN.md` (orda e pipeline), `docs/AMBIENTAZIONE.md` ("Orda: horror") e `docs/LINEE_EVOLUTIVE.md` (regola 11; le idee per le corrotte di ogni linea diventano spunti per lo shader). Lo shader non esiste ancora: cosa fa oltre al viola è da progettare; gli sprite corrotti già fatti restano segnaposto.
- Prossimo: altri mostri.

## 2026-12-02 — Secondo giro: mostri a doppio elemento

- Decisioni di Davide: altri 8 mostri, ognuno con due elementi fin dall'inizio; per ogni linea 3 proposte di Claude e scelta di Davide. Primo: falena Corruzione / Fuoco ispirata alla leggenda del Mothman (eccezione voluta da Davide alla regola "niente folklore"), con evoluzione umanoide.
- Fatto: sezione 9 in `docs/LINEE_EVOLUTIVE.md` (nuovo capitolo "Secondo giro"): bruco con fiammella in testa e occhi rosa; crisalide mezza schiusa in piedi (niente bozzolo fermo, difficile da animare); umanoide alto con ali di fuoco e due enormi occhi rosa. Somiglianze da controllare: Volcarona, Larvesta, Frosmoth, Venomoth, Dustox.
- Aperto: come si scelgono le coppie di elementi delle altre 7.
- Poi, da Davide: lo stadio 2 della falena "viene male" come crisalide mezza schiusa; ora è un bozzolo chiuso con i due occhi rosa che guardano fuori da una crepa e fiammelle in cima.

## 2026-12-02 — Falena: forme scelte; si passa a Terra / Aria

- Fatto: i 3 stadi della falena (Corruzione / Fuoco) generati e scelti da Davide, in `art/concept/falena_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Ritocchi annotati: stadi 1 e 2 quasi neri; lilla negli occhi finti delle ali.
- Davide è passato alla coppia Terra / Aria: le coppie proposte da Claude si usano.

## 2026-12-02 — Secondo giro: ganga delle tempeste (Terra / Aria)

- Scelta di Davide tra tre proposte (termitaio che respira, gerboa-vela, ganga): la ganga. Sezione 12 di `docs/LINEE_EVOLUTIVE.md`: come la ganga vera porta l'acqua nelle piume del petto, la nostra porta sabbia; pulcino a terra, uccello che corre e plana col petto gonfio, uccello in volo che fa cadere una tempesta di sabbia. Becco e artigli di pietra. Somiglianze da controllare: Doduo, Swablu, Hippowdon, Sandaconda; diversa dal colibrì-vortice.
- Poi, da Davide: ganga scartata, al suo posto una sfinge (eccezione alla regola "niente folklore", come la falena). Sezione 12 riscritta: leone di arenaria vivo, consumato dal vento, con ali di vento e piume; accucciata, seduta nella posa della sfinge, in piedi con le ali aperte. Muso da leone e copricapo a strisce ocra (non oro e blu: il blu è dell'Acqua).
- Poi, da Davide: stadio 1 e 2 della sfinge uscivano identici. Stadio 1 ora un blocco di arenaria grezzo con solo la testa da cucciolo scolpita, senza ali né copricapo: la sfinge cresce come una statua (cominciata, finita, svegliata).

## 2026-12-02 — Sfinge: forme scelte

- Fatto: i 3 stadi della sfinge (Terra / Aria) generati e scelti da Davide, in `art/concept/sfinge_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Ritocchi annotati: blu sulle zampe dello stadio 1; copricapo arancio acceso; ali dello stadio 3 simili a nuvole.
- Prossimo: Acqua / Fulmine.

## 2026-12-02 — Secondo giro: barracuda-railgun (Acqua / Fulmine)

- Davide ha proposto un pesce unito a un'arma elettrica (anguilla con bobina di Tesla, fucile di Gauss, barracuda-railgun) al posto delle tre proposte di Claude. Sezione 11 di `docs/LINEE_EVOLUTIVE.md`: barracuda con anelli elettrici gialli come le bobine di un fucile di Gauss (due, poi una fila), e allo stadio 3 mascelle a rotaie come un railgun con una palla d'acqua e fulmine caricata in mezzo. Sempre in aria senza zampe. Somiglianze alte: Arrokuda e Barraskewda.

## 2026-12-02 — Barracuda-railgun: forme scelte

- Fatto: i 3 stadi del barracuda (Acqua / Fulmine) generati e scelti da Davide, in `art/concept/barracuda_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Annotati: stadi 2 e 3 lunghi e sottili, a schermo sembrano più piccoli (da compensare con `sprite_size` quando entreranno nel gioco); anelli color rame allo stadio 2.
- Prossimo: Fuoco / Metallo.

## 2026-12-02 — Secondo giro: scarabeo cacciaincendi (Fuoco / Metallo)

- Scelta di Davide tra tre proposte (lumaca vulcanica, scarabeo cacciaincendi, nibbio incendiario). Sezione 10 di `docs/LINEE_EVOLUTIVE.md`: dallo scarabeo dei fuochi vero (sente gli incendi a chilometri); guscio d'acciaio con due macchie-sensore, poi armatura dai bordi roventi, poi elitre aperte come porte di una fornace con ali di metallo arroventato. Niente corno, pinze, verde. Somiglianze da controllare: Heracross, Pinsir, Scizor, Volcarona, Durant.
- Poi, da Davide: allo stadio 3 dello scarabeo le ali si aprivano nel verso sbagliato (davanti, come ante: colpa del paragone "porte di una fornace" nel prompt) e la fiamma doveva avere una forma. Ora le elitre si alzano e si aprono di lato, e dalla schiena sboccia una fiamma a forma di giglio (il giglio di fuoco vero fiorisce solo dopo gli incendi).

## 2026-12-02 — Scarabeo cacciaincendi: forme scelte

- Fatto: i 3 stadi dello scarabeo (Fuoco / Metallo) generati e scelti da Davide, in `art/concept/scarabeo_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Annotati: più di sei zampe negli stadi 2 e 3; fiamma dello stadio 3 senza forma di giglio; molto scuro.
- Prossimo: Natura / Corruzione.

## 2026-12-02 — Secondo giro: coniglio dalla maschera (Natura / Corruzione)

- Idea di Davide: "qualcosa come il coniglio di Donnie Darko". Sezione 13 di `docs/LINEE_EVOLUTIVE.md`: si prende l'atmosfera, non il personaggio del film; maschera di corteccia (Natura) con occhi rosa (Corruzione) e un sorriso inciso; coniglietto seduto, coniglio allampanato in piedi con rametti dalle orecchie, umanoide alto con orecchie a rami fioriti rosa. Esclusi dai prompt argento, metallo, teschio, costume.
- Poi, da Davide: niente macchie rosa sul pelo del coniglio, ma artigli rosa (messi in tutti e tre gli stadi); allo stadio 3 una coda di scheletro allungata con un pungiglione da scorpione. Somiglianze in più: Gligar, Skorupi, Drapion, Cubone.

## 2026-12-02 — Coniglio dalla maschera: forme scelte

- Fatto: i 3 stadi del coniglio (Natura / Corruzione) generati e scelti da Davide, in `art/concept/coniglio_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Ritocco annotato: allo stadio 3 occhi, sorriso, artigli e pungiglione arancio-rosso invece che rosa.
- Prossimo: Aria / Natura.

## 2026-12-02 — Secondo giro: leone dente di leone (Aria / Natura)

- Idea di Davide: un leone d'aria come il dente di leone. Sezione 14 di `docs/LINEE_EVOLUTIVE.md`: la criniera segue la vita del fiore (bocciolo verde, soffione bianco, semi che volano via col vento), corpo di foglie a denti (dandelion viene da "dent de lion", per il bordo delle foglie). Saltato il fiore giallo (colore del Fulmine). Somiglianze da controllare: Litleo, Pyroar, Cottonee, Whimsicott, Jumpluff, Shaymin.

## 2026-12-02 — Leone dente di leone: forme scelte, stadio 3 da rifare

- Fatto: i 3 stadi del leone (Aria / Natura) in `art/concept/leone_1.png`, `_2`, `_3`, sprite in `art/sprites/` (importati con le mipmap). Problema: allo stadio 3 la criniera ha quasi lo stesso colore dello sfondo (238 contro 233) e il vento interrompe il contorno, così lo script la toglie con lo sfondo. Annotato in `docs/LINEE_EVOLUTIVE.md` il prompt per rigenerarlo con criniera azzurrina e contorno chiuso, e la regola: niente parti grandi bianche senza contorno. Ritocco: bordo rosso della criniera allo stadio 2.
- Prossimo: Fulmine / Terra.

## 2026-12-02 — Secondo giro: lombrico-folgorite (Fulmine / Terra)

- Scelta di Davide tra tre proposte (lombrico-folgorite, bombo-tempesta, ragno-aquilone). Sezione 15 di `docs/LINEE_EVOLUTIVE.md`: il lombrico (animale dato per scontato) i cui anelli diventano tubi di folgorite (la sabbia fusa dal fulmine) con le scariche dentro; arrotolato, disteso a S, ritto. Ocra e marrone, non rosa; vetro color sabbia con contorno scuro. Somiglianze da controllare: Onix, Steelix, Silicobra, Sandaconda.

## 2026-12-02 — Lombrico-folgorite: forme scelte

- Fatto: i 3 stadi del lombrico (Fulmine / Terra) generati e scelti da Davide, in `art/concept/lombrico_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Ritocchi annotati: pozza azzurra sotto lo stadio 2 (resta nello sprite); vetro arancio-rosso allo stadio 3.
- Prossimo: Metallo / Acqua.

## 2026-12-02 — Secondo giro: squalo martello-incudine (Metallo / Acqua)

- Scelta di Davide tra quattro proposte (squalo martello, granchio blindato, paguro del relitto, canocchia). Sezione 16 di `docs/LINEE_EVOLUTIVE.md`: la testa a T dello squalo martello (che il martello grande usa per schiacciare le razze sul fondo) diventa un martello d'acciaio e poi un'incudine; sempre in aria, occhi alle punte della testa. Grigio acciaio e blu, niente ruggine. Somiglianze da controllare: Garchomp, Gible, Sharpedo. Con questa le 8 linee del secondo giro hanno tutte la loro idea.
- Poi, da Davide: lo squalo è metallico e ha due turbo dietro gli occhi, come i martelli a reazione della fantascienza. Scelto da Claude: i turbo sparano getti d'acqua (la spinta è dell'Acqua, la macchina del Metallo) e crescono stadio dopo stadio (sfiati, turbine, reattori); il corpo diventa sempre più metallico.

## 2026-12-02 — Squalo martello-incudine: forme scelte; secondo giro finito

- Fatto: i 3 stadi dello squalo (Metallo / Acqua) generati e scelti da Davide, in `art/concept/squalo_1.png`, `_2`, `_3`, sprite da 256 px in `art/sprites/` (importati con le mipmap). Annotati: getti d'acqua chiari dello stadio 2 tolti dallo script (si faranno con gli effetti); piastre malva allo stadio 1; occhi rossi allo stadio 3.
- Secondo giro finito: falena, scarabeo, barracuda, sfinge, coniglio, leone, lombrico, squalo. In tutto 16 linee evolutive (48 stadi) più i 9 concept delle prime prove. Resta da rigenerare lo stadio 3 del leone; i ritocchi sono segnati linea per linea in `docs/LINEE_EVOLUTIVE.md`.

## 2026-12-02 — Nuovo roster, orda e shader: decisioni di Davide

- Le 16 linee evolutive sono il nuovo roster; l'orda usa tutti e tre gli stadi; lo shader della corruzione copre le fattezze (resta la sagoma); i nomi li decide Davide a parte. Scritto in `docs/DESIGN.md` (nota sul roster, orda, domande aperte), `docs/AMBIENTAZIONE.md` e `docs/LINEE_EVOLUTIVE.md`.
- Non toccato il codice: i 6 mostri segnaposto restano finché non si fanno kit, ruoli e zone delle nuove linee. Aperto: se resta il dettaglio del colore dell'elemento sui nemici coperti dallo shader; come funzionano le evoluzioni nel gioco.
- Poi, da Davide: con lo shader che copre le fattezze, il dettaglio del colore dell'elemento sui nemici resta. Scritto nei tre documenti.

## 2026-12-02 — Ritocchi di colore fatti dallo script

- Davide ha chiesto di fare i ritocchi senza ChatGPT. `tools/sprite_pipeline.py` ora legge `tools/sprite_retouch.json`: per ogni immagine cambia i colori scelti (tinta, saturazione, luminosità, eventualmente in un riquadro) o cancella una parte, prima di fare lo sprite; i concept restano intatti. Fatti 29 sprite (elenco in `LINEE_EVOLUTIVE.md`, "Ritocchi fatti dallo script"). Lo stadio 3 del leone ora ha la testa grazie a un ritaglio "a colore" e non va più rigenerato. Gli altri sprite sono identici a prima (controllato pixel per pixel); progetto ricaricato in Godot e tutte le scene avviate senza errori.
- Aperto: i ritocchi di forma (ciuffo di fuoco del furetto, faccia nera e scintille del lemure, sagoma della talpa-geode 2 e 3, più alcuni facoltativi) vanno rigenerati.

## 2026-12-02 — Che cos'è un mostro: bozza

- Deciso da Davide: le 8 linee evolutive sostituiscono i 6 mostri del folklore, evolvono durante la run, elementi da decidere mostro per mostro; ma prima si definisce che cos'è un mostro, poi una linea alla volta. Scartata la mia prima proposta di nomi e ruoli per tutte e 8 (troppo in fretta, dava per scontate le regole).
- Fatto: `docs/MOSTRI.md`, bozza con le decisioni prese una alla volta: niente HP ai mostri; 6 statistiche (Potenza, Velocità d'attacco, Ricarica, Area, Portata, Velocità di movimento); livello del mostro con esperienza sua e profilo di crescita, più le carte del giocatore (+1 livello, esperienza, statistica, tecnica); fino a 4 tecniche a mostro (2 all'inizio, una in più a ogni evoluzione), lanciate solo dal Focus con una ruota a due livelli (prima il mostro, poi la tecnica). `DESIGN.md` non toccato: le modifiche da fare sono elencate in fondo alla bozza.
- Passive: una sola attiva, scelta a inizio run fra quelle del mostro, all'evoluzione si sceglie di nuovo fra quelle del nuovo stadio, il mostro reclutato ne prende una a caso; niente passive dalle carte.
- Evoluzione: modo diverso per ogni mostro (livello, imprese in battaglia, scelta del giocatore, oggetto da raccogliere), tutti allo stadio 3 entro i 10 minuti, salto delle statistiche. Elementi: al massimo 2, il secondo può arrivare allo stadio 1, 2 o 3 a seconda del mostro; corretta di conseguenza la regola "l'elemento non cambia" in `LINEE_EVOLUTIVE.md`.
- Il secondo elemento va alla tecnica che arriva con lui; l'attacco base resta del primo. Aggiunta in testa alla bozza la scheda di cosa decidere per ogni linea.
- Con l'ok di Davide, riportato tutto in `DESIGN.md`: sezione nuova "I mostri", roster delle 8 linee (il vecchio resta come "roster di oggi nel codice"), ruota a due livelli e niente lancio diretto nel Focus, passiva a caso nel patto, carte e limiti del level-up, evoluzioni tolte da "fuori dal prototipo", domande aperte e decisioni. `MOSTRI.md` diventa il file delle schede, una linea alla volta. Aggiornate le domande aperte di `LINEE_EVOLUTIVE.md` e `AMBIENTAZIONE.md`.
- Aperto: quando entra nel gioco; gate della fase 3 con 8 mostri invece di 6; quote delle carte; secondo elemento negli sprite. Prossimo: la scheda del furetto.

## 2026-12-02 — Scheda del furetto: Scintillo, Mascardo, Fioretto

- Fatto, con Davide, la prima scheda in `docs/MOSTRI.md`: Campo, duellista incendiario; scatti verso il gruppo più fitto; stoccata in avanti che trapassa la fila; 4 tecniche (scatto fiammante, scatto in difesa del domatore, frustata di coda, balzo fiammante); bruciatura su tutto il suo fuoco; 6 passive (Duellista, Passo ardente, Impeto ardente, Fiamma purificatrice, Momento eroico, Punizione); solo Fuoco; stadio 2 al livello 5, stadio 3 col colpo finale a un élite o al livello 12, da solo; statistiche e profilo di crescita; nomi Scintillo, Mascardo, Fioretto.
- Regole nuove per tutte le linee, scritte anche in `DESIGN.md`: ogni tecnica nasce da quello che il mostro ha in quello stadio; 2 passive per stadio; un'impresa di evoluzione può avere un livello di riserva; statistiche nelle schede su una scala da 1 a 5; un nome per stadio.
- Nomi cercati sul web: nessun mostro con questi nomi trovato, ricerca non esaustiva.
- Aperto: la bruciatura e diverse tecniche e passive chiedono codice nuovo (scatto con scia, balzo, stato "in fiamme", raffica con posizione in coda); le altre 7 linee.

## 2026-12-02 — Sprite animati dal codice: mostri della squadra

- Chiesto da Davide: animare gli sprite. Deciso con lui: il disegno resta uno solo e lo muove il codice (niente fotogrammi disegnati per ora); vale per mostri e nemici; quattro movimenti (respiro da fermo, molleggio in cammino, scatto all'attacco, reazione al colpo). I mostri della squadra non vengono colpiti, quindi per loro la reazione al colpo non c'è.
- Fatto, per i mostri della squadra: da fermi respirano (si allungano e si stringono appena, con i piedi a terra), in cammino saltellano a ogni tratto di strada (più in fretta se vanno più veloci), all'attacco base e al lancio di una tecnica si gonfiano per un istante. Tutto in secondi di gioco: in Focus rallenta. I numeri sono in `data/config/sprite_anim.tres` (`SpriteAnimConfig`), segnaposto. I mostri senza sprite (sfera) restano fermi.
- Scena di prova: quella degli sprite che c'era già, `scenes/tests/test_sprites.tscn` (non ne ho fatta una nuova).
- Verificato da riga di comando con Godot 4.7: nessun errore di script in `main`, `test_sprites`, `test_squad`, `test_gate`. Con immagini vere di `test_sprites`: l'Ondina saltella mentre gira attorno al domatore e si gonfia nel frame in cui spara. Non ho rifatto le altre prove delle fasi 1 e 2.
- Riferimento indicato da Davide per i nemici: *Batomon Showdown* (berrymint). Dal trailer su Steam, guardato fotogramma per fotogramma: un solo disegno per mostro, fermo al suo posto; chi attacca fa partire una scia verso il bersaglio; chi è colpito diventa una sagoma bianca per un istante, con un cerchio d'impatto, scintille colorate e il numero del danno che salta fuori.
- Aperto: nemici dell'orda (respiro, molleggio, lampo bianco quando colpiti). Davide: "i nemici devono attaccare una volta arrivati, niente scatto, qualcosa come Batomon": da chiarire con lui se è solo un effetto visivo o se cambia la regola del danno, che oggi è continuo mentre toccano il domatore (`contact_damage_per_second`).
- Ambiente: creato l'ambiente cloud "MonsterSurvivors" (rete: Godot, Steam, itch.io). Godot va riscaricato a ogni sessione: non c'è ancora uno script di avvio.

## 2026-12-02 — Sprite animati dal codice: nemici dell'orda e colpi singoli

- Fatto, nemici con sprite: da fermi respirano (ognuno con un ritardo diverso), in cammino saltellano, colpiti si schiacciano per un istante. Lo fa lo shader dell'orda (`shaders/enemy_disc.gdshader`): nessun nodo in più, l'orda gli manda un solo numero per nemico. Il saltello segue la strada fatta verso il domatore, il respiro i secondi di gioco: in Focus rallentano.
- Fatto, tutti i nemici (anche i dischi senza sprite): lampo bianco quando prendono un colpo, che sfuma in 0,14 secondi di gioco.
- Deciso da Davide: i nemici arrivati al domatore danno colpi singoli veri, non più danno continuo. `EnemyData`: `attack_damage`, `attack_interval`, `attack_windup` al posto di `contact_damage_per_second`. Chi colpisce si gonfia per un istante (solo i nemici con sprite), il domatore lampeggia di rosso. Scritto in `DESIGN.md`, in fondo.
- Verificato da riga di comando: nessun errore di script in `main`, `test_sprites`, `test_gate`, `test_contact`, `test_knockdown`, `test_run`. In `test_contact` a 60 fps fissi il domatore perde 2 HP per colpo, e ogni nemico colpisce ogni 61 frame circa. Con immagini vere: lampo bianco sui nemici colpiti, lampo rosso sul domatore, saltello diverso da nemico a nemico (controllato colorando per prova i nemici in base al saltello).
- Non verificato: i 60 fps con 300 nemici. Qui Godot gira senza scheda video vera, quindi il numero non vuol dire niente: va guardato sul PC di Davide con `scenes/tests/test_gate.tscn`.
- Limiti: i dischi senza sprite non respirano, non saltellano e non si gonfiano; quando un nemico muore, un altro può fare un piccolo scatto nel respiro (prende il suo posto in memoria).
- Aperto: scintille colorate e numeri del danno.

## 2026-12-02 — Scintille e numeri del danno

- Fatto, scelto da Davide tra gli effetti visti in *Batomon Showdown*: sistema nuovo `HitEffects` (`scripts/systems/hit_effects.gd`, scena `scenes/hit_effects.tscn`). A ogni colpo su un nemico: scintille del colore dell'elemento del colpo (bianche se non ne ha) e il numero del danno, che salta fuori grande, sale e sfuma; sulla debolezza il numero è più grande. Lo stesso, in rosso, quando è il domatore a prendere il colpo. Solo disegno: non cambia il gioco.
- Come: l'orda ha un segnale nuovo, `enemies_hit`, che una volta per frame dice dove, quanto e di che colore sono stati i colpi (al massimo 40 per frame, `hit_reports_per_frame` in `data/config/horde.tres`). Le scintille sono un pool di 600 righe di dati disegnate da un solo MultiMesh; i numeri sono 40 etichette create all'avvio e riusate a giro, al massimo 8 nuove per frame. Numeri in `data/config/hit_effects.tres`, segnaposto.
- Collegato in `main.tscn`, `test_sprites.tscn` e `test_contact.tscn`. Nelle altre scene di prova non c'è.
- Verificato da riga di comando: nessun errore di script in `main`, `test_sprites`, `test_gate`, `test_contact`, `test_knockdown`, `test_run`, `test_reactions`. Con tre colpi finti e immagini vere: 12 scintille attive che spariscono entro 0,4 secondi; numeri 4, 13 e 30 nei tre colori, il terzo (debolezza) più grande.
- Non verificato: fps sul PC di Davide con tanti colpi insieme. Il danno nel tempo (bruciatura) non fa né numeri né lampo.
- Aperto: da guardare con Davide grandezza e durata di tutto; i numeri coprono le scintille; un cerchio d'impatto non è stato chiesto.

## 2026-12-02 — Colori annullati; lo script toglie solo lo sfondo

- Deciso da Davide: annullati i ritocchi di colore fatti dallo script (si valutano più avanti); lo script deve solo togliere ogni traccia dello sfondo. Tolti i cambi di colore da `tools/sprite_retouch.json`: gli sprite hanno di nuovo i colori originali (controllato pixel per pixel).
- Fatto in `tools/sprite_pipeline.py`: per tutti gli sprite si tolgono i buchi chiusi del colore dello sfondo anche piccoli, con la loro sfumatura (tasso 2, leone 1, coniglio 3, lumaca-felce 3, sfinge 3, barracuda 3, talpa evoluta e corrotta); per lemure 2 (cresta) e squalo 2 (getti) lo script riprende le parti chiare senza contorno tolte come sfondo. Restano il ritaglio "a colore" del leone 3 e la pozza tolta del lombrico 2. Progetto ricaricato in Godot, scene principali senza errori.
- Aperto: buchi di sfondo sotto i 50 pixel (qualche fessura nelle ali della sfinge 3); pezzi staccati piccoli che spariscono; la differenza sul roster (8 o 16 linee).

## 2026-12-02 — Bordi degli sprite rifiniti sull'immagine grande

- Davide: in alcuni sprite dettagli cancellati o sfumati male, e "non sembrano scontornate bene". Fatto: il bordo si rifinisce sull'immagine originale (non più a scalini da 512 px), con pixel a metà trasparenza ripuliti dal colore dello sfondo (niente alone chiaro); le tasche di sfondo chiuse dal contorno scuro diventano trasparenti, le parti chiare del corpo restano. Rifatti tutti i 57 sprite; Godot ricaricato, scene principali senza errori.
- Aperto: Davide deve indicare quali dettagli erano cancellati e dove (forse i pezzi staccati piccoli che lo script toglie: sassolini, gocce, semi, scintille).
- Poi, da Davide (immagini segnate): spazi bianchi rimasti in scarabeo 3, coniglio 3, sfinge 2 e 3; sbuffi di sabbia scomparsi nella sfinge 3. Sistemati con eccezioni per immagine in `tools/sprite_retouch.json` ("clear" per le zone chiare da togliere; ripresa del corpo senza ombra a terra per la sfinge 3). Una regola per tutti avrebbe tolto anche il bianco degli occhi del furetto e pezzi di criniera del leone, provato su tutti gli sprite.
- Poi, da Davide: gli sbuffi di sabbia della sfinge 3 vanno morbidi come nell'originale. Fatto con l'eccezione "soft" in `tools/sprite_retouch.json`: fuori dal corpo ogni pixel diventa trasparente quanto somiglia allo sfondo (sabbia semitrasparente), solo vicino al corpo. Ora ci sono tutti e quattro gli sbuffi.
- Poi, da Davide: tolto lo spazio bianco-lilla fra due piume dell'ala della sfinge 3 (era sfondo), più due puntini di sfondo vicini; resta la macchia chiara dell'ala, che è un riflesso.

## 2026-12-02 — Scheda della medusa: Gocciolo, Efirella, Ciclomeda

- Fatto, con Davide, la seconda scheda in `docs/MOSTRI.md`: Attorno, guardiana che paralizza; da polipo saltella accanto al domatore, dallo stadio 2 fa la guardia; Pulsazione che rallenta (la paralisi solo dalle tecniche); 4 tecniche (Sguardo paralizzante, Bolla sul domatore, Gorgo, Diluvio che segna d'Acqua e cura il domatore se è dentro); 6 passive (Veleno urticante, Occhio vigile, Fare materno, Gemmazione, Acqua viva, Padrona dell'acqua); solo Acqua; stadio 2 al livello 5, stadio 3 con N nemici risucchiati dal Gorgo o al livello 10, da sola; statistiche e profilo di crescita; nomi Gocciolo, Efirella, Ciclomeda.
- Regola nuova per tutte le linee, scritta anche in `DESIGN.md`: lo schema di movimento può cambiare con l'evoluzione, la zona no.
- Unita in `main` la pull request #42 (design dei mostri e scheda del furetto), su richiesta di Davide.
- Aperto: codice nuovo per Gemmazione (sfere a terra) e per Fare materno (scatto verso chi colpisce il domatore); le altre 6 linee.

## 2026-12-02 — Scheda della talpa: Ciottolo, Scavino, Drusore

- Fatto, con Davide, la terza scheda in `docs/MOSTRI.md`: Perimetro, imboscata dal sottosuolo; da cucciolo cammina lungo il bordo, dallo stadio 2 ci scava sotto (striscia di terra smossa); Spuntone sotto il nemico più vicino; 4 tecniche (Colpo d'artigli in linea, Sasso lanciato, Trivella, Pioggia di cristalli); 6 passive (Spuntoni a grappolo, Terreno franoso, Riemersione, Scavo rapido, Occhi aperti, Schegge); solo Terra; stadio 2 al livello 5, stadio 3 con N frammenti di cristallo raccolti o al livello 12, da sola; nomi Ciottolo, Scavino, Drusore.
- Regola nuova, scritta anche in `DESIGN.md`: le 8 linee hanno un elemento solo; il secondo elemento è per gli altri 8 mostri che verranno aggiunti più avanti.
- Statistiche e profilo di crescita confermati da Davide.
- Aperto: codice nuovo per oggetti da raccogliere (frammenti), movimento sottoterra, mine e schegge; le altre 5 linee.

## 2026-12-02 — Scheda della lumaca: Germolo, Uncinella, Selvalla

- Fatto, con Davide, la quarta scheda in `docs/MOSTRI.md`: Campo, seminatrice; gira a spirale attorno al domatore e lascia sempre una scia di rovi, che è il suo attacco base; 4 tecniche (Slancio, Srotolata, Campo di rovi, Ventaglio di foglie); 6 passive (Spine velenose, Scia lunga, Radici profonde, Corsa verde, Linfa vitale, Semi); solo Natura; stadio 2 al livello 5, stadio 3 al livello 12; nomi Germolo, Uncinella, Selvalla.
- Statistiche ed evoluzione automatica confermate da Davide.
- Aperto: codice nuovo per la spirale, la scia lasciata dal movimento, le foglie che trapassano con danno che cala; le altre 4 linee.

## 2026-12-02 — Scheda del colibrì: Piumetea, Spillino, Tifoclo

- Fatto, con Davide, la quinta scheda in `docs/MOSTRI.md`: Perimetro, cecchino; sta fermo in volo e scatta da un punto all'altro del bordo; Raffica di tre aghi; 4 tecniche (Piuma tagliente, Frenesia d'ali, Colpo al cuore, Tempesta di aghi); 6 passive (Mira lontana, Preda, Vento in poppa, In formazione, Occhio del ciclone, Vento che resta); solo Aria; stadio 2 al livello 5, stadio 3 con N nemici uccisi col Colpo al cuore o al livello 13; nomi Piumetea, Spillino, Tifoclo.
- Statistiche ed evoluzione automatica confermate; il nome Piumetea è scritto così apposta.
- Aperto: codice nuovo per la raffica, il movimento fermo-e-scatto, In formazione (reazione agli scatti degli alleati); le altre 3 linee.

## 2026-12-02 — Scheda del lemure: Voltino, Ampero, Lampuro

- Fatto, con Davide, la sesta scheda in `docs/MOSTRI.md`: Attorno, batteria della squadra, danno e potenziamenti; gira attorno al domatore, allo stadio 3 gli si siede accanto; scintilla a catena che carica la batteria, che piena riempie un po' il Focus; 4 tecniche (Fulmine mirato, Lampo a catena, Scintilla a tutti, Temporale); 6 passive (Salto in più, Voltaggio elevato, Carica condivisa, Pelo statico, Scarico continuo, Occhio della tempesta); solo Fulmine; stadio 2 dopo N batterie piene, stadio 3 al primo All-Out dopo il livello 10; nomi Voltino, Ampero, Lampuro.
- Statistiche confermate; riserva dello stadio 2 al livello 6.
- Aperto: la tecnica Temporale ha lo stesso nome della reazione Fulmine + Aria; codice nuovo per la batteria, il lemure seduto che segue a balzi, lo scarico continuo; le altre 2 linee.

## 2026-12-02 — Scheda della tartaruga: Ferruga, Elmuga, Fortezzuga

- Fatto, con Davide, la settima scheda in `docs/MOSTRI.md`: Campo, esca e morso; cammina lenta verso l'orda, allo stadio 3 la Luce esca la ferma e attira i nemici; morso ad arco (cono ampio e corto); 4 tecniche (Tagliola, fino a 3 a terra; Azzannata; Carica d'acciaio; Dominio minerale, con sanguinamento e terrore); 6 passive (Più tagliole, Guscio a punte, Carica e tagliola, Tagliola ampia, Panico, Pestone finale); solo Metallo; stadio 2 al livello 5, stadio 3 al livello 12, da sola; nomi Ferruga, Elmuga, Fortezzuga.
- Aperto: codice nuovo per trappole a terra, sanguinamento (stesso meccanismo della bruciatura), stato "terrorizzato", esca che attira; l'ultima linea, il tasso.

## 2026-12-03 — Scheda del tasso: Demonasso, Tessonasso, Rampasso; tutte le schede fatte

- Deciso da Davide e scritto in `DESIGN.md`: la particolarità della Corruzione. Un nemico col segno di Corruzione prende più danno da tutta la squadra ma fa anche più danno al domatore; la Corruzione non fa knockdown (nessun elemento le è debole) e compensa col danno; per ora niente reazioni.
- Fatto, con Davide, l'ottava scheda in `docs/MOSTRI.md`: Campo, la bestia che sbrana; zig-zag; graffi rapidi che corrompono; 4 tecniche (L'occhio si apre, che terrorizza; Morso sul corrotto; Artigliata; Raggio dal sottosuolo, che propaga la corruzione); 6 passive (Fame, Brivido, Divorare, Sangue cattivo, Morso mostruoso, Ruggito); stadio 2 terrorizzando N nemici, stadio 3 uccidendo N nemici corrotti o al livello 12, da solo; nomi Demonasso, Tessonasso, Rampasso.
- Tutte e 8 le schede sono fatte. In `MOSTRI.md` c'è la tabella riassuntiva e l'elenco di quello che resta aperto e del codice nuovo che serve.
- Aperto: quando i mostri nuovi entrano nel gioco (prima o dopo il gate della fase 2) e il piano a passi per farlo; nomi provvisori delle tecniche; reazioni della Corruzione.

## 2026-12-03 — Roster: per ora le 8 linee a un elemento

- Unito `main` nel ramo delle schede: c'erano il secondo giro di 8 linee a due elementi e la scritta "il roster sono le 16 linee", con la nota "da chiarire con Davide". Conflitto solo nelle domande aperte di `LINEE_EVOLUTIVE.md`, tenute tutte e due le versioni.
- Deciso da Davide: **per ora il roster sono le 8 linee a un elemento**; le 8 a due elementi arriveranno più avanti. Sistemati `DESIGN.md` (roster, domande aperte), `LINEE_EVOLUTIVE.md` e `AMBIENTAZIONE.md`, comprese le righe che dicevano le evoluzioni "fuori dal prototipo" (sono nel design dal 2026-12-02).
- Deciso da Davide: i mostri nuovi entrano nel gioco **dopo il gate della fase 2**, che si gioca con i 6 mostri di oggi. Unita in `main` la pull request delle schede, su sua richiesta.

## 2026-12-03 — Piano: le 8 linee nel gioco (approvato da Davide)

Seguito della fase 2. Deciso da Davide: prima si mettono nel gioco le 8 linee, poi si gioca il gate con loro (i 6 mostri del folklore non esistono più nel design; nel codice restano finché il passo 20 non li sostituisce). Principio: prima gli 8 mostri giocabili allo stadio 1, poi crescita, passive ed evoluzione. Ogni passo con la sua scena di prova.

Parte A, gli 8 mostri allo stadio 1:

14. Dati nuovi del mostro: 6 statistiche, profilo di crescita, 3 stadi (nome, sprite, grandezza, movimento, tecniche, passive). Nel gioco non cambia niente.
15. Le statistiche in azione sull'attacco base e sulle tecniche.
16. Movimenti nuovi dello stadio 1: spirale (lumaca), cammino verso l'orda (tartaruga), saltelli accanto al domatore (medusa).
17. Attacchi base nuovi: raffica (colibrì), graffi rapidi (tasso), scia di rovi (lumaca), batteria che riempie il Focus (lemure), Pulsazione che rallenta (medusa).
18. Stati dei nemici: bruciatura e sanguinamento (danno nel tempo, c'è già), terrorizzato (nuovo), Corruzione (prende più danno, c'è già; ne fa di più al domatore, nuovo).
19. Tecniche nuove dello stadio 1: scatto con scia di fuoco e scatto verso il domatore (furetto), Slancio (lumaca), Frenesia d'ali (colibrì), Lampo a catena (lemure), Tagliola (tartaruga), l'occhio che terrorizza e il morso sul corrotto (tasso).
20. Cambio di roster: gli 8 nuovi al posto dei 6 vecchi, scelta della squadra, scene di prova, carte di level-up rifatte. Da qui gli 8 sono giocabili.

Parte B, la crescita:

21. Livello ed esperienza per mostro (l'orda segnala chi dà il colpo finale), crescita secondo il profilo, livello nell'interfaccia.
22. Carte nuove: +1 livello, esperienza, statistica, tecnica.
23. Passive: scelta a inizio run insieme alla squadra; le 16 passive dello stadio 1.

Parte C, l'evoluzione:

24. Ruota del Focus a due livelli (prima il mostro, poi la tecnica; tasti 1-3 e A/D), fino a 4 tecniche; via il lancio diretto coi tasti 1-6.
25. Evoluzione: condizioni (livello, imprese, livello di riserva, primo All-Out per il lemure), pausa con la scelta della passiva, sprite e grandezza, salto delle statistiche, tecnica e movimento nuovi.
26. Stadi 2 e 3, una linea alla volta (8 passi piccoli): tecniche, passive e i loro pezzi nuovi (oggetti da raccogliere, sfere, sottoterra, lemure seduto e altro).

Parte D:

27. Il gate, giocato con le 8 linee.

Decisioni di Davide sul piano:

- Gate riscritto: vincere con due squadre diverse e con classi diverse (la squadra "monotipo" con mostri di un elemento solo non esiste più).
- La classe Specialista si ripensa dopo.
- È il seguito della fase 2: `CLAUDE.md` aggiornato.
- Regola 6: l'orda dirà chi ha dato il colpo finale con un segnale; se servirà una funzione di domanda nuova, si chiede passo per passo.

Nota: in questa sessione Godot non è installato e l'esecuzione del programma scaricato non è stata permessa; finché non si risolve, le verifiche da riga di comando non si possono fare.

## 2026-12-03 — Passo 14: i dati nuovi del mostro

- Fatto: `MonsterData` ha le 6 statistiche (scala da 1 a 5), il profilo di crescita (due statistiche) e i 3 stadi; i movimenti nuovi sono nell'elenco (spirale, cammino verso l'orda, saltelli accanto al domatore, sottoterra, seduto), ma non ancora programmati. Risorse nuove: `StageData` (nome, sprite, grandezza, movimento, tecniche, passive, condizione di evoluzione con impresa, oggetti e livello di riserva), `PassiveData` (per ora nome e descrizione), `MonsterStatsConfig` con i numeri in `data/config/monster_stats.tres` (moltiplicatori della scala, crescita per livello, salto all'evoluzione: segnaposto).
- Fatto: gli 8 file in `data/monsters/` (furetto mascherato, medusa-ciclope, talpa-geode, lumaca-felce, colibrì-vortice, lemure, tartaruga cyborg, tasso degli occhi), presi dalle schede di `docs/MOSTRI.md`. Tecniche e attacchi base arrivano nei passi 15-19. Nel gioco non cambia niente: il roster è ancora quello dei 6 vecchi.
- Scena di prova: `scenes/tests/test_monster_data.tscn` mostra le 8 linee coi 3 stadi, e all'avvio controlla che ogni linea sia completa.
- Verificato con Godot 4.7 da riga di comando: "Dati dei mostri: tutto a posto (8 linee)"; la scena, disegnata su uno schermo virtuale, si legge; la scena di gioco e le 31 scene di prova partono senza errori di script.
- Aperto: da che parte guardano gli sprite delle linee (`sprite_faces_right`) va controllato quando si muoveranno nel gioco; la medusa evolve "risucchiando nemici col Gorgo", che verrà collegato alla sua tecnica.


## 2026-12-03 — Passo 15: le statistiche in azione

- Fatto: la Squadra applica le 6 statistiche di ogni mostro. Potenza: danno dell'attacco base e delle tecniche (anche il danno nel tempo). Velocità d'attacco: l'intervallo dell'attacco base si divide. Ricarica: la ricarica delle tecniche si divide (più alta = tornano prima). Area: raggio, larghezza e apertura dei coni, delle tecniche e degli attacchi base ad area (il raggio del colpo a terra del Golem è un'area). Portata: gittata delle tecniche e distanza a cui l'attacco base cerca e raggiunge il nemico (anche il colpo che vola e i rimbalzi). Velocità di movimento: il movimento nella zona e la velocità degli scatti. Il contrattacco del Golem segue Potenza e Area.
- Come: c'è un posto solo dove una statistica diventa un numero (in `squad.gd`, "moltiplicatore della statistica X del mostro i"); oggi usa solo la scala da 1 a 5 di `data/config/monster_stats.tres`, e c'è scritto dove andranno la crescita per livello (passo 21) e il salto all'evoluzione (passo 25). Ogni tecnica ha due copie per la run: la base, su cui lavorano le carte di level-up, e quella "in campo", ricalcolata dalla base con le statistiche: così una carta e una statistica non si applicano mai due volte. Mira, ruota, HUD e combattimento ricevono quella in campo: quello che si vede in Focus è quello che succede.
- All-Out: il suo danno (somma degli attacchi base) ora vede la Potenza; la Squadra lo manda con un segnale nuovo (`base_damages_changed`), collegato in tutte le scene che hanno l'All-Out.
- I 6 mostri vecchi hanno tutto a 3 (moltiplicatore 1): i loro numeri restano identici.
- Scena di prova: `scenes/tests/test_stats.tscn`. In squadra una Salamandra e una Kitsune di prova (`data/monsters/test/`, statistiche opposte tra 1 e 5) e il Golem vero (tutto a 3). Un pannello a destra misura danno, intervallo, portata e area degli attacchi base, la velocità di movimento e i numeri delle tecniche, e li confronta con quelli attesi; dopo 2 secondi applica 5 carte (due volte la stessa sull'Eruzione).
- Verificato con Godot 4.7 da riga di comando: "Statistiche: tutto come previsto", 0 valori diversi; la stessa prova coi 6 mostri vecchi (tutto a 3) dà i numeri dei loro file; la scena di gioco e le 32 scene di prova partono senza errori.
- Aperto: niente livelli né evoluzione (passi 21 e 25). La gittata dei colpi che volano parte da quella del proiettile (`projectile.tres`) per tutti i mostri, moltiplicata per la Portata.

## 2026-12-03 — Passo 16: i movimenti dello stadio 1

- Fatto: la Squadra tiene lo stadio in cui è ogni mostro (oggi sempre lo stadio 1). Per i mostri con gli stadi, movimento, sprite, grandezza e verso dello sprite vengono dallo stadio; i 6 vecchi usano i campi di sempre e si muovono come prima. C'è la funzione per cambiare stadio a run in corso (`set_stage`: cambia sprite, grandezza e movimento, e il movimento nuovo parte da dove il mostro è): la userà l'evoluzione (passo 25), oggi la chiama solo la scena di prova.
- Movimenti nuovi: spirale (lumaca: gira attorno al domatore allargandosi fino al bordo del Campo e stringendosi fino al bordo dell'Attorno; il Campo è un rettangolo, quindi la spirale ne segue la forma), cammino verso l'orda (tartaruga: come gli scatti del Kappa, ma cammina senza pause e si ferma a un passo dal gruppo più fitto, sempre nel Campo), saltelli accanto al domatore (medusa: sta ferma nel mondo e, quando il domatore la lascia indietro, lo raggiunge a balzi brevi con pause).
- Numeri nei file dei mostri (gruppo "Comportamento"): velocità di base simili ai mostri vecchi (la statistica Movimento le moltiplica già) e i parametri del movimento. Campi nuovi: `spiral_turns`, `walk_stop_distance`, `hop_seconds`, `hop_pause`, `hop_slack`; la medusa usa `guard_distance` come distanza dal domatore (la stessa della guardia degli stadi 2 e 3). Il colibrì ha una velocità alta perché nel suo movimento la velocità conta solo nello scatto da un punto all'altro.
- Verso degli sprite: guardati i 24 disegni; guardano tutti a sinistra tranne la medusa allo stadio 1 (l'occhio è girato a destra): solo lì `sprite_faces_right = true`. Lo stadio 2 della medusa e lo stadio 3 del lemure sono di fronte: lasciati com'erano.
- Le 8 linee hanno un elemento solo: senza secondo tipo l'anello colorato non si disegna (prima la Squadra si sarebbe fermata con un errore).
- Scena di prova: `scenes/tests/test_movements.tscn`. Squadra lumaca, tartaruga, medusa; Tab passa a furetto, colibrì, lemure e poi a talpa, tasso, medusa. Il domatore cammina da solo (P la spegne), arrivano nemici ogni 5 secondi, le zone sono disegnate (F3), in basso a sinistra c'è il movimento di ogni mostro. E porta tutti allo stadio successivo. Ogni secondo scrive nel pannello Output la distanza di ogni mostro dal domatore; dopo 40 secondi controlla spirale, cammino e balzi.
- Verificato con Godot 4.7 da riga di comando: "Movimenti: tutto come previsto" (la spirale va dal bordo dell'Attorno al bordo del Campo e torna; la tartaruga passa da 12-17 a in media 4-5 unità dal gruppo più fitto; la medusa fa più di 80 balzi in 40 secondi, non esce dall'Attorno ed è ferma circa metà del tempo mentre il domatore cammina). Guardati i frame disegnati su schermo virtuale per le tre squadre e per il cambio di stadio. "Statistiche: tutto come previsto" e "Dati dei mostri: tutto a posto" come prima; la scena di gioco e le 33 scene di prova partono senza errori.
- Aperto: i movimenti degli stadi 2 e 3 (sottoterra della talpa, lemure seduto) arrivano col passo 26: finché non ci sono, a quegli stadi il mostro resta fermo. La scia di rovi della lumaca arriva con gli attacchi base (passo 17). Con gli sprite piccoli dello stadio 1 l'alone bianco a terra sembra grande: da guardare quando gli 8 saranno nel gioco.

## 2026-12-03 — Passo 17: gli attacchi base delle 8 linee

- Fatto: gli 8 mostri hanno il loro attacco base nei file di dati (tipo, danno, intervallo, portata, larghezze, rallentamento: segnaposto). Coi tipi che c'erano: furetto, stoccata = getto corto che trapassa la fila; talpa, Spuntone = la radice della Driade senza rallentamento; tartaruga, morso ad arco = cono ampio (150 gradi) e corto; medusa, Pulsazione = colpo a terra attorno a sé che ferisce poco e rallenta (40% per 2 secondi); lemure = il colpo che rimbalza dell'Ondina (2 salti).
- Tipi nuovi (in fondo all'elenco, i numeri dei vecchi non cambiano): **raffica** (colibrì: 3 aghi dritti verso il nemico più vicino, uno ogni 0,12 secondi di gioco), **graffi rapidi** (tasso: 4 graffi ravvicinati sul nemico più vicino, ognuno un piccolo cerchio che lascia il segno della Corruzione), **scia** (lumaca: niente colpi; ogni 0,8 unità di strada posa un pezzo di scia di rovi che resta 3 secondi e punge chi ci passa sopra ogni 0,5 secondi). La scia passa dalla Squadra al Combattimento con un segnale nuovo (`trail_dropped`) e usa le stesse aree a terra della Colata, che ora hanno ognuna il suo intervallo fra un colpo e l'altro.
- Batteria del lemure: nei suoi dati (`battery_sparks` = 10 scintille, `battery_focus` = +10 Focus). Ogni scintilla lanciata la carica; piena, regala il Focus (col segnale `focus_granted` che già usa l'Ondina) e si svuota. La Squadra manda `battery_changed` (carica e massimo) e `battery_filled`: serviranno alla passiva, all'evoluzione e all'interfaccia. La batteria è un pezzo a parte dei dati: funziona con qualunque attacco base.
- Statistiche anche sui tipi nuovi: Potenza = danno di ogni ago, graffio o puntura; Velocità d'attacco = intervallo fra un attacco e l'altro e fra un colpo e l'altro della stessa raffica (per la lumaca: quanto spesso pungono i rovi); Area = raggio del graffio e larghezza della scia; Portata = gittata degli aghi e distanza a cui il tasso cerca il nemico. Per l'All-Out conta il danno di un colpo (per la lumaca, di una puntura).
- Scena di prova: `scenes/tests/test_base_attacks_lines.tscn`. Tre squadre (Tab passa alla successiva): lumaca, medusa, lemure; furetto, colibrì, tasso; talpa, tartaruga, lemure. Nemici di prova da 30 HP arrivano a ondate, il domatore non muore, il Focus parte da 0 e non si ricarica da solo (così si vede quello della batteria). In basso a sinistra, per ogni mostro, colpi a segno e danno, e la batteria a tacche. Ogni secondo scrive i conti nel pannello Output; dopo 25 secondi controlla tutto.
- Verificato con Godot 4.7 da riga di comando, le tre squadre: "Attacchi base delle linee: tutto come previsto" (raffiche da 3 aghi a 0,1 s, graffi da 4, scia larga e veloce come dicono le statistiche e che punge, batteria piena 2 volte su 29 scintille con +20 Focus, Pulsazione che porta il rallentamento, misure di getto, cono e spuntone giuste). Guardati i frame disegnati su schermo virtuale: si vedono la scia verde, i nemici rallentati attorno alla medusa, aghi, graffi rosa, getto, cono e spuntoni. "Statistiche: tutto come previsto" e "Movimenti: tutto come previsto" come prima; la scena di gioco e le 34 scene di prova partono senza errori.
- Aperto: un nemico fermo dove due pezzi di scia si toccano (o dove la spirale ripassa) prende le punture di tutti e due; per ora va bene così. Il colibrì spara con la velocità e la grandezza del proiettile di tutti (l'Area non cambia gli aghi). La batteria si vede solo nella scena di prova: nell'interfaccia del gioco arriva col cambio di roster (passo 20).

## 2026-12-03 — Passo 18: gli stati dei nemici

- Fatto: l'orda tiene per ogni nemico, sempre come array di dati, la **bruciatura** e il **sanguinamento** (danno al secondo e durata: il nemico continua a perdere vita ovunque vada, anche fuori dall'area che lo ha colpito) e il **terrore** (per X secondi scappa dal domatore e non lo colpisce; finito il terrore torna). Tutto scorre col tempo di gioco: in Focus rallenta anche il danno nel tempo. La bruciatura e il danno nel tempo della reazione Arroventato ora sono la stessa cosa (una bruciatura).
- Un colpo porta gli stati con campi nuovi di `AttackInfo` (danno al secondo e secondi di bruciatura e sanguinamento, secondi di terrore). Arrivano dai dati: campi nuovi in `TechniqueData` (gruppo "Stati sul nemico") e in `MonsterData` (attacco base, `base_burn_...`, `base_bleed_...`, `base_terror_seconds`); il danno al secondo segue la Potenza come il resto. Nei file delle 8 linee sono ancora a 0: li collega il passo 19.
- Durata "per sempre": una durata infinita (`INF`) non scade mai; servirà alla Fiamma purificatrice. Segnale nuovo dell'orda `burns_ended` (posizione, vita massima, e se il nemico è morto mentre bruciava o la bruciatura è scaduta): servirà alla Punizione del furetto (passo 23); oggi lo ascolta solo la scena di prova.
- **Corruzione**: un nemico col segno della Corruzione prende +25% di danno da tutto (colpi, reazioni, All-Out, danno nel tempo) e fa +25% di danno al domatore. Numeri in `data/config/enemy_states.tres` (nuovo, con l'elemento Corruzione e la velocità di fuga dei terrorizzati, 1,2 volte la loro). Controllato sulla tabella: nessun elemento è debole alla Corruzione, quindi i suoi colpi non mandano mai a terra.
- Punto da cui fuggire: l'orda ha `on_flee_point_changed` (come l'illusione e il gorgo): i terrorizzati scappano dal domatore e da quel punto. Servirà all'esca-luce della tartaruga; oggi lo usa solo la scena di prova. Il gorgo trascina anche i terrorizzati; chi è a terra, stordito o respinto non scappa finché non si rialza.
- Come si vedono (shader dell'orda): bruciatura arancio-rossa che tremola, sanguinamento rosso scuro con gocce che scendono sullo sprite (fatte dallo shader, non disegnate), terrorizzato pallido con un punto esclamativo bianco sopra, corrotto con una velatura rosa che pulsa (sui dischi il bordo rosa) oltre al rombo rosa del segno.
- Scena di prova: `scenes/tests/test_enemy_states.tscn`. Fa da sola 9 prove, ognuna con un gruppo di nemici nuovo (metà dischi, metà sprite): bruciatura che uccide, bruciatura che finisce e poi per sempre, sanguinamento col tempo a metà, terrore, terrore con un punto da cui fuggire, Corruzione che prende più danno, Corruzione che fa più danno al domatore, tutti gli stati insieme, 300 nemici con tutti gli stati. Poi si gioca coi tasti, attorno al cursore: 1 bruciatura, 2 sanguinamento, 3 terrore, 4 Corruzione, 5 altri nemici, F tempo rallentato. Da riga di comando si parte da una prova: `-- --phase=8`.
- Verificato con Godot 4.7 da riga di comando: "Stati dei nemici: tutto come previsto" (morti dopo 3,0 s di bruciatura e di sanguinamento a 10 al secondo su 30 di vita, il sanguinamento in 3 s di gioco e 6 s veri col tempo a metà; segnale di fine bruciatura 10 su 10, con la morte o scaduta; bruciatura per sempre mai scaduta; terrorizzati a più di 16 unità e 0 danno al domatore, che poi tornano a colpire; colpo da 10 che col segno fa 12,5; colpo al domatore da 4 che col segno fa 5; 300 nemici con tutti gli stati: circa 1,4 ms a frame senza disegno). Guardati i frame disegnati su schermo virtuale: i quattro stati si distinguono. Le altre prove passano come prima (attacchi base delle linee, statistiche, movimenti, dati dei mostri); la scena di gioco e le 35 scene di prova partono senza errori.
- Aperto: il terrore vale per tutti i nemici; quando ci saranno gli élite (fase 3) va deciso se vale anche per loro. I colpi che volano (aghi, colpo dritto, che insegue, che rimbalza) passano dalla funzione di domanda `hit_first_enemy`, che riceve solo danno ed elemento: per ora non portano stati (per farlo andrebbe cambiata quella funzione). Il danno nel tempo non dice all'orda chi lo ha fatto: servirà per il colpo finale (passo 21).

## 2026-12-03 — Passo 19: le 16 tecniche dello stadio 1

- Fatto: le 16 tecniche dello stadio 1 delle 8 linee, una per file in `data/techniques/` (numeri segnaposto, simili a quelli delle tecniche vecchie), messe nello stadio 1 di ogni mostro. La Squadra ora prende le tecniche dagli stadi raggiunti (oggi solo lo stadio 1; i 6 vecchi da `techniques` come prima): la stessa regola vale per la scelta della squadra e per le carte. Le tecniche vecchie e i loro file non sono cambiati.
- Con gli effetti che c'erano: Sguardo paralizzante (cono che stordisce), Bolla sul domatore (scudo), Colpo d'artigli e Piuma tagliente (linee: la piuma è lunghissima e stretta), Sasso lanciato e Fulmine mirato (cerchi), Srotolata (la spinta della Marea, ma senza mira e a cerchio attorno alla lumaca), Azzannata (cono corto, danno doppio a chi è a terra).
- Effetti nuovi: **scatto con scia di fuoco** (Scatto fiammante: lo scatto di Scatto di volpe più il terreno ardente di Colata), **scatto verso il domatore** (atterra a 1,8 unità dal domatore dalla sua parte, colpisce a cerchio e lascia la zona in fiamme), **potenziamento a tempo** (Slancio: velocità di movimento x3 per 4 s; Frenesia d'ali: velocità d'attacco x2,5 per 4 s; passa dal calcolo unico delle statistiche, quindi si somma a livelli ed evoluzione), **catena** (Lampo a catena: prende il nemico più vicino e salta 5 volte; i salti li fa l'orda, come la Folgorazione, e li disegna il combattimento), **trappola** (Tagliola: resta 10 s, il primo nemico che entra nel suo raggio resta stordito 2,5 s e sanguina; al massimo `max_active` = 3 a terra, poi sparisce la più vecchia). Il combattimento sa se un nemico è sopra una tagliola con la funzione di domanda che c'era già (`nearest_enemy_position`).
- Campi nuovi delle tecniche: danno sui corrotti (Morso sul corrotto: x2, oltre al +25% che i corrotti prendono già) e "lascia il segno" (L'occhio si apre: spento; un colpo senza danno e senza segno porta solo gli stati, senza numeri del danno). Il fuoco del furetto (colpo e fiamme a terra) dà la bruciatura; la tagliola il sanguinamento; l'occhio il terrore.
- Segnali nuovi: dalla Squadra `boost_changed`; dal Combattimento `traps_changed` e `trap_sprung`; dall'orda `chain_struck` (i salti del lampo) e `enemies_terrified` (servirà all'impresa del tasso). La scena di gioco collega l'orda al Combattimento per le tagliole.
- Statistiche: valgono anche qui (Potenza su danno e danno nel tempo, Area su raggi e larghezze anche della tagliola, Portata su gittate e salti del lampo, Movimento sulla velocità degli scatti, Ricarica). La Frenesia accorcia subito anche l'attesa dell'attacco base in corso.
- Scena di prova: `scenes/tests/test_line_techniques.tscn`. Tre gruppi (Tab cambia; da riga di comando `-- --group=2`): furetto, medusa, talpa; lumaca, colibrì, lemure; tartaruga, tasso, furetto. Le 6 tecniche partono da sole a turno (P ferma), a mano coi tasti 1-6 o dal Focus; a 24 s la prova apre da sola il Focus e mette in coda una tecnica per mostro. Ogni lancio viene controllato e scritto nel pannello Output.
- Verificato con Godot 4.7 da riga di comando, i tre gruppi più volte: "Tecniche delle linee: tutto come previsto" (statistiche e misure di ogni area; danno; bruciatura col colpo e con le fiamme a terra, e bruciature arrivate sui nemici; scatti arrivati al punto e atterraggio a 1,80 dal domatore; scudo con 0 danni presi; velocità della lumaca x2,9-3,3; attacchi del colibrì x2,25 in 4 s; catena con 5 salti su 6 nemici; tagliola che scatta su un nemico solo, lo tiene fermo e lo fa sanguinare; al massimo 3 tagliole; danno doppio sui corrotti; nemici spinti via; terrorizzati senza danno né segno; 3 tecniche dal Focus partite bene). Guardati i frame su schermo virtuale (fiamme a terra, terrorizzati, tagliole a terra, catena). Le prove di prima passano ancora (attacchi base delle linee, statistiche, movimenti, stati dei nemici, dati dei mostri); la scena di gioco e le 36 scene di prova partono senza errori.
- Aperto: un nemico stordito (anche dalla tagliola) non cammina ma la calca lo può spingere un poco, come succedeva già con la Nebbia. Con l'evoluzione (passo 25) `set_stage` dovrà aggiungere le tecniche dello stadio nuovo. La gittata delle tecniche senza mira (Lampo a catena) non si vede in mira. Lo scatto verso il domatore colpisce subito dove atterrerà (lo scatto dura una frazione di secondo).

## 2026-12-03 — Passo 20: il cambio di roster

- Fatto: nella scena di gioco si sceglie fra gli **8 mostri nuovi**, nell'ordine degli elementi (Scintillo Fuoco, Gocciolo Acqua, Ciottolo Terra, Germolo Natura, Piumetea Aria, Voltino Fulmine, Ferruga Metallo, Demonasso Corruzione); la squadra resta di 3. I 6 mostri del folklore sono usciti dal gioco: tolti i loro file, le loro 12 tecniche e le loro 12 carte.
- Schermata di scelta: 8 carte in fila (stanno in 1920x1080), con nome e sprite dello stadio 1, elemento, ruolo, zona e le 2 tecniche dello stadio 1; i testi lunghi vanno a capo. Tasti: **1-8** per i mostri (prima 1-6), **Z, X, C** per le classi (prima 7, 8, 9, che ora servono ai mostri 7 e 8).
- Un elemento solo: il codice che leggeva il secondo tipo (scelta della squadra, All-Out, progressione, registro di playtest) ora chiede al mostro i suoi elementi (`elements()`: il primo e, se c'è, il secondo), quindi va bene con uno e resterà giusto con due.
- Carte di level-up nuove, 2 per mostro (16), sulle tecniche dello stadio 1: durata del fuoco a terra e raggio dello scatto in difesa (furetto), paralisi +1 s e scudo più lungo (medusa), danno degli artigli e raggio del sasso (talpa), durata dello Slancio e spinta della Srotolata (lumaca), danno della piuma e durata della Frenesia (colibrì), ricarica del Fulmine e +2 salti della catena (lemure), +2 tagliole a terra e danno dell'Azzannata (tartaruga), terrore +1,5 s e ricarica del Morso (tasso). Numeri segnaposto. Restano le carte delle reazioni e del domatore. La progressione propone solo carte delle tecniche dei mostri in squadra e delle reazioni coi due elementi in squadra.
- Interfaccia: caselle delle tecniche e ruota del Focus mostrano il nome dello stadio in cui è il mostro (segnale nuovo della Squadra `monster_names_changed`, che riparte a ogni cambio di stadio); i nomi lunghi vanno a capo nelle caselle e rimpiccioliscono nella ruota. Se il lemure è in squadra, nella sua prima casella c'è la batteria (scritta e barretta gialla, dal segnale `battery_changed`).
- Registro di playtest: il gate ora conta le vittorie come coppie squadra + classe (la squadra sono i 3 mostri, in qualunque ordine) ed è superato con due vittorie che hanno squadra diversa e classe diversa. A fine run il riepilogo elenca le vittorie fin qui e dice se il gate è superato. Il file `gate_fase_2.cfg` del formato vecchio (sezioni "monotipo" e "mista", vittorie coi 6 vecchi) viene ripulito senza errori: quelle vittorie non contano più.
- Scene di prova: **cancellate** `test_driade`, `test_kappa` e `test_ondina` (provavano i tratti firma e i movimenti di quei tre mostri, che non ci sono più; i movimenti nuovi li prova `test_movements`). **Cambiate**: la squadra di partenza delle scene di prova (`scenes/squad.tscn`) è Scintillo, Gocciolo, Ciottolo invece di Golem, Salamandra, Kitsune, quindi tutte le scene dei sistemi generali (focus, coda, ruota, mira, lancio diretto, combattimento, classi, All-Out, level-up, ondate, gate, reazioni, tipi, knockdown...) girano coi mostri nuovi; `test_sprites` usa Germolo, Piumetea, Demonasso; `test_stats` usa due copie di prova nuove (`data/monsters/test/furetto_stats.tres` e `talpa_stats.tres`, statistiche opposte fra 1 e 5) e Ferruga vera, con le carte nuove; tolte le copie di prova vecchie. Nelle scene con HUD e ruota sono collegati i segnali nuovi (nomi e batteria) e quello della catena del lampo.
- Verificato con Godot 4.7 da riga di comando: la scena di gioco e le 33 scene di prova partono senza errori; "Statistiche: tutto come previsto", "Tecniche delle linee: tutto come previsto" (i tre gruppi), "Attacchi base delle linee", "Movimenti", "Stati dei nemici", "Dati dei mostri: tutto a posto (8 linee)". Con una scena temporanea che apre `main.tscn`, sceglie da sola squadra e classe, fa camminare il domatore, lancia le tecniche, apre il Focus e sceglie le carte: 5 run da 90 secondi di gioco con squadre diverse (fra tutte, gli 8 mostri), senza errori; tutti i mostri si muovono e attaccano, tutte le tecniche partono (anche dalla coda del Focus), le carte proposte sono sempre della squadra e ogni carta scelta cambia il suo numero (anche quelle che aggiungono salti della catena e tagliole). Provato anche il conto del gate partendo da un file del formato vecchio. Guardati i frame su schermo virtuale: schermata di scelta con 8 carte, HUD con la batteria, ruota del Focus coi nomi nuovi.
- Aperto: nel codice restano i campi e i commenti dei tratti firma dei 6 vecchi (contrattacco del Golem, carica del Kappa e simili): nessun mostro li usa più; si toglieranno o diventeranno passive col passo 23. Le carte di tecnica guardano le tecniche dello stadio 1: con l'evoluzione (passo 25) dovranno guardare lo stadio raggiunto. Nella prova delle tecniche (gruppo 3) a volte la tagliola risulta "non fermo" perché la calca spinge il nemico stordito (già noto dal passo 19).

## 2026-12-03 — Passo 21: livello ed esperienza di ogni mostro

- Fatto: ogni mostro della squadra ha un livello suo. Sistema nuovo **Livelli dei mostri** (`scripts/systems/monster_levels.gd`, scena `scenes/monster_levels.tscn`, numeri in `data/config/monster_levels.tres`): ogni nemico sconfitto dà 1 di esperienza al mostro che gli ha dato il colpo finale; per salire dal livello 1 al 2 ne servono 15, e 8 in più a ogni livello (15, 23, 31...: livello 5 a 108, livello 10 a 423, livello 13 a 708). Il livello del giocatore resta com'era. Ci sono già le due funzioni per le carte del passo 22: dare esperienza a un mostro (`add_xp`) e dargli livelli interi (`add_levels`).
- Chi dà il colpo finale: ogni colpo (`AttackInfo`) ora porta il suo autore, lo slot del mostro, e la tecnica (vuota per l'attacco base). Lo mettono la Squadra (attacchi base, scia della lumaca), il Combattimento (tecniche, e le aree a terra e le tagliole lo ereditano) e l'All-Out ("tutta la squadra"). L'orda ricorda chi ha messo bruciatura e sanguinamento (l'ultimo che li ha messi o rinnovati; se un nemico ha tutti e due, vale quello che fa più danno al secondo) e chi ha fatto scattare una reazione (il mostro della tecnica; anche la tempesta del Temporale è sua: il segnale `reactions_triggered` ora dice anche l'autore). Segnale nuovo dell'orda `enemies_defeated_by`, una volta a frame: per ogni nemico sconfitto autore, tecnica, specie del nemico, se portava il segno della Corruzione e come è morto (colpo, reazione, danno nel tempo). L'All-Out divide l'esperienza in tre parti uguali.
- **Colpi che volano** (aghi del colibrì, colpo che rimbalza del lemure): passano dalla funzione di domanda `hit_first_enemy`, che non riceve l'autore e risponde solo "colpito sì/no"; il sistema dei proiettili non sa chi ha sparato né se il colpo ha ucciso. Come deciso nel piano non ho cambiato la funzione: quelle uccisioni restano senza autore e non danno esperienza a nessuno (da chiedere a Davide).
- Crescita: le due statistiche del profilo crescono del 6% a livello, le altre del 2% (`data/config/monster_stats.tres`). Le percentuali **si sommano** livello dopo livello (al livello 11: +60% e +20%), non si moltiplicano. Passa dal calcolo unico delle statistiche della Squadra, quindi vale per attacco base, tecniche, movimento e All-Out; il gioco non si ferma.
- Interfaccia: nella prima casella di ogni mostro, sotto la ricarica, "Liv. N" e una barretta dell'esperienza; quando sale la scritta diventa gialla "Liv. N!" per un secondo e sopra il mostro sale una scritta "Liv. N!" che svanisce (tempo reale, si legge anche in Focus).
- Imprese (per il passo 25): il segnale delle uccisioni dice già autore, tecnica, specie (da lì l'elemento del nemico), se era corrotto e come è morto. Manca l'élite: servirà un campo "élite" nei dati del nemico (fase 3). La tecnica nel segnale è la copia "in campo" della Squadra: per confrontarla col file della tecnica (impresa del colibrì) basta la Squadra, che le tiene tutte e due.
- Scena di prova: `scenes/tests/test_monster_levels.tscn`. Prima parte senza squadra in campo: chiede all'orda colpi con un autore scelto e controlla che l'esperienza vada al mostro giusto (colpo finale su nemici corrotti, reazione Incendio, bruciatura con un altro mostro che colpisce dopo, sanguinamento più forte di una bruciatura, All-Out diviso, colpo che vola a nessuno). Seconda parte con furetto, talpa e tartaruga veri: li porta ai livelli 5, 3 e 10 e misura danno, ricarica, area e portata prima e dopo; poi 40 secondi di gioco (tecniche lanciate a turno, un All-Out) con il controllo di ogni uccisione e dell'esperienza arrivata.
- Verificato con Godot 4.7 da riga di comando: "Livelli dei mostri: tutto come previsto" (6 uccisioni dell'autore giusto per ogni prova; crescita esatta, per esempio Ferruga al livello 10 danno x1,54 e area x1,54 dal profilo, portata x1,18, ricarica /1,18; in partita libera esperienza di ogni mostro uguale a quella delle sue uccisioni, nessuna uccisione di tecnica o attacco base con l'autore sbagliato). Guardati i frame su schermo virtuale: scritte "Liv. N!" sopra i mostri e livello con barretta nelle caselle. Le prove di prima passano ancora (statistiche, tecniche delle linee nei tre gruppi, attacchi base delle linee, movimenti, stati dei nemici, dati dei mostri); la scena di gioco e le 34 scene di prova partono senza errori.
- Run accelerata (scena temporanea, non salvata, che apre la scena di gioco, sceglie squadra e Stratega, lascia il domatore fermo, lancia ogni tecnica appena è pronta e l'All-Out appena è pieno, sceglie sempre la prima carta): 10 minuti, circa 2270 nemici sconfitti per run, giocatore al livello 15. Livelli dei mostri a 10:00: Scintillo 17, Gocciolo 8, Ciottolo 12; Germolo 16, Piumetea 7, Gocciolo 10; Voltino 12, Ciottolo 13, Demonasso 10; Ferruga 10, Demonasso 10, Germolo 17. Il livello 5 arriva fra i 3 e i 5 minuti. Quasi tutti fra 10 e 13; la lumaca (la scia uccide moltissimo) va oltre, la medusa (attacco debole) resta indietro: ci penseranno le carte del passo 22 e il bilanciamento.
- Esperienza persa dai colpi che volano: circa 450 nemici a run col colibrì in squadra (il 20% di tutti; Piumetea arriva al 7, con quelle uccisioni arriverebbe al 12) e circa 440 col lemure (il 19%; Voltino arriva al 12, arriverebbe al 16). Con tutti e due in squadra, 812 su 2266 (36%).
- Aperto: decidere con Davide come dare l'autore ai colpi che volano (per esempio far ricevere a `hit_first_enemy` anche l'autore: è una modifica della funzione di domanda). Col domatore che cammina in tondo veloce la run accelerata uccide molto meno (l'orda resta indietro): i numeri sopra sono col domatore fermo. Il registro di playtest non scrive ancora i livelli dei mostri.

## 2026-12-03 — Passo 22: le carte nuove del level-up

- Fatto: la quota del 60% è diventata "carta di un mostro", di quattro generi: **tecnica** (le 16 carte che c'erano), **statistica**, **+1 livello** ed **esperienza**. Quote segnaposto in `data/config/progression.tres`: dentro il 60%, tecnica 40%, statistica 30%, livello 15%, esperienza 15% (sul totale: 24%, 18%, 9%, 9%); reazioni 25% e domatore 15% come prima.
- Carte generiche: un file solo per genere, senza mostro dentro: `data/cards/allenamento.tres` (+1 livello), `lezione.tres` (esperienza: metà di quella che serve al mostro per passare dal suo livello al prossimo, per esempio 24 al livello 5), `esercizio.tres` (una statistica +10%). Quando propone le carte, la progressione fa una copia della carta per un mostro della squadra (per la statistica sceglie anche quale delle 6, a caso) e ci scrive nome e sprite dello stadio in cui è e il suo livello. La stessa carta può uscire per due mostri diversi nella stessa offerta ("Allenamento: Scintillo" e "Allenamento: Gocciolo"), così il giocatore sceglie chi aiutare; la stessa carta allo stesso mostro no. Per +1 livello ed esperienza chi è indietro esce più spesso: ogni livello di distacco dal più alto aggiunge 0,25 al suo peso (4 livelli indietro = il doppio; numero nel config).
- Sulla carta: sprite del mostro, nome della carta, una riga colorata con chi cresce e come ("Scintillo · Liv. 3 → 4", "Gocciolo · Liv. 5 · +24 esperienza", "Ciottolo · Liv. 9 · Colpo d'artigli"), e la frase. La carta statistica si chiama come la statistica ("Potenza +10%") e dice cosa cambia. Reazioni e domatore come prima.
- Chi applica cosa (sempre col segnale `card_applied` della progressione): i Livelli dei mostri fanno +1 livello ed esperienza (`add_levels`, `add_xp`); la Squadra fa la statistica, che passa dal calcolo unico delle statistiche e **si somma** alla crescita per livello (Ciottolo al livello 9 con Potenza nel profilo: +48%, con una carta +58%); le tecniche come prima. La progressione sa nomi e sprite dello stadio dalla Squadra (segnale nuovo `monster_sprites_changed`, insieme ai nomi) e i livelli dai Livelli dei mostri (`level_changed`). Senza i Livelli dei mostri nella scena non escono carte livello ed esperienza.
- Registro di playtest: carte scelte e scartate col nome del mostro ("Lezione (Gocciolo)", "Fiamme lunghe (Scintillo)").
- Scene: i Livelli dei mostri ora ci sono anche in `test_level_up`, `test_squad_select`, `test_classes` e `test_waves` (prima solo nella scena di gioco). Scena di prova nuova `scenes/tests/test_cards.tscn`, che scrive tutto nel pannello Output: (1) 4000 offerte simulate coi mostri ai livelli 1, 5 e 9: frequenze dei 6 generi vicine alle quote (scarto sotto 0,01), solo mostri in squadra col nome e lo sprite giusti, niente doppioni, +1 livello ed esperienza per chi è indietro circa 3:2:1, tutte e 6 le statistiche escono, una rimescolata non ripropone le carte buttate; (2) 15-25 carte scelte davvero (come col tasto L), provando ogni genere almeno 3 volte e controllando dopo ogni scelta: +1 livello alza il livello di quel mostro e solo di quello, esperienza aggiunge la quantità giusta (e fa salire se basta), statistica cambia solo i numeri di quella statistica di quel mostro e del rapporto atteso, tecnica cambia il suo numero; (3) una carta per ognuna delle 6 statistiche a ogni mostro, con i numeri controllati, e sulla talpa la pausa fra due attacchi base e la velocità di movimento misurate prima e dopo. Alla fine lascia aperta una schermata delle carte.
- Verificato con Godot 4.7 da riga di comando: "Carte nuove: tutto come previsto" in 6 prove di fila (dopo aver reso più lunga, se serve, la misura della talpa, che a volte resta ferma sul lato con più nemici). Guardati i frame della schermata su schermo virtuale: si leggono sprite, nome, mostro e livello. Le prove di prima passano ancora (statistiche, livelli dei mostri, tecniche delle linee nei tre gruppi, attacchi base delle linee, movimenti, stati dei nemici, dati dei mostri); la scena di gioco e le 35 scene di prova partono senza errori. Run accelerate con una scena temporanea (non salvata) che apre la scena di gioco, sceglie squadra e classe, lancia le tecniche e sceglie sempre la prima carta: 5 run da 10 minuti con squadre diverse, senza errori, tutti i generi di carta scelti; il registro di playtest a fine run elenca le carte coi nomi dei mostri.
- Aperto: le carte di tecnica guardano ancora le tecniche dello stadio 1 (passo 25). Le carte statistica non hanno un limite e la statistica è a caso (non segue il profilo di crescita): da decidere col bilanciamento. I colpi che volano non danno ancora esperienza (passo 21), quindi colibrì e lemure restano indietro e ricevono più spesso le carte +1 livello ed esperienza. Nella schermata delle carte la riga d'aiuto in basso tocca le caselle delle tecniche dell'HUD (c'era già prima, ora un po' di più perché le carte sono più alte).

## 2026-12-03 — Passo 23: le passive

- Fatto: le passive sono vere. `PassiveData` ha un effetto (elenco) e i suoi numeri (bonus, moltiplicatore, quanti, ogni quanti, secondi, raggio...), scritti nei file degli 8 mostri, dentro lo stadio 1 (numeri segnaposto). Ogni mostro ha **una passiva attiva sola**. La Squadra la tiene e la manda a tutti col segnale nuovo `passives_changed`; la applicano Squadra, Combattimento e Orda, ognuno la sua parte. C'è la funzione per cambiarla a run in corso (`set_passive` della Squadra): la userà l'evoluzione (passo 25).
- Scelta a inizio run: nella schermata di scelta, sotto le carte, per ogni mostro scelto le sue 2 passive con nome e frase; la prima è già scelta, clic sull'altra per cambiarla. R ricomincia con la stessa squadra, la stessa classe e le stesse passive (anche C e ritorno le ricorda). La schermata manda `passives_chosen` prima di `squad_chosen`. Le carte dei mostri ora sono un po' più basse per farci stare la fila delle passive.
- Le 16 passive dello stadio 1: **Duellista** (+40% se la tecnica del furetto è la prima della raffica uscita dalla coda del Focus: è il vecchio bonus della Kitsune, ora solo per le sue tecniche); **Passo ardente** (il fuoco a terra delle sue tecniche dura il doppio; lo scatto verso il domatore lascia una scia di fuoco lungo il percorso); **Veleno urticante** (gli storditi prendono +30% da tutto); **Occhio vigile** (+6% di velocità della Pulsazione per ogni nemico entro 4 unità dal domatore, fino a 10); **Spuntoni a grappolo** (ogni 4 Spuntoni, il quarto spunta sotto i 3 nemici più vicini: come la scheda di MOSTRI.md); **Terreno franoso** (dove colpisce lo Spuntone resta 3 s terra smossa che rallenta del 40%: segnale nuovo `ground_area_dropped`, la disegna il Combattimento); **Spine velenose** (chi è punto dai rovi resta indebolito 3 s: +20% da tutto, lo stesso stato della Ruggine); **Scia lunga** (rovi x2); **Mira lontana** (aghi e tecniche fino a +50% sul nemico più lontano, tutto il bonus alla gittata massima; per gli aghi il danno si calcola quando l'ago parte); **Salto in più** (+1 rimbalzo); **Voltaggio elevato** (la batteria piena dà il Focus e resta piena; la prossima tecnica del lemure la svuota, fa +60% e si ricarica in +50%: segnale nuovo `technique_empowered`); **Più tagliole** (+2: 5 a terra); **Guscio a punte** (ogni 0,5 s chi la tocca prende 4 di danno, con la Potenza); **Fame** (+30% ai corrotti, graffi e tecniche); **Brivido** (graffi +40% sui terrorizzati).
- **Preda** non è programmata: c'è nei dati ma ha un effetto vuoto. Serve sapere quale nemico colpisce ogni ago, e gli aghi passano dalla funzione di domanda `hit_first_enemy`, che riceve solo danno ed elemento (regola 6: da chiedere a Davide).
- Tolti i vecchi tratti firma dei 6 mostri del folklore, che nessuno usava più: campi in `MonsterData` e codice (contrattacco del Golem, Focus dell'Ondina in coda, bonus della Driade sui rallentati, Focus in più della Salamandra sui knockdown, carica dell'All-Out del Kappa). Il segnale dell'orda `enemies_knocked_down` ora dice solo quanti; tolta dalle scene la connessione `damaged` del domatore verso la Squadra.
- Interfaccia: nell'HUD, nella prima casella di ogni mostro, sotto il livello, il nome della passiva attiva. Il registro di playtest scrive "Passive: Duellista (Scintillo), ..." e, se cambiano durante la run, quando.
- Scena di prova: `scenes/tests/test_passives.tscn`. Tre gruppi uno dopo l'altro (la scena si ricarica da sola; Tab salta al prossimo; `-- --group=2` ne fa uno solo, `-- --quit-at-end` si chiude alla fine): furetto, medusa, talpa; lumaca, colibrì, lemure; tartaruga, tasso, medusa. Per ogni passiva la sceglie da codice e misura senza e con: danno dei lanci in una raffica del Focus, durata del fuoco e della scia a terra, quanto più danno prendono i nemici storditi, indeboliti, corrotti o terrorizzati (due colpi di prova piccolissimi nello stesso frame, prima e dopo lo stato), pausa fra due Pulsazioni secondo la folla, schema degli Spuntoni, terra smossa, durata dei rovi, danno degli aghi secondo la distanza, rimbalzi, batteria e ricarica del lemure, tagliole a terra, colpi del guscio, moltiplicatori dei graffi.
- Verificato con Godot 4.7 da riga di comando: "Passive: tutto come previsto (16 passive provate)", più volte a 60 fps fissi e una volta a tempo reale. Le prove di prima passano ancora (statistiche, dati dei mostri, attacchi base delle linee, movimenti, stati dei nemici, livelli dei mostri, carte nuove, tecniche delle linee nei tre gruppi); la scena di gioco e le 36 scene di prova partono senza errori. Con una scena temporanea (non salvata) che apre la scena di gioco, sceglie squadra, passive e classe e lancia le tecniche: 7 run da 60-90 secondi con tutte le 16 passive, anche una ricominciata con R (stesse passive), senza errori; il riepilogo del registro elenca le passive. Guardati i frame su schermo virtuale: schermata di scelta con le passive e HUD col nome della passiva.
- Aperto: Preda (vedi sopra). Il Guscio a punte fa un piccolo lampo a terra a ogni colpo (passa dagli attacchi base ad area). Passo ardente vale anche per gli scatti semplici (DASH), che oggi nessun mostro allo stadio 1 ha. Un mostro reclutato col patto prenderà una passiva a caso (fase 3). Le passive degli stadi 2 e 3 sono ancora solo nome e frase (passo 26).

## 2026-12-03 — Passo 24: la ruota del Focus a due livelli, fino a 4 tecniche, via il lancio diretto

- Fatto: la **ruota del Focus ha due livelli**. Si apre sui 3 mostri (uno spicchio per mostro, col tasto [1], [2], [3], il nome del suo stadio, il bordo del colore dell'elemento e lo stato: "2 di 2 pronte", "in ricarica", "in coda (1)", "serve 25 Focus"). Scelto un mostro, mostra le sue tecniche (da 1 a 4: con 2 a sinistra e a destra, con 3 e 4 a spicchi dall'alto a sinistra in senso orario), con elemento, nome e ricarica, e nel buco al centro il mostro aperto. Il mostro si sceglie col clic sul suo spicchio, coi tasti **1, 2, 3** o passando al mostro accanto con **A** e **D** (i tasti valgono a ogni livello, anche durante la mira: la mira si annulla). Sul livello dei mostri, A e D partono dall'ultimo mostro aperto (all'apertura del Focus D apre il primo e A l'ultimo). Clic su una tecnica: si mira e si conferma come prima; confermata, la ruota torna ai mostri. Il **clic destro torna indietro di un livello** (dalla mira alle tecniche, dalle tecniche ai mostri) e sui mostri toglie dalla coda l'ultima tecnica, come prima. Un mostro con una tecnica in coda si apre lo stesso (si vedono le sue tecniche) ma non se ne può scegliere un'altra. La coda resta di 3, una per mostro. La ruota sta 40 pixel più in alto del centro per non coprire le caselle dell'HUD, e si nasconde mentre si sceglie una carta di level-up (prima i clic sulle carte potevano finire sulla ruota).
- **Via il lancio diretto**: fuori dal Focus le tecniche non si lanciano più; i mostri usano solo l'attacco base. Tolti il segnale `technique_cast_requested` della mira, `on_technique_cast_requested` della Squadra, le loro connessioni in tutte le scene e la scena `test_direct_cast`. Il segnale `technique_launched` non ha più `from_queue` (ogni tecnica parte dalla coda): Duellista e lo Stratega ora contano ogni lancio come parte della raffica, cioè come prima per quelle dal Focus. Il registro di playtest scrive "Tecniche lanciate (dalla coda del Focus): N".
- Tasti: le azioni `technique_1-6` e `squad_pick_7-8` sono diventate `pick_1-8` (tasti da 1 a 8): le usano la schermata di scelta (mostri 1-8), le carte di level-up (1-3 e 4 rimescola) e la ruota (1-3). Nuove `wheel_previous` (A) e `wheel_next` (D). A Focus aperto il domatore non si muove (c'era già in `tamer.gd`), quindi A e D non danno fastidio; chiuso il Focus con D ancora premuto, il domatore riparte a camminare.
- **HUD**: una casella per mostro invece che per tecnica: in alto "[1] Scintillo" (il tasto che lo sceglie nella ruota) e il livello a destra, la barretta dell'esperienza, la passiva, la batteria del lemure, e sotto una riga per ogni tecnica (quadratino del colore del tipo, nome, ricarica o "in coda"). Va bene con 2, 3 o 4 tecniche. Aggiornate le scritte d'aiuto: debug overlay ("In Focus: 1-3, A / D scelgono il mostro") e schermata di scelta (come si usa il Focus).
- Squadra: l'attesa fra due lanci della coda ora scorre sempre (prima solo con la coda piena); nel gioco non cambia niente (a Focus chiuso riparte da zero), ma una tecnica messa in coda a Focus chiuso parte subito: lo fanno le scene di prova che prima usavano il lancio diretto (`test_line_techniques`, `test_passives`, `test_monster_levels`), che ora lanciano così.
- Mostri di prova nuovi in `data/monsters/test/`: `talpa_4_tecniche.tres` (Ciottolo con 4 tecniche) e `lemure_3_tecniche.tres` (Voltino con 3).
- Scena di prova nuova: `scenes/tests/test_wheel_two_levels.tscn`. Gioca da sola coi tasti e i clic veri (Spazio, 1-3, A, D, clic sugli spicchi, clic destro) e scrive nel pannello Output ogni controllo: si apre sui mostri; 1, 2, 3, A, D e il clic aprono il mostro giusto con le sue tecniche; ogni spicchio sceglie la tecnica giusta e va in mira; il clic destro torna indietro; la conferma mette in coda e costa 25 Focus; un mostro in coda non accetta la seconda; il clic destro sui mostri la toglie e restituisce il Focus; una raffica di 3 parte in ordine; fuori dal Focus tasti 1-6, A, D e clic non lanciano niente; con la barra vuota non si sceglie niente ("serve 25 Focus"); a Focus aperto A e D tenuti premuti non muovono il domatore (e fuori dal Focus sì). Due gruppi: Scintillo, Gocciolo, Ciottolo (2 tecniche); Scintillo, Voltino con 3, Ciottolo con 4. `-- --pose=0` (o 1, 2, 3) lascia la ruota aperta sui mostri (o su un mostro) per guardarla. `test_wheel.tscn` resta la scena da provare a mano.
- Verificato con Godot 4.7 da riga di comando: "Ruota a due livelli: tutto come previsto" nei due gruppi (44 e 50 controlli). Le prove di prima passano ancora: tecniche delle linee nei tre gruppi (il gruppo 2 una volta su quattro ha dato "non ha colpito nessuno" per la Piuma lanciata dal Focus: il nemico mirato era già morto, poi 3 volte su 3 a posto), passive (16), livelli dei mostri, statistiche, carte nuove, attacchi base delle linee, movimenti, stati dei nemici, dati dei mostri; la scena di gioco e le 35 scene di prova partono senza errori. Guardati i frame su schermo virtuale: ruota sui mostri, sulle tecniche con 2 e con 4, e la scena di gioco in Focus con l'HUD nuovo. Run accelerate con una scena temporanea (non salvata) che apre la scena di gioco e lancia le tecniche solo dal Focus coi tasti e i clic veri (Spazio, 1-3 o D, clic sulla tecnica, clic sul nemico più vicino, Spazio): 4 run da 4 minuti con squadre e classi diverse (13-22 aperture del Focus a run, un All-Out lanciato), senza errori, domatore mai mosso a Focus aperto, tutte le tecniche messe in coda partite.
- **Da tenere d'occhio** (deciso da Davide): con la barra del Focus vuota non si lancia nessuna tecnica. Nelle run accelerate, aprendo il Focus appena c'erano 25 Focus e una tecnica pronta, sono partite 16-26 tecniche in 4 minuti (circa una ogni 10-15 secondi, quasi sempre una sola per apertura); prima, col lancio diretto, le tecniche partivano appena pronte. Da sentire giocando: forse il Focus va ricaricato di più (costo, ricarica, knockdown) ora che è l'unico modo.
- Aperto: l'evoluzione (passo 25) darà la terza e la quarta tecnica: ruota e HUD sono già pronti. Nell'HUD, con 4 tecniche e la batteria, la casella più alta tocca appena il bordo basso della ruota. Il registro di playtest conta le tecniche lanciate, non ancora quante aperture del Focus finiscono senza Focus per pagare.

## 2026-12-03 — Passo 25: l'evoluzione

- Fatto: sistema nuovo **Evoluzione** (`scripts/systems/evolution.gd`, scena `scenes/evolution_system.tscn`). Ascolta i segnali degli altri (livelli dei mostri, uccisioni e terrore dall'orda, batteria dalla squadra, colpo dell'All-Out, oggetti raccolti) e tiene il conto della condizione di ogni mostro verso il prossimo stadio, come è scritta nei dati di ogni stadio: **livello**; **impresa** fatta dal mostro stesso (batteria piena, nemici terrorizzati, corrotti sconfitti, nemici sconfitti o risucchiati con una tecnica) con il **livello di riserva**; **oggetti da raccogliere** con riserva; **primo All-Out dopo il livello X** (lemure). I conti valgono per il prossimo stadio e ripartono da zero a ogni evoluzione. Arrivato alla condizione il mostro evolve da solo, appena si può: a Focus chiuso, con la coda delle tecniche vuota e senza carte da scegliere aperte.
- All'evoluzione il gioco si ferma (come per le carte) e si apre la **schermata dell'evoluzione** (`scripts/ui/evolution_screen.gd`): sprite e nome di prima → sprite e nome nuovi (il nuovo compare con un lampo e crescendo), come ci è arrivato, la tecnica nuova (o "nessuna per ora"), "Statistiche +20%", e le 2 passive del nuovo stadio da scegliere con clic o tasti 1 e 2 (per 0,35 secondi dopo l'apertura i tasti non scelgono, così un tasto premuto per altro non sceglie per sbaglio). Poi la Squadra (`on_stage_change_requested`) cambia sprite, grandezza e movimento, aggiunge la tecnica nuova in fondo all'elenco (segnale nuovo `techniques_changed`: la ricevono ruota, HUD, mira, combattimento, All-Out e progressione, così il mostro passa a 3 e poi 4 tecniche), mette la passiva scelta e fa il **salto delle statistiche**: `evolution_jump` (+20%) per stadio si **somma** alla crescita di livelli e carte, come dice il piano (livello 5 con +6% e stadio 2: x1,44). Sopra il mostro sale il suo nome nuovo.
- Due pause insieme vanno una dopo l'altra: le carte aspettano la fine dell'evoluzione (i livelli raggiunti intanto restano da scegliere) e l'evoluzione aspetta la fine delle carte; se evolvono due mostri, uno dopo l'altro; se un mostro ha già la condizione dello stadio dopo (per esempio coi livelli), evolve di nuovo subito dopo.
- **Oggetti a terra**: sistema nuovo `scripts/systems/pickups.gd` (scena `scenes/pickups.tscn`, numeri in `data/config/pickups.tres`): pochi nodi, un cristallo a otto facce che galleggia e gira, con un cerchio chiaro a terra; il domatore lo raccoglie passandoci sopra (raggio 1,2). Li fa cadere l'Evoluzione: un nemico del tipo giusto sconfitto (da chiunque) lascia un frammento con la probabilità scritta nei dati dello stadio (talpa: 10%, campi nuovi `item_drop_chance`, `item_short_name`, `item_color`), solo finché servono al mostro; al massimo 15 a terra, poi sparisce il più vecchio; quando il mostro evolve quelli rimasti spariscono.
- **HUD**: nella casella di ogni mostro, sotto la passiva, a che punto è l'evoluzione: "Evolve: Liv. 5", "Evolve: Batteria piena 3/10 · o Liv. 6", "Evolve: Terrore 23/50", "Evolve: Frammenti 3/10 · o Liv. 12", "Evolve: All-Out dal Liv. 10" e poi "lancia un All-Out!", "Evolve: pronto!" in giallo quando aspetta il suo turno; niente allo stadio finale. Le imprese che oggi non si possono fare mostrano solo la riserva ("Evolve: Liv. 12" per il colpo finale a un élite e per il Colpo al cuore, che non c'è ancora).
- Altri sistemi: la **progressione** propone le carte delle tecniche degli stadi raggiunti (segnale nuovo della Squadra `monster_stages_changed`); il **Tempo** si ferma durante l'evoluzione e non apre il Focus; il **registro di playtest** scrive "Evoluzioni: Scintillo → Mascardo (stadio 2) a 2:52, livello 5; ..." col tempo della run (ora anche i cambi di passiva usano il tempo della run). L'orda dice anche **dove** era ogni nemico sconfitto (`enemies_defeated_by`, per far cadere gli oggetti) e **chi** ha terrorizzato (`enemies_terrified`): sono segnali, nessuna funzione di domanda nuova. Le copie delle tecniche della Squadra sanno da che file vengono (`origin`), così l'impresa "con la tecnica X" riconosce la copia in campo.
- Pronto per il passo 26: il conto dei nemici risucchiati da una tecnica (`on_enemies_pulled`, per il Gorgo della medusa) c'è e si prova nella scena di prova, ma nessuno lo chiama ancora: lo farà l'orda quando il Gorgo ci sarà. L'impresa del colibrì guarda `feat_technique`, oggi vuoto (il Colpo al cuore arriva al passo 26). Quando il passo 26 riempirà tecniche e passive degli stadi 2 e 3, l'evoluzione le darà da sola.
- Scena di prova: `scenes/tests/test_evolution.tscn`. Gioca da sola (tasti e clic veri dove conta) con mostri di prova che hanno una tecnica finta negli stadi 2 e 3 (`data/monsters/test/evo_*.tres`, `data/techniques/test/`). Gruppo 1: furetto (livello 2 provato con il Focus aperto e una tecnica in coda: l'evoluzione aspetta; un tasto premuto subito non sceglie; poi impresa "3 nemici sconfitti con la Prova dello stadio 2", con colpi di altri mostri o di altre tecniche che non contano), tasso (impresa del terrore, il terrore del furetto non conta; poi riserva al livello 6 senza i corrotti, quelli di altri non contano), talpa (livello, poi frammenti: dai nemici normali non cadono, da quelli di Terra sì, il domatore cammina coi tasti a prenderne 3, quelli rimasti spariscono e dopo non ne cadono più). Gruppo 2: lemure (batteria piena 2 volte; poi All-Out prima del livello 3 che non basta, livello 3 senza All-Out che non basta, All-Out dopo che basta), medusa (risucchi della tecnica sbagliata o di un altro che non contano), furetto vero che arriva al livello 12 mentre si aprono le carte: carte, stadio 2, carte rimaste, stadio 3, mai due schermate insieme. Per ogni evoluzione controlla gioco fermo, passiva scelta attiva, nome, sprite, grandezza, movimento, tecniche in ruota, HUD e carte, e il salto delle statistiche misurato sul danno base. `-- --pose=1` lascia aperta la schermata, `-- --pose=2` mette dei frammenti a terra.
- Verificato con Godot 4.7 da riga di comando: "Evoluzione: tutto come previsto" (gruppo 1: 111 controlli, gruppo 2: 78), più volte. Guardati i frame su schermo virtuale: schermata dell'evoluzione (Scintillo → Mascardo, carte delle passive) e frammenti a terra con l'HUD che dice "Evolve: Frammenti 0/3 · o Liv. 20". Le prove di prima passano ancora (livelli dei mostri, carte nuove, statistiche, movimenti, passive, ruota a due livelli, tecniche delle linee nei tre gruppi, attacchi base delle linee, stati dei nemici, dati dei mostri); la scena di gioco e le 37 scene di prova partono senza errori.
- **Run accelerate** (scena temporanea, non salvata: scena di gioco, scelte automatiche, Focus ogni 6 secondi con una tecnica pronta per mostro, All-Out appena pieno, prima carta e prima passiva, domatore fermo che va solo a prendere i frammenti e che non muore). Quattro run da 10 minuti, giocatore al livello 15:
  - Scintillo, Gocciolo, Ciottolo (Stratega): Mascardo 2:52 (liv. 5), Efirella 3:11, Scavino 4:59, Ciclomeda 6:45 (riserva liv. 10), Fioretto 7:35 (riserva liv. 12), Drusore 9:58 (10 frammenti raccolti, caduti 10).
  - Germolo, Piumetea, Voltino (Cacciatore): Ampero 1:31 (10 batterie piene, al liv. 1), Uncinella 3:30, Selvalla 7:16. **Piumetea resta al livello 2 e Voltino al 2**: i loro colpi che volano non danno esperienza (aperto dal passo 21), quindi il colibrì non arriva neanche allo stadio 2 e il lemure non arriva al livello 10 per lo stadio 3.
  - Ferruga, Demonasso, Ciottolo (Specialista): Scavino 2:02, Drusore 2:55 (frammenti, con un'ondata di Terra), Elmuga 4:20, Fortezzuga 9:49. **Demonasso resta allo stadio 1** (Terrore 4/50).
  - Voltino, Demonasso, Gocciolo (Stratega): Ampero 1:31, Efirella 5:55, Ciclomeda 9:43. Voltino al liv. 9 (niente stadio 3), **Demonasso allo stadio 1** (Terrore 7/50).
  - Quindi oggi arrivano allo stadio 3 entro i 10 minuti furetto, medusa, talpa, lumaca e tartaruga (alcuni proprio alla fine); non ci arrivano colibrì e lemure (esperienza dei colpi che volano) e il tasso (l'occhio si lancia solo dal Focus e terrorizza pochi nemici: 50 sono troppi e lo stadio 2 non ha riserva).
- Aperto: da decidere con Davide l'esperienza dei colpi che volano (blocca colibrì e lemure) e il terrore del tasso (numero più basso o un livello di riserva anche per lo stadio 2). Gli élite (fase 3) mancano: il furetto evolve solo con la riserva. L'evoluzione aspetta finché c'è una tecnica qualsiasi in coda, non solo quella del mostro che evolve (più semplice; la coda parte in meno di un secondo). Gli oggetti a terra non spariscono col tempo.

## 2026-12-03 — Passo 26a: stadi 2 e 3 del furetto (Scintillo → Mascardo → Fioretto)

- Fatto: il furetto ha le sue tecniche e le sue passive degli stadi 2 e 3 (numeri segnaposto, nei dati). Quando evolve, l'evoluzione del passo 25 gliele dà da sola. Movimento e stoccata non cambiano (la scheda non lo chiede).
- **Frustata di coda** (stadio 2, `data/techniques/frustata_di_coda.tres`): senza mira, un cerchio attorno al furetto (raggio 3) che ferisce, brucia e respinge di 5 unità chi c'è dentro. È la spinta che c'era già (come la Srotolata): solo un file di dati.
- **Balzo fiammante** (stadio 3, `data/techniques/balzo_fiammante.tres`): effetto nuovo `LEAP_AND_BURN`. Si mira un cerchio (gittata 10); il furetto ci salta sopra ad arco (lo sprite sale fino a 2,5 unità a metà salto, l'ombra resta a terra) e il colpo arriva **quando atterra**: il Combattimento aspetta il tempo del volo (distanza / velocità dello scatto, col tempo di gioco), poi colpisce il cerchio e lo lascia in fiamme per 3 s, con la bruciatura. Con Passo ardente lascerebbe anche la scia lungo il salto (oggi non capita: allo stadio 3 la passiva è una delle due dello stadio 3).
- Carte di level-up nuove: **Coda possente** (Frustata: spinta +50%) e **Atterraggio rovente** (Balzo: raggio +25%). Escono solo quando il furetto ha la tecnica.
- Passive (effetti nuovi in `PassiveData`, campi nuovi `reach_bonus` e `area_bonus`):
  - **Impeto ardente** (stadio 2, la Squadra): dopo una sua tecnica che lo sposta (scatti e balzo) o che colpisce col suo elemento, il prossimo attacco base ha +50% di danno e +50% di portata; quello dopo torna normale. Gli scatti del movimento e le fiamme a terra non contano. "Colpo diretto" vuol dire "la tecnica è partita": la Squadra non sa se ha preso qualcuno.
  - **Fiamma purificatrice** (stadio 2, il Combattimento): i colpi e le fiamme a terra delle sue tecniche danno una bruciatura che non scade (durata infinita, che l'orda sapeva già tenere dal passo 18).
  - **Momento eroico** (stadio 3, il Combattimento): se la sua tecnica è la terza della raffica, +50% di danno e area +40% (raggio, larghezza o apertura).
  - **Punizione** (stadio 3, il Combattimento): quando una bruciatura **messa dal furetto** finisce (scaduta, o il nemico muore bruciando), il nemico e chi gli sta entro 2,5 unità prendono il 10% della sua vita massima. Il colpo non ha elemento (danno esatto, niente debolezze né segno) e non brucia; è del furetto (esperienza). Può fare catena: chi muore bruciando per quel colpo esplode a sua volta nel frame dopo. Il segnale dell'orda `burns_ended` ora dice anche **chi** aveva messo la bruciatura (è un segnale, nessuna funzione di domanda nuova); l'orda svuota l'elenco prima di mandarlo, così le bruciature finite durante l'esplosione non si perdono. Collegato in tutte le scene che hanno orda e combattimento.
- Scena di prova: `scenes/tests/test_line_furetto.tscn` (furetto, medusa, talpa). Porta il furetto allo stadio 2 e poi al 3 come fa l'evoluzione, controlla nome e tecniche, lancia le due tecniche nuove e prova le 4 passive senza e con. `-- --pose=1` (Frustata) o `--pose=2` (Balzo) lancia la tecnica ogni 2 secondi per guardarla.
- Verificato con Godot 4.7 da riga di comando: "Furetto stadi 2-3: tutto come previsto (45 controlli)", a 60 fps fissi e due volte a tempo reale (Frustata: nemici nel cerchio da 13 a 0 in 0,4 s; Balzo: colpo dopo 0,267 s per 0,28 attesi, furetto sul punto, arco fino a 2,50, fiamme 3 s dopo l'atterraggio; Impeto: stoccata 2,55 → 3,83 e danno 6 → 9 una volta sola; Fiamma purificatrice: 0 bruciature scadute e 50 nemici morti bruciando, senza 20 scadute; Momento eroico: Frustata terza 25,2 con raggio 5,88, prima 16,8 con 4,2; Punizione: 19-22 colpi per 19-22 bruciature finite, nello stesso punto e frame, 10% esatto, niente colpo per una bruciatura senza autore né senza passiva). Guardati i frame su schermo virtuale (cerchio della Frustata, salto e atterraggio con le fiamme, HUD di Fioretto con 4 tecniche). Le prove di prima passano ancora: evoluzione (gruppi 1 e 2: il furetto vero ora prende Frustata e Balzo), passive (16), tecniche delle linee nei tre gruppi, stati dei nemici, statistiche, livelli dei mostri, carte nuove, movimenti, attacchi base delle linee, ruota a due livelli, dati dei mostri; la scena di gioco e le 38 scene di prova partono senza errori.
- Aperto: Punizione sugli élite (5% invece del 10%) e l'impresa dello stadio 3 (colpo finale a un élite) aspettano gli élite (fase 3): oggi il furetto va allo stadio 3 con la riserva al livello 12. Con Momento eroico la mira mostra l'area normale, non quella più grande (non sa ancora in che posto della raffica partirà). Il Balzo, come lo scatto verso il domatore, non controlla se il punto d'arrivo è dentro il Campo: dopo l'atterraggio il movimento lo riporta nella zona.
