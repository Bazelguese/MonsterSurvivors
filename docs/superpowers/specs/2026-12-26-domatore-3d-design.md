# Il domatore in 3D, low-poly: progetto

**Approvato da Davide il 2026-12-26** ("Sì ma deve essere come quei video che ti ho mandato, qualcosa di figo in lowpoly"). È un'eccezione alla regola "tutti i personaggi sono sprite piatti", per il solo domatore, e per ora solo in una scena di prova.

## Perché
Nella partita il domatore è una capsula bianca, e la telecamera gli gira tutto attorno: un modello vero si vede bene da ogni lato.

## Riferimenti (guardati il 2026-12-26)
- **tantin_studio, "The Inspector"** (reel DhFIVckhHHW) e **Mr. Kim** (DgzBAKmBZGu): poche facce, tessuto dipinto a mano con pieghe e retino, un cappotto di un colore solo che fa da firma.
- **saldiidii** (DhVglRgIrTb): cappotto lungo con le sue ossa, fodera di un altro colore che si vede correndo, posa forte.
- **sabiartrin** (DgXF-jXAXLq): piani semplici su cui si dipinge; collo alto; ciocche fatte di lastre.
- **retromesh** (DhBwafYxVJu): 1236 o 604 triangoli da lontano sono quasi uguali.

Sono riferimenti di tecnica: niente viene copiato da quei personaggi.

## Aspetto
Deciso con Davide: cappotto bianco e sciarpa gialla (quelli del disegno del duello), stile low-poly dei video.
Proposte di Claude, da giudicare guardando:
- proporzioni da persona, non da pupazzo;
- sciarpa alta che copre la bocca: così "volto o figura anonima" resta una scelta aperta (`AMBIENTAZIONE.md`);
- guantone da falconiere sul braccio sinistro, quello con cui dà gli ordini;
- fodera ocra che si vede quando il cappotto si apre; due anelli intrecciati sulla schiena (il legame);
- niente viola (è l'orda), niente rosa (è la Corruzione), occhi mai rossi.

## Movimenti
Fermo, corsa, ordine, colpito, a terra, in sella. Cappotto e sciarpa hanno ossa loro.

## Come si costruisce (approcci)
1. **Modello vero scritto da un "forno"** (`tools/`), come effetti, suoni e mappe: lo script scrive il `.glb` e il tessuto dipinto. **Scelto**: si corregge a parole, si rifà uguale, non serve installare Blender (che però apre il file).
2. Blender comandato da codice: stesso risultato, 300 MB in più da installare. Era la prima idea; non serve.
3. Fogli di sprite in otto direzioni ricavati dal modello: con la telecamera libera si vedrebbero gli scatti fra una direzione e l'altra.

## Passi
- **T1**: modello, tessuto, movimenti e vetrina `scenes/tests/test_tamer_model.tscn`, accanto ai mostri e all'orda. **Poi si aspetta il giudizio di Davide.**
- **T2**: nella partita al posto della capsula (si gira dove cammina, corre, sella, colpito, a terra, sagoma nel canyon), prima in una scena di prova.
- **T3**: il duello, coi disegni ricavati dal modello o col modello stesso.

## Fuori
Gioco vero, duello e sprite dei mostri non si toccano in T1.

## Controlli di T1
Al massimo 2700 triangoli (erano 2500: i cento in più sono il cappotto che si piega attorno alle gambe, 2026-12-26); niente triangoli storti, facce al rovescio o pesi sbagliati; i sei movimenti ci sono e i tre che si ripetono (fermo, corsa, sella) si chiudono senza scatto; piedi mai sotto terra; due sfornate danno file identici; nessun errore di shader con lo schermo finto.

## Cambiato dopo il primo giudizio di Davide (2026-12-26)
"Ancora molto cartoonoso", i capelli non piacciono, "l'elemento 3d cupo del gioco". Vale al posto di quanto scritto sopra su aspetto e luce: stoffa quasi nera, sporca e strappata; viso scavato; un solo colore, la sciarpa ocra spenta; ombra morbida e luce fredda sul bordo, niente contorno. Tre aspetti da cui sceglierne uno: cappuccio, cappello, capo scoperto.

## T2, nella partita (2026-12-26, "Sì, una per classe")
Davide tiene tutte e tre le teste, una per classe: Cacciatore cappello, Specialista capo scoperto, Stratega cappuccio (abbinamenti proposti da Claude). Il corpo è lo stesso. Se per la storia siano tre persone o una sola vestita in tre modi è ancora da decidere.
La luce ai piedi è la lanterna (Davide, 2026-12-26: "Tieni la lanterna"; scartati niente e il disco dei mostri).
Scelte di Claude, da giudicare giocando: il gesto dell'ordine a ogni mossa della raffica e all'All-Out; in sella è grande il 70%; il cerchio dello slancio è più largo, perché non gli passi sul petto.

## T3, nel duello (2026-12-26, "Unisci e fai il duello")
Scelto il modello stesso, non disegni ricavati da lui: da vicino il tessuto a pixel ha la stessa grana dei mostri. Testa della classe, luce della luna dietro il boss sul bordo, ritratto nelle caselle e nell'allarme. I movimenti sono i sei di sempre.
Scelte di Claude, da giudicare giocando: si piega anche quando il boss ruggisce; vinto, indica il boss sparito; il ritratto ha un bordo chiaro perché lo scuro non si perda.
