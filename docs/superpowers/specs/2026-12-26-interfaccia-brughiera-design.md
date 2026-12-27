# L'interfaccia unica, a partire dalla brughiera

*2026-12-26. Approccio e progetto approvati da Davide ("Procedi col tuo progetto"). Giudizio di Davide sui primi bozzetti, lo stesso giorno: il layout in partita (1 e 2) "va bene"; i menu "sono orrendi, non devono essere uguali e devono [avere] uno stile migliore". I menu sono quindi stati ridisegnati da capo (bozzetti 3-8, `docs/bozze/interfaccia/`). Suo giudizio sui menu nuovi, sempre il 2026-12-26: "Ma sono incredibili, bravissimo": approvati, si parte da I1.*

## Perché

Davide: la brughiera "probabilmente diventerà lo standard dei menù in game e dell'interfaccia di gioco principale", e vuole "migliorarla al massimo". Quello che si fa qui è quindi il modello per il resto del gioco.

Cosa non va oggi (visto nelle foto del gioco):

- In alto al centro si accumulano fino a sette righe: classe, All-Out, comandi della telecamera, fascia del luogo, nome ripetuto, nemici e premio, frase del luogo. Coprono anche gli occhi del gigante. Ogni sistema scrive per conto suo, e un annuncio nuovo cancella quello di prima.
- La mappa (M) è un riquadro con nomi che si coprono a vicenda, e non ferma il gioco.
- Non c'è un menu di pausa né le opzioni. R e C buttano via la partita senza chiedere.
- La prima schermata mostra tutto insieme, coi comandi delle prove accanto al titolo.

## Cosa si vuole

1. **In partita ogni zona dello schermo ha un solo compito.**
2. **Un menu di pausa** con quattro pagine: Mappa, Squadra, Cimeli, Opzioni.
3. **Una mappa che si legge**: nessun nome ne copre un altro; di fianco si legge il luogo guardato.
4. **Una prima schermata a passi**, con le prove in un angolo.

**Non si tocca:** striscia dei mostri, spicchi, radar, lista del Focus, schermate di scelta (carte, patto, evoluzione, cimelio), duello. Nessuna regola del gioco cambia. Nessuna informazione che c'è oggi va persa: se lascia lo schermo, sta nel menu.

**Sarebbe un fallimento** se per sapere una cosa urgente bisognasse aprire il menu, o se la pausa interrompesse una raffica a metà lasciando la telecamera bloccata.

## Approcci

*Riguardano la partita. Per i menu l'approccio A è stato bocciato da Davide: vale il paragrafo "Lo stile dei menu".*

- **A. Lo stile Manifesto portato dove manca (scelto per la partita).** Poster, fasce e caselle ci sono già e a Davide piacciono: si riusano, e in partita si mette ordine. Limite: gli stessi pezzi vanno resi adatti a pagine da leggere, non solo da scegliere.
- **B. Ritocchi sul posto:** spostare le scritte che si coprono. Più svelto, ma ogni sistema continuerebbe a scrivere per conto suo e al prossimo evento si ricomincerebbe; e resterebbe senza menu.
- **C. Stile nuovo per tutto.** Butterebbe via un lavoro appena approvato, e le schermate di scelta andrebbero rifatte.

## Come si vede

### In partita (bozzetti 1 e 2)

| Zona | Compito |
| --- | --- |
| Alto a sinistra | Radar, com'è. Sotto, le condizioni che durano: temporale, quarto, branco con te |
| Alto al centro | **Una cosa sola**: dove sei o contro chi. Nome, numero, barra |
| Sotto, una riga | Il suggerimento del luogo, le prime volte e per pochi secondi |
| Alto a destra | L'orologio. Sotto, gli **avvisi**: al massimo due insieme, gli altri in fila |
| Basso a destra | **All-Out** sopra lo spicchio: si riempie, e pieno diventa oro. Q |
| Basso al centro | La striscia. Sopra, un tasto alla volta (E, 1-3) quando serve |
| Basso a sinistra | La riserva, com'è |

*Scelte di Claude:*

