# "Con chi parti?": lo schedario

**Stato:** costruito nel gioco il 2027-01-01 ("Sì, costruiscila"); giudizio di Davide, 2027-01-02: "Mi piace, i puntini devono stare dietro i mostri e non avanti" (corretto lo stesso giorno).

## Cosa ha chiesto
"Credo servirebbe un menù diverso rispetto alla scelta nell'habitat, qualcosa di più tecnico" (Davide). Fra tre
bozzetti (`docs/bozze/interfaccia/26_scelta_tecnica/`) ha scelto **"A"**, lo schedario. Il confronto fianco a fianco
(B) e la strada dell'evoluzione (C) **restano fuori** finché non li chiede: lettura di Claude della sua risposta.

## Perché cambia la schermata di oggi
Il tramonto è uno sfondo finto; la fila era pensata per 8 mostri e adesso sono 40; per leggere passive e mosse
bisogna entrare in un altro passo, quindi due mostri non si confrontano mai.

## Com'è fatta
**Una ripresa sola nella via delle botteghe** (`HubYard.STREET`): la telecamera arriva dal fondo e si ferma alla bottega
con l'insegna della zampa, quella con lo schedario; preso il mostro, prosegue fino alla sartoria dove c'è il domatore.
Lì si sceglie la classe, e con G si apre il guardaroba, che è già in quel posto: nessuno stacco.

**Prima pagina, tutto insieme** (i passi "chi" e "mosse" di oggi diventano uno):
- a sinistra i 40, incastrati, **una fila per elemento**; chi ha due elementi ha lo spigolo dell'altro colore;
- al centro il mostro dentro al disegno delle sue dieci statistiche, che si deforma passando da uno all'altro;
  le tre più alte sono in giallo;
- a destra chi è: elemento, ruolo, come combatte, cosa batte e cosa teme, indole, dove sta, cosa rompe sulla mappa;
- in basso le passive e la tabella delle mosse, firma compresa; di quella guardata (Spazio le passa una per una, o il
  mouse) si legge a destra cosa fa.

**Tab: "Chi ha più…"** Gira fra le statistiche: sui rombi compare il numero, gli otto più alti restano accesi e gli
altri si spengono. Nel bozzetto c'era "in fila per danno, vita…": riordinare 40 facce a ogni tasto fa perdere il posto
a tutti, così invece ognuno resta dov'è (proposta di Claude).

**Seconda pagina, "Come combatti?"**: le tre classi, quella guardata aperta (quanti in campo, nell'orda, nel duello,
carica, All-Out); il domatore cambia vestito davanti a te, col mostro scelto accanto.

## Tasti
W A S D guarda; Q E R F T Y le mosse; **1 e 2 la passiva** (oggi 1-8 sono i primi otto mostri, che su 40 non serve
più); J l'elemento di Assalto e Stuzzica per chi ne ha due; Tab chi ha più; Spazio legge le mosse; Invio prende e poi parte (due Invio in tutto); Esc indietro;
Z X C la classe; G i vestiti; P le prove. Il mouse guarda, il clic prende.

## Cosa non cambia
Regole, memoria dell'ultima scelta e segnali di `SquadSelect` e `ZonesSquadSelect`. La prima volta la telecamera arriva
dal fondo della via, le altre parte già alla bottega; un tasto la fa arrivare subito.

## Casi da reggere
- **Arena e canyon**, squadra intera: i presi hanno il loro numero sul rombo, e in alto si legge quanti sono ("3 di 4").
- **La prova da soli**: chi non si ha è una sagoma nera, e di lui si legge solo l'elemento.
- Nomi, ruoli e mosse più lunghi fra tutti i 40; chi ha quattro mosse e chi sei; oggi un elemento ne ha al più
  sei; da sette in su i rombi si stringono da soli (arriveranno le 14 linee già disegnate).
- Testi mai sotto i 24 punti.

## Passi
1. La prima pagina nella brughiera, con la telecamera e la prova (`test_squad_screen` rifatta: ogni mostro, mossa e
   passiva si legge, ci sta e non si copre).
2. La classe nella sartoria e il passaggio al guardaroba.
3. Arena e canyon, la prova da soli, tutte le prove che passano da questa schermata, filmato, documenti.
