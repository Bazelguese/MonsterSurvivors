# L'interfaccia unica, a partire dalla brughiera

*2026-12-26. Approccio e progetto approvati da Davide ("Procedi col tuo progetto"). I bozzetti (`docs/bozze/interfaccia/`) e il piano a passi aspettano il suo ok: prima di quello non si costruisce niente.*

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
3. **Una mappa che si legge**: nessun nome ne copre un altro; il poster racconta il luogo guardato.
4. **Una prima schermata a passi**, con le prove in un angolo.

**Non si tocca:** striscia dei mostri, spicchi, radar, lista del Focus, schermate di scelta (carte, patto, evoluzione, cimelio), duello. Nessuna regola del gioco cambia. Nessuna informazione che c'è oggi va persa: se lascia lo schermo, sta nel menu.

**Sarebbe un fallimento** se per sapere una cosa urgente bisognasse aprire il menu, o se la pausa interrompesse una raffica a metà lasciando la telecamera bloccata.

## Approcci

- **A. Lo stile Manifesto portato dove manca (scelto).** Poster, fasce e caselle ci sono già e a Davide piacciono: si riusano, e in partita si mette ordine. Limite: gli stessi pezzi vanno resi adatti a pagine da leggere, non solo da scegliere.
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

### Menu di pausa (bozzetti 3-6)

- **Esc** apre la pausa e la chiude; **M** apre direttamente la Mappa e la chiude. Q ed E cambiano pagina, A e D la cosa guardata; il mouse funziona ovunque.
- Il gioco si ferma davvero, orologio compreso. *Conseguenza da sapere:* oggi con la mappa aperta l'orda continua a muoversi; dopo, guardare la mappa non costa più niente.
- Non si apre durante raffica, presentazione, All-Out o un'altra schermata. Nel Focus Esc continua a fare quello che fa oggi.
- **Mappa:** il paragrafo sotto.
- **Squadra:** poster del mostro guardato; le sue mosse come fasce, coi numeri; l'obiettivo della prossima mossa; in basso campo e riserva. Tab in partita resta.
- **Cimeli:** poster col modello che gira e le due frasi (partita e duello); quelli rubati in grigio; gli altari che aspettano.
- **Opzioni:** Musica, Effetti, Schermo intero, velocità della telecamera, telecamera che gira sempre o solo col tasto destro, tremolio. **Restano salvate** da una partita all'altra. Sotto: Ricomincia, Cambia squadra, Esci dal gioco, tutti e tre con conferma.
- R e C chiedono anche loro conferma, con lo stesso riquadro. *Scelta di Claude:* a partita finita no, perché non c'è niente da perdere.

### Mappa (bozzetto 3)

- Sulla mappa: luoghi col numero dentro e il nome fuori, tana, evento, attività come simboli, tu. **Il testo lungo sta tutto nel poster.**
- Il poster dice del luogo guardato: elemento, nemici, premio (e se è preso), ostacolo e **chi della tua squadra lo rompe**, la sua particolarità, l'altare se c'è.
- Si guardano allo stesso modo anche tana (cosa si sa del boss, cosa manca per aprirla), evento, attività, temporale e quarto.
- I nomi si spostano da soli per non coprirsi. Lo controlla una prova, su molti codici di partita.
- All'apertura è guardato il luogo più vicino a te.

### Prima schermata (bozzetto 7)

- Tre passi: Mostro, Passiva e mosse, Classe. Invio va avanti, Esc indietro.
- Le prove (arena, canyon, vetrina, duello) in un riquadro che si apre con P. I tasti V, N, M e B continuano a funzionare anche senza aprirlo.
- *Scelta di Claude:* chi rifà una partita ritrova scelte e passo già pronti, quindi con tre Invio parte.
- La schermata a squadra intera (arena, canyon) prende gli stessi passi, col primo ripetuto fino a riempire la squadra.

## Come è fatto

- **Un posto solo per ogni zona.** Oggi HUD, eventi, attività, ostacoli e gigante disegnano ognuno la sua fascia. Nascono due pezzi, uno per la zona in alto al centro e uno per gli avvisi: i sistemi mandano loro cosa dire, con un segnale, e decidono loro cosa si vede e quando. Chi in futuro aggiunge un evento non sceglie più un posto sullo schermo.
- Il menu è una scena sua; ogni pagina è un file. Riusa `ChoicePoster`, `ChoiceRibbon`, `ChoiceTile`, `ChoiceButton`, `ChoiceMini`.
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
| **I3** | Mappa | La pagina più ricca, sul menu già provato |
| **I4** | Squadra e Cimeli | |
| **I5** | Prima schermata | |
| **I6** | Prova generale: partite automatiche, foto di ogni momento, arena e canyon | |

## Da tenere d'occhio

- Altre sessioni lavorano a equipaggiamento del domatore, boss in 3D, mostri con lo scheletro e canyon: la pagina Squadra dovrà poter accogliere l'equipaggiamento, se entrerà.
- La telecamera della brughiera ora si inclina da 20 a 70 gradi: le foto di controllo vanno fatte anche ai due estremi.
- I numeri nei bozzetti (danni, nemici, livelli) sono di esempio.