- In alto al centro vince la cosa più urgente: gigante, evento in cui sei, élite o guardiano, roccaforte, attività, tana. Quando la più urgente finisce torna quella sotto.
- Un evento lontano sta fra gli avvisi, coi suoi secondi; quando ci arrivi passa al centro.
- Un avviso resta circa quattro secondi; quelli col conto alla rovescia restano finché serve. Un pericolo ("Esci dal cerchio!") salta la fila.
- La fila degli avvisi aspetta durante Focus e raffica, come già fanno oggi.
- L'All-Out è una targhetta e non un terzo arco nello spicchio: lo spicchio è già pieno di numeri, e "pronto" deve vedersi con la coda dell'occhio.
- Il nome della classe lascia lo schermo: sta nella pausa.
- I comandi della telecamera si vedono solo all'inizio della partita, e in Opzioni.

### Lo stile dei menu (bozzetti 3-8, proposta di Claude)

**Ogni menu è un posto del gioco, non una pagina di riquadri.** Niente poster, fasce o caselle: la scena riempie lo schermo e il testo ci sta accanto, senza bordi. Ognuno ha la sua composizione e il suo colore, così si capisce dove si è prima di leggere.

| Menu | Il posto | Colore |
| --- | --- | --- |
| **Pausa** | Il domatore da vicino; la sua sciarpa si apre in strisce e ogni striscia è una voce. Quella scelta viene avanti e si accende. Dietro, la partita ferma | Ocra sul buio |
| **Opzioni** | Le stesse strisce, viste di lato: un valore è **quanta stoffa è tinta** | Ocra e stoffa grezza |
| **Mappa** | Un plastico della brughiera vera, visto di sbieco: i luoghi sono miniature con la loro zolla di terra | Muschio e pietra |
| **Squadra** | Il bivacco: chi è in campo sta attorno al fuoco, chi è in riserva fuori dalla luce. Chi guardi viene davanti | Viola e arancio del fuoco |
| **Cimeli** | Un ramo davanti alla luna: ogni cimelio pende da un filo. Un filo vuoto è un cimelio che manca | Osso e blu notte |
| **Prima schermata** | Gli otto mostri in fila al tramonto, in ombra; quello guardato fa un passo avanti ed entra in luce | Rosso |

**Cosa li tiene insieme:** la sciarpa e i caratteri. La stoffa ocra segna sempre e solo dove sei: la striscia accesa nella pausa, il tratto sotto il nome, l'anello attorno al luogo, il filo del cimelio, le strade libere. I nomi sono in un gotico (Grenze Gotisch, licenza libera OFL), numeri e frasi in Rajdhani, che c'è già.

**È fatto di cose che il gioco ha:** domatore, cimeli, luoghi e terra della brughiera, radura del duello, sprite. I bozzetti sono immagini vere uscite da Godot; di nuovo ci sono la stoffa, il falò, le zolle e il ramo.

### Pausa e opzioni (bozzetti 3 e 4)

- **Esc** apre la pausa e la chiude; **M** apre direttamente la Mappa. W e S scelgono, Invio apre, Esc torna indietro; il mouse funziona ovunque.
- Voci: Riprendi, Mappa, Squadra, Cimeli, Opzioni, Esci. *Scelta di Claude:* dentro Esci ci sono Ricomincia, Cambia squadra ed Esci dal gioco, ognuna con conferma.
- Il gioco si ferma davvero, orologio compreso. *Conseguenza da sapere:* oggi con la mappa aperta l'orda continua a muoversi; dopo, guardare la mappa non costa più niente.
- Non si apre durante raffica, presentazione, All-Out o un'altra schermata. Nel Focus Esc continua a fare quello che fa oggi.
- **Opzioni:** Musica, Effetti, Tremolio, Schermo intero, velocità dello sguardo (la telecamera), sguardo che gira sempre o solo col tasto destro. A e D cambiano il valore, R rimette tutto com'era. **Restano salvate** da una partita all'altra.
- R e C in partita chiedono anche loro conferma. *Scelta di Claude:* a partita finita no, perché non c'è niente da perdere.

### Mappa (bozzetto 5)

