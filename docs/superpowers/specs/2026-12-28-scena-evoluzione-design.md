# La scena dell'evoluzione

*2026-12-28. Chiesta da Davide: "Vorrei aggiungere una sequenza animata per quando i mostri si evolvono". Dove si svolge l'ha scelto lui: **"Sul campo, scrivi il progetto"** (scartato: un luogo buio a parte). Il resto è la proposta di Claude che ha visto prima di rispondere, più le scelte segnate "di Claude" qui sotto. **Approvato da Davide il 2026-12-28 ("Approvo"). EV1, il furetto, è costruito e approvato lo stesso giorno ("Scena ok, fai EV2"). Visto EV2 (pietra, felce e piastre in 3D), ha cambiato idea: "non voglio più un effetto 3d così ma vorrei che fosse una cosa più alla pokemon, ovvero la luce, magari qualche effetto particolare generico ma non andrei con la differenza di tipo, deve essere un momento gioioso, di speranza". Gli involucri degli elementi sono stati tolti (sono nella storia del ramo, commit 56396ce8) e questo documento descrive la luce, approvata da lui lo stesso giorno ("Sì, va bene così").***

## Perché
L'evoluzione è il momento più importante per un mostro e oggi passa in un lampo: il gioco si ferma, si apre la schermata delle strade col mostro nuovo già sul poster, e sul campo il corpo cambia di colpo. (Il perché è una lettura di Claude, non corretta da Davide.)

Riuscita vuol dire: è un momento gioioso, di speranza (Davide); si riconosce chi sta cambiando e in cosa; all'ottava volta nella stessa partita non dà fastidio.

## Cosa si vede
Il gioco è fermo per tutta la scena. Tempi in secondi, segnaposto:

| Momento | Stadio 2 | Stadio 3 | Cosa succede |
| --- | --- | --- | --- |
| Discesa | 0,6 | 0,8 | L'interfaccia svanisce, il campo si scurisce, la telecamera scende vicino al mostro, dall'angolo in cui si stava guardando. Dal prato salgono le prime scintille |
| La luce sale | 0,9 | 1,2 | Le scintille gli girano attorno fino al cuore; da lì la luce lo riempie, e lui si solleva appena da terra |
| Cambia | 1,4 | 2,1 | È solo una sagoma di luce: quella di prima e quella nuova si danno il cambio, sempre più in fretta, crescendo insieme. A ogni cambio una nota, sempre più alta |
| Si apre | 0,5 | 0,6 | Raggi come un'alba dietro di lui, un cerchio di luce corre sul terreno, e tornano i colori partendo dal cuore. Il mondo attorno si schiarisce |
| Eccolo | 1,1 | 1,2 | Dove è passato il cerchio sbocciano fiori di luce, scendono petali; lui esulta e i compagni con lui |
| Nome | 1,0 | 1,2 | Il nome nuovo, grande. Poi si apre la scelta della strada, come adesso |
| **In tutto** | **5,5** | **7,1** | |

Mentre la schermata è aperta la telecamera torna al suo posto dietro al velo. Così, confermata la strada, si gioca subito.

**Per saltarla:** Invio o un clic, da un terzo di secondo in poi. Si arriva dritti alla schermata, e quel tasto non sceglie niente. Non vale "un tasto qualunque": chi sta camminando ha già WASD premuti e la salterebbe senza volerlo.

## La luce
- **La stessa per tutti e otto**, senza differenze fra gli elementi (deciso da Davide): crema, oro e ambra. Niente rosa o viola, che qui sono la Corruzione.
- **Scelte di Claude, da giudicare guardando:** i fiori che sbocciano attorno, i raggi verso l'alto come un'alba, il mondo che si schiarisce, i compagni che esultano, le note che salgono.
- **La sagoma si deve sempre leggere:** l'alone attorno resta basso finché cambia, la luce forte arriva solo quando si apre. Niente lampo a tutto schermo.
- Un corpo di luce non fa ombra: l'ombra se ne va mentre si riempie e torna coi colori.

## Attorno al mostro
- **Orda:** resta ferma dov'è, scura; gli occhi rossi restano accesi. Chi sta fra la telecamera e il mostro, o finirebbe in primo piano, sfuma. Nessun nemico viene spostato o tolto.
- **Compagni:** scuriti anche loro, si voltano verso chi evolve; chi gli sta addosso si fa da parte. Quando la luce si apre tornano nei loro colori ed esultano. Il domatore guarda.
- **In sella (brughiera):** se evolve il mostro che si sta cavalcando, il domatore per la scena sta in piedi accanto a lui, e alla fine torna in sella (scelta di Claude: se no finirebbe dentro la luce). Lo slancio non si perde.
- **Colline, costruzioni, rocce:** se coprono il mostro la telecamera gira fino al lato libero più vicino. Nel canyon non entra mai nella pietra.
- **Effetti, numeri e colpi in volo** si nascondono per la durata della scena: a gioco fermo resterebbero appesi davanti alla telecamera.
- **Notte, luna rossa, nebbia, temporale:** il mostro si deve vedere bene lo stesso.

