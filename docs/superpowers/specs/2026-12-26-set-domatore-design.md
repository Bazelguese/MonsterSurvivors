# I set del domatore

**Chiesto da Davide il 2026-12-26:** "un sistema di equipaggiamento [...] far sì che l'equipaggiamento possa riflettersi sull'avatar, per esempio un cambio cappello, un cambio guanti o un cambio vestito". E poi: "Non ti preoccupare ora degli effetti, dobbiamo solo fare un sacco di set incredibili bellissimi".

**Stato: approvato da Davide il 2026-12-26 ("Approvo, parti"). V1, V2 e V3 approvati ("Set ok, fai V2", "Set ok, fai V3", "Set ok, fai V4", "Set ok, fai V5"). Fatto V5, approvato il 2026-12-27 ("Va bene"). Piano finito.**

**Il domatore non ha un sesso deciso** `[D]` (2026-12-26: "voglio lasciare il sesso del domatore non deciso, infatti il modello di faccia principale che hai fatto mi piaceva"): dove il viso si vede è quello di sempre, senza barbe né altro che lo decida; anche i nomi dei set nuovi, se si può. Il Re senza regno, che aveva barba e capelli lunghi, è diventato per questo l'Erede senza regno.

`[D]` = deciso da Davide, `[P]` = proposta di Claude.

## Cosa si vuole
- `[D]` Cambiare cappello, guanti e vestito, e vederli addosso al domatore.
- `[D]` Adesso contano solo i set: tanti e bellissimi. Gli effetti dopo.
- `[D]` Una parte dell'equipaggiamento resta fra le partite e si sblocca con le imprese; un'altra si trova in partita e sono oggetti nuovi, a parte dai cimeli.

## Fuori da questo progetto
Effetti, imprese, ritrovamenti in partita, salvataggio. Si progettano quando i set ci sono.