- Un luogo nemico ha gli occhi rossi sulla zolla; uno libero è verde e senza occhi. Le strade libere sono il filo ocra. Il domatore è dove sei.
- Di fianco, il luogo guardato: elemento, nemici, premio (e se è preso), ostacolo e **chi della tua squadra lo apre**, la sua particolarità, l'altare se c'è. Sotto, cosa resta in giro, con gli stessi segni che si vedono sulla mappa.
- Si guardano allo stesso modo tana (cosa si sa del boss, cosa manca per aprirla), evento, attività, temporale, quarto, colonne in marcia e fuggiaschi (Tab).
- I nomi si spostano da soli per non coprirsi. Lo controlla una prova, su molti codici di partita.
- All'apertura è guardato il luogo più vicino a te.

### Squadra e Cimeli (bozzetti 6 e 7)

- **Squadra:** nome, elemento, livello, vita; le mosse coi numeri e il carattere; la passiva; l'obiettivo della prossima mossa. Da un mostro a sei: deve reggere il bivacco pieno. Tab in partita resta.
- **Cimeli:** le due frasi, partita e duello. Uno rubato ha il filo tagliato ed è grigio. Un altare che aspetta si legge in basso.

### Prima schermata (bozzetto 8)

- Tre passi: chi viene con te, la sua passiva e le mosse, la tua classe. Invio va avanti, Esc indietro. Per la classe la scena è la stessa, col domatore al posto dei mostri.
- Le prove (arena, canyon, vetrina, duello) si aprono con P. I tasti V, N, M e B continuano a funzionare anche senza aprirle.
- *Scelta di Claude:* chi rifà una partita ritrova scelte e passo già pronti, quindi con tre Invio parte.
- La schermata a squadra intera (arena, canyon) prende gli stessi passi, col primo ripetuto fino a riempire la squadra.

## Come è fatto

- **Un posto solo per ogni zona.** Oggi HUD, eventi, attività, ostacoli e gigante disegnano ognuno la sua fascia. Nascono due pezzi, uno per la zona in alto al centro e uno per gli avvisi: i sistemi mandano loro cosa dire, con un segnale, e decidono loro cosa si vede e quando. Chi in futuro aggiunge un evento non sceglie più un posto sullo schermo.
- Ogni menu è una scena sua con la sua telecamera, e disegna solo mentre è aperto. La stoffa è un pezzo comune: una striscia con le pieghe, il testo scritto dentro e quanta è tinta (provata in `docs/bozze/interfaccia/sorgenti/stage.gd`).
- La pausa passa dal sistema Tempo, come le altre schermate che fermano il gioco.
- Misure, tempi e colori in file `.tres`. Le opzioni salvate in `user://`.
- Menu e zone vanno nella scena base dove servono anche all'arena; la Mappa e i Cimeli solo nella brughiera (`tools/moor_scene.py`).
- Le prove della brughiera leggono le scritte da funzioni (`news()`, `hint()`, `lines()`, `line()`…): restano, così si vede subito se un'informazione è andata persa.

## I passi

Uno alla volta; dopo ognuno Davide prova e dà il suo giudizio.

| Passo | Cosa | Perché in quest'ordine |
| --- | --- | --- |
| **I1** | In partita: centro, avvisi, All-Out, suggerimenti | È quello che si guarda sempre |
| **I2** | Pausa con Opzioni, conferma di R e C, impostazioni salvate | Fa nascere il menu con la pagina più semplice |
| **I3** | Mappa | La più ricca, sulla pausa già provata |
| **I4** | Squadra | |
| **I5** | Cimeli | |
| **I6** | Prima schermata | |
| **I7** | Prova generale: partite automatiche, foto di ogni momento, arena e canyon | |

## Da tenere d'occhio

- Altre sessioni lavorano a equipaggiamento del domatore, boss in 3D, mostri con lo scheletro e canyon: la pagina Squadra dovrà poter accogliere l'equipaggiamento, se entrerà.
- La telecamera della brughiera ora si inclina da 20 a 70 gradi: le foto di controllo vanno fatte anche ai due estremi.
- Le schermate di scelta (carte, evoluzione, patto, cimelio, mossa nuova) restano nello stile Manifesto: se i menu piacciono, è Davide a decidere se avvicinarle.
- Il carattere gotico va guardato sulle parole lunghe e a misura piccola: serve solo ai nomi, mai alle frasi.
- Fps dei menu sul PC di Davide: Claude non può misurarli.
- I numeri nei bozzetti (danni, nemici, livelli) sono di esempio.