## Quando c'è e quando no
- C'è in brughiera, arena, canyon e nella prova da soli, per ogni mostro **in campo e in piedi**.
- **Due mostri insieme:** una scena e la sua scelta, poi l'altra.
- **Salto di due stadi** (patto col Colosso): una scena sola, quella dello stadio 3.
- **La medusa che ricresce** dopo aver salvato il domatore: la scena normale.
- **Chi è in riserva o a terra** quando evolve: solo la schermata, com'è oggi (scelta di Claude: non c'è un corpo in piedi da guardare).
- Nel duello col boss non si evolve, quindi non c'è.

## Suoni
Tutti in Re maggiore, fatti dal forno dei suoni: l'arpa che accompagna la luce, nove note per i cambi, l'accordo pieno quando si apre, tre note per il nome. La musica della partita intanto tace. Il suono d'evoluzione di oggi resta per la schermata senza scena.

## Cosa non cambia
Quando si evolve, le condizioni, le strade, i numeri, la schermata della scelta, la pagina della firma. Il mostro evolve davvero alla conferma, come oggi: la scena si guarda e basta. Fuori dal progetto: un'opzione per spegnerla o accorciarla, la scena delle 28 linee non ancora nel gioco, la medusa che torna polipo.

## Strade considerate
- **Dove:** sul campo (**scelto da Davide**: nessuno stacco dalla battaglia, ma lo sfondo cambia ogni volta e va tolto chi copre) o in un luogo a parte (inquadratura sempre perfetta, ma porta via dalla partita).
- **Chi recita:** il mostro vero della Squadra, o una controfigura con le stesse ossa messa al suo posto. **Scelta di Claude: la controfigura.** Il corpo nuovo si deve vedere prima della conferma, e la Squadra cambia stadio solo dopo; così salto, prove e partita non possono lasciare un mostro a metà.
- **Un video o fotogrammi già pronti:** scartato, non avrebbe lo sfondo della partita.

## Passi
Dopo ognuno un video, e si aspetta il giudizio di Davide.

1. **EV1, il furetto.** Tutta la regia (telecamera, buio, folla, sella, salto, nome, casi particolari). Fatto; il suo fuoco è stato tolto.
2. ~~EV2, i solidi; EV3, i fluidi~~: tolti il 2026-12-28.
3. **La luce, per tutte e otto le linee.** Fatto e approvato il 2026-12-28.
4. **EV4, la prova generale:** partite automatiche intere in arena, canyon e brughiera, e gli fps.

## Per chi costruisce
- **Un sistema nuovo**, `EvolutionScene`, solo segnali, sta fra `EvolutionSystem` ed `EvolutionScreen` in `scenes/main.tscn`: riceve `paths_offered` ed `evolution_offered`, gioca la scena e poi li passa alla schermata. Interruttore `plays`: spento, passa subito tutto. Le prove che parlano d'altro lo spengono (sono circa 25 a usare schermata o segnali dell'evoluzione). La partita automatica la gioca, con un'opzione per saltarla.
- **Il gioco è già fermo** (`_evolving` del Tempo). Scena e controfigura vanno col tempo vero; mai `Engine.time_scale`.
- **Dati:** tempi, inquadrature, colori, forza della luce e suoni in `data/config/evolution_scene.tres`. Il disegno è `EvolutionLight`. Un mostro senza scheletro: solo la schermata.
- **Telecamera:** ci sono già `on_directed` e `on_released` di `CameraRig`, usati dall'ingresso del boss. `on_directed` guarda solo il terreno: nel canyon va aggiunto il pavimento dell'occhio. Un aggancio nuovo va anche in `_happen` di `canyon_checks_view.gd`. Per scegliere il lato libero c'è il conto di `ZonesEntrance._clearest`, da rendere comune.
- **`on_staged_changed`** è già in tutti quelli che disegnano nel mondo, ma collegato solo nella brughiera: qui va collegato in `main.tscn`, controllando che la scena del boss non si pesti con questa. Per il domatore c'è `on_led`, per lo sguardo `look_to`.
- **Interfaccia:** `HudCurtain` ha bisogno di un quarto motivo per nascondere tutto.
- **Buio attorno:** la luce rotonda del filtro HD-2D nel Focus fa quasi quello che serve. Lo sfumare di chi copre è un'aggiunta a `enemy_disc` ed `enemy_shadow`.
- **Movimenti:** nessuno di nuovo. Per esultare, `triumph`; i compagni `joy`.
- **Shader nuovi** in `data/config/shader_warmup.tres`; lo stadio dopo si legge in sottofondo (`prepare_rig`), se no la scena comincia con uno scatto.
- **Prova:** `scenes/tests/test_evolution_scene.tscn`. Le due evoluzioni di ogni linea finiscono nei tempi; il mostro sta tutto nello schermo e niente lo copre; saltata o guardata, tutto resta uguale (posti, vita, tempo, telecamera, sella); i casi di "Quando c'è e quando no"; foto e filmato con lo schermo finto.