## Regole di stile
- `[D]` Il domatore resta la figura cupa del gioco: niente toni vivi, contorno scuro o occhi grandi.
- `[P]` Ogni set si riconosce **dalla sola sagoma**, anche da lontano in mezzo all'orda: ogni testa ha una forma che nessun'altra ha.
- `[P]` Base quasi nera e sporca, **un solo colore** per set e al massimo un punto che brilla.
- Mai viola (è l'orda), mai rosa acceso (è la Corruzione), occhi mai rossi.
- `[P]` La sciarpa resta sempre, con ogni set: è la firma del domatore. Prende il colore della classe, perché la testa non dirà più quale classe si gioca.
- Niente copiato da personaggi esistenti.

## I set `[P]`
Tre pezzi ciascuno, mescolabili fra loro: con questi dodici più quello di oggi, 13 x 13 x 13 = 2197 aspetti.

| # | Set | Testa | Mani | Vestito | Colore |
|---|---|---|---|---|---|
| 1 | **Corvo** (Aria) | maschera a becco lungo, cappello piatto | guanti con artigli di penna | mantello di piume nere a strati | azzurro cenere |
| 2 | **Palombaro** (Acqua) | elmo tondo d'ottone con gli oblò, luce fioca dentro | guantoni di gomma con gli anelli | tuta cerata pesante, piombi sul petto | verderame |
| 3 | **Cervo** (Natura) | teschio di cervo con le corna | mani fasciate di radici | pelliccia e muschio sulle spalle, orlo di foglie morte | verde muschio |
| 4 | **Fornaciaio** (Fuoco) | stufa di ferro con lo sportello, una fessura che arde e il comignolo spezzato | guanti da forgia fino al gomito, lame di ferro | grembiule spaccato da maniscalco: due lastre sulle cosce, due falde bruciate ai lati, crepe di brace | brace |
| 5 | **Minatore** (Terra) | elmetto ammaccato con la lampada accesa, fazzoletto sul viso | nocche di pietra | giacca corta, corda a tracolla, picchetti, piccone sulla schiena | ocra |
| 6 | **Tempestaio** (Fulmine) | cappuccio a punta con la grata di rame e il parafulmine: asta e due anelli attorno a una scintilla | guanti con bobine | impermeabile da cavallo, aperto davanti, con fili di rame cuciti | giallo spento |
| 7 | **Ferrovecchio** (Metallo) | elmo da torneo a bocca di rana, col moncone del cimiero e un filo di luce nella fessura | guanti d'arme a clessidra, gomitiere a punta | piastre di armature diverse legate con la corda sopra il cappotto a brandelli, spallaccio grande a sinistra, spade spezzate nella schiena | ruggine |
| 8 | **Risanato** (Corruzione) | mezza maschera bianca, le schegge ferme a mezz'aria, dietro c'è solo buio | bende fino alle dita, troppo lunghe | tonaca chiara strappata, allacciata sulla schiena, cuciture ovunque | bianco osso |
| 9 | **Apicoltore** | un alveare di paglia per cappello, la porta accesa e il miele che cola, velo fitto sotto la tesa | guanti di tela lunghi, un favo sul braccio sinistro | camicione gonfio stretto in vita, aperto davanti, affumicatore e telaio alla cintura | miele |
| 10 | **Spaventapasseri** | testa di sacco cucita, un occhio acceso, cilindro nero sfondato da cui scoppia la paglia | guanto da lavoro a sinistra, un rastrello al posto della mano destra | giacca rattoppata, corda in vita, falcetto, sulla schiena il braccio del palo con un corvo posato | paglia |
| 11 | **Campanaro** | una campana crepata al posto della testa, luce nella crepa, ceppo e mezza ruota in cima | corda avvolta agli avambracci, bracciali di campanelle | mantella e tonaca a campana, campane all'orlo, il batacchio al fianco | bronzo |
| 12 | **Erede senza regno** | il viso di sempre, corona spezzata e storta con una pietra sola, velo da lutto | guanto d'oro a sinistra, mano nuda e pizzo a destra | manto ricamato consumato, collo di pelliccia, fodero vuoto, stendardo strappato sulla schiena | oro vecchio |

I primi otto seguono gli elementi del gioco, gli ultimi quattro sono personaggi della brughiera. Nomi segnaposto.

## Come si costruisce
1. **Corpo diviso in pezzi sullo stesso scheletro. Scelto.** Corpo, testa, mani e vestito sono modelli separati che si muovono con le stesse ossa. Ogni pezzo nuovo va con tutti gli altri e con tutte le animazioni.
2. Un modello intero per ogni combinazione: sarebbero più di duemila file.
3. Solo colori e tessuti diversi sul corpo di oggi: veloce, ma le sagome resterebbero tutte uguali, e il punto sono proprio quelle.

A chi costruisce:
- Il forno (`tools/tamer_model.py`) scrive un file per pezzo; un set è un file di dati, un pezzo nuovo non chiede codice nel gioco.
- Un vestito ha forma sua ma usa le stesse 32 ossa del cappotto, così gambe, vento e peso funzionano già. Uno corto usa solo le file in alto.
- Corna, becco, asta e campane sono rigidi, attaccati alla testa o all'orlo.
- Il ritratto di caselle e allarme nasce dai pezzi indossati, non da un'immagine fissa per classe.
- Quello che oggi veste la classe diventa il suo set di partenza: chi non cambia niente vede il gioco di adesso.

## Passi (dopo ognuno video e giudizio di Davide)
- **V1. Il camerino e i primi tre set:** Corvo, Palombaro, Cervo, cioè tre sagome lontanissime fra loro. Una scena di prova dove si cambia ogni pezzo con un tasto, si gira attorno al domatore e lo si vede fermo, in corsa, mentre ordina e in mezzo all'orda.
- **V2.** Fornaciaio, Minatore, Tempestaio.
- **V3.** Ferrovecchio, Risanato, Apicoltore.
- **V4.** Spaventapasseri, Campanaro, Erede senza regno.
- **V5.** I set nel gioco vero: si scelgono prima di partire, si vedono nella brughiera e nel duello.
  Fatto così: nella scelta della squadra il **Guardaroba** (tasto G), dove si mette un set intero o si mescolano testa,
  mani e vestito. Finché ci sono solo le forme sono tutti disponibili, e la scelta si ricorda finché il gioco è aperto:
  imprese, ritrovamenti e salvataggio non sono ancora progettati.

## Controlli
Per ogni pezzo: niente gambe che bucano il vestito e niente braccia nella sciarpa in tutti i movimenti; ogni testa e ogni paio di guanti con ogni vestito, senza buchi al collo e ai polsi; sagome tutte diverse alla distanza della partita; dodici nemici attorno e si trova ancora; fps misurati.
