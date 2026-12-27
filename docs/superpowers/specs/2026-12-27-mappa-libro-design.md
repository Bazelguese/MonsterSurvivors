# La mappa è un libro

*2026-12-27. Proposta di Claude, approvata da Davide lo stesso giorno guardando il bozzetto ("Incredibile, bellissimo, BRAVO!"). Fatti L1 (giudizio: "Va bene, fai L2"), L2 ("Va bene, fai L3") e L3, che aspetta il suo giudizio. Bozzetto: `docs/bozze/interfaccia/14_mappa_libro.jpg`, fatto con le costruzioni e il domatore veri del gioco; numeri e testi scritti lì sono inventati.*

## Cosa ha chiesto Davide

- La mappa è un libro low poly che il personaggio apre; la telecamera si avvicina e prende la posizione di oggi.
- Il mouse ci passa sopra e la mano del giocatore lo segue.
- Un clic su una posizione la traccia, e compare il segnalino in minimappa.
- La mappa stessa migliore e credibile, low poly con pop-up. "La schermata quadrata giallastra è brutta": è il quarto che cambia ("Ginestra in fiore"), oggi un rettangolo trasparente.

## Come diventa

- **Aprire.** M (o "Mappa" dalla pausa): stacco sul domatore, vestito com'è in partita, che apre il libro; la telecamera gli passa sopra la spalla e scende sulla pagina mentre i pop-up si alzano. Circa un secondo; un tasto o un clic la salta. Esc chiude il libro, più in fretta. Il gioco è fermo, come oggi.
- **La pagina.** Terra dipinta coi rilievi e i sentieri veri, piegata a faccette come carta. Gli otto luoghi sono le costruzioni vere del gioco in piccolo, in piedi su un cartoncino: viola coi nemici di carta dagli occhi rossi, verde se libero, grigio se non ha esercito. Il domatore è un omino di carta. I nomi sono cartellini incollati.
- **Niente rettangoli e macchie trasparenti.** Il quarto che cambia si vede da cosa c'è sopra: cespugli di ginestra, fiamme di carta, pozze d'acqua, spine con gli occhi; se lo si guarda, crescono. Il temporale è una nuvola di carta appesa coi fulmini.
- **La mano.** L'indice è il puntatore, col guanto e la manica di quello che indossa. Niente braccio: il cursore è solo la mano col guanto che indossa, su tutto lo schermo, e la sinistra vera del domatore resta sotto il libro per tutta l'apertura (Davide, 2026-12-27, dopo aver visto due versioni col braccio). Coi tasti (WASD) la mano va da un luogo all'altro.
- **Il segno.** Clic (o Invio) su un luogo, un evento, un'attività o un punto qualunque: una bandierina e un filo ocra lungo i sentieri. Uno alla volta; clic di nuovo lo toglie. In partita: bandierina sul radar, sul bordo se è lontana, e una freccia ocra a terra davanti al domatore. Sparisce arrivando.
- **La colonna di destra resta**, con tutte le informazioni di oggi.

## Come si costruisce

Un forno nuovo (`tools/book_model.py`) fa libro, pagina, miniature e mani; le costruzioni si prendono dalla brughiera vera, come già si fa per le foto. Il libro sta in un mondo 3D suo, come il bivacco, con luce e ombre sue: mentre è aperto la partita non si disegna. `ZonesMapState`, `ZonesMapFacts`, `ZonesMapPage` restano; cambia chi disegna (`ZonesMapBoard`).

Scartati: tenere le foto di oggi e metterci sotto un libro (resta piatto, e con la telecamera che si muove si vede); aprire il libro nel mondo della partita (in sella, in mezzo all'orda o con una roccia davanti non si vedrebbe).

## Passi, uno alla volta

- **L1, il libro e la pagina**: tutto quello che la mappa dice oggi, sul libro, visto da fermo.
- **L2, l'apertura e la mano.**
- **L3, il segno**: clic, filo, radar, freccia in partita. Fatto il 2026-12-27.

## L3, scelte di Claude da confermare

Il filo gira al largo dalle roccaforti nemiche se la strada non si allunga troppo, e taglia nell'erba quando un sentiero farebbe fare il giro. Il segno segue ciò che si muove (élite, colonne, eventi, temporale) e sparisce anche se quella cosa finisce prima di arrivarci. Un filo chiaro, per non confonderlo con le strade libere, che sono di stoffa ocra. I nomi si spostano per non coprire la bandierina.

## Scelte di Claude, da confermare

La freccia a terra in partita (ha chiesto solo il segnalino in minimappa); un segno alla volta; il filo che segue i sentieri; l'apertura che si può saltare; il libro nel suo mondo buio e non sullo sfondo della partita.
