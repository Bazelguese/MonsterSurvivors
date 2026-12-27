# Canyon, passo K4a — le scelte fatte da Claude durante il lavoro

*2026-12-26. Il passo K4a (i nemici e gli ostacoli) è stato costruito da più agenti, ognuno con il suo revisore, coordinati da Claude. Qui ci sono le decisioni prese al posto di Davide per non fermare il lavoro, le misure e i punti aperti. Per il piano vedi `docs/superpowers/plans/2026-12-25-canyon-k4a-orda-ostacoli.md`, per il racconto il diario (`docs/DIARIO.md`, voce "Canyon, K4a"). In fondo c'è come provarla.*

Per ogni scelta: cosa ho deciso, e cosa costa se ho sbagliato. **[TUA]** vuol dire che tocca come si gioca o cosa si vede.

## Cose che decidi tu

**Da te servono soprattutto tre cose:** gli fps col canyon pieno di nemici, se la pressione vicino al torrente ti basta (punto 1), e se il giro dei nemici ti sembra naturale o troppo squadrato (punto 3).

1. **Vicino al torrente la partita è più calma che sulle colline.** Col torrente alle spalle i nemici arrivano da meno parti, e quelli dell'altra riva devono fare il giro. In tre partite di cinque minuti, col domatore fermo contro l'acqua lontano dai guadi, a schermo c'erano in media 9 nemici contro i 13 delle colline: due terzi. Altrove è quasi uguale: camminando l'81%, alla partenza il 94%, contro il bordo e accanto ai guadi fra il 91% e il 114%. La regola delle nascite l'hai approvata tu (al più una volta e mezza la strada dritta) e non l'ho toccata.
   *Se è troppo calmo:* si può allungare il giro permesso, o far nascere più nemici quando sei contro l'acqua. **[TUA]**

2. **Da due lati soli, a volte.** Contro il torrente chi cammina arriva da due lati soltanto in 18 casi su 100 (152 su 840 fra posti e versi della telecamera). Succede solo dove la regola non ne permette di più. Il piano diceva "almeno tre lati": ho fatto vincere la tua regola. Chi fluttua arriva sempre da almeno tre. **[TUA]**

3. **Il giro è un po' squadrato.** Quando girano attorno a qualcosa, i nemici camminano solo in otto direzioni: dritto o a 45 gradi. Visti dall'alto fanno file parallele e angoli netti; appena ti vedono vengono dritti. In mezzo alla mischia si nota poco, con un gruppo che arriva da lontano si nota.
   *Se ti dà fastidio:* si può arrotondare, ma costa calcoli in più a ogni fotogramma. **[TUA]**

4. **Se resti fermo oltre un guado e non cade nessuno, la fila si ferma.** Con 300 nemici che non muoiono, davanti a te si forma un cuneo di circa 190-200 e un centinaio resta in coda dall'altra parte. Non è il guado: anche in campo aperto, in una colonna larga uguale, si fermano in tanti. Se i nemici cadono la fila scorre: nove su dieci passano in poco più di 20 secondi. **[TUA]**

5. **L'élite di metallo non carica se ha meno di una unità di strada.** Prima restava fermo più di un secondo, con a terra un segno che non si leggeva. Ora prova l'altra mossa, oppure cammina per fare il giro. Quindi, se stai fermo subito dietro una roccia o dall'altra parte dell'acqua, aspetta spesso. Appena sopra quella misura la carica parte e il segno è piccolissimo: l'ho visto.
   *È un numero solo:* `min_charge_run`. **[TUA]**

6. **Chi cade sull'acqua va alla riva più vicina, anche se è quella di là.** Se batti l'élite nella metà lontana del torrente, per il patto devi passare dal guado. Dei nemici comuni a riva ci vanno i piedi: il corpo steso può sporgere un po' sull'acqua. Costo: si può vedere un nemico mezzo sull'acqua; in cambio il computer lavora meno quando ne cadono tanti insieme. **[TUA]**

7. **Il cartello "SCONFITTO" non sta sempre sopra il corpo.** Se hai girato la telecamera, cartello e "E · Patto" compaiono spostati di circa un corpo, e il corpo può sembrare mezzo sull'acqua. Il patto si fa lo stesso. **C'era già, in tutto il gioco, non solo qui:** l'ho visto adesso guardando le foto. Non l'ho corretto. **[TUA: quando sistemarlo]**

8. **Maelstrom e Luce esca contro una roccia o l'acqua radunano più piano.** I nemici si mettono in fila contro l'ostacolo invece di finire uno dentro l'altro, e in fila vanno a metà velocità (`pull_queue_speed`). Più alto: si radunano prima, ma tremano. Se il centro è libero ma vicino alla riva la differenza è minima. **[TUA]**

9. **I nemici terrorizzati si fermano contro acqua e rocce**, di spalle, in fila sulla riva. È la proposta 6 che hai approvato; in foto si vede bene ed è comodo per colpirli. **[TUA, se vuoi che scappino di lato]**

10. **Accanto a una roccia alcuni colpi finali spingono meno la telecamera.** Prima lo scatto poteva arrivare in ritardo o tornare indietro di colpo; ora si decide quando il colpo si abbatte e poi può solo calare. **[TUA]**

11. **Una spinta quasi parallela alla riva si ferma al primo contatto** invece di far scivolare il nemico lungo la riva. **[TUA]**

12. **Il blocco della Fusione vicino agli ostacoli è un po' meno compatto.** I nemici saldati camminano al loro posto invece di comparirci, se no uno poteva saltare di là dalla parete. In foto resta un gruppo solo. Attorno a un masso uno su dodici può passare dall'altra parte. **[TUA]**

## Le altre scelte, più interne

13. **La strada si cerca un pezzetto per fotogramma**, in un quadrato attorno a te che arriva a 48 unità in ogni direzione (quindi largo 96). La prima volta è pronta in quasi un secondo (0,97), non in un terzo di secondo come ti avevo scritto nel piano; intanto i nemici vanno dritti. Costo: per un attimo puntano verso l'ostacolo e poi girano.
14. **Oltre quel quadrato, cioè a più di 48 unità da te, i nemici vanno dritti e aspettano contro l'acqua** finché non ti avvicini. Nel canyon capita poco, perché nascono più vicino. Nella mappa grande conterà di più.
15. **Il salto dell'élite passa sopra la pietra di mezza unità, 0,45 nel punto peggiore.** È lo stesso conto dei balzi dei tuoi mostri, che non volevo cambiare. Costo: nessuno che si veda.
16. **Gli spintoni della folla vicino a un ostacolo sono accorciati.** Senza, un mucchio fitto poteva lanciare un nemico di là dalla parete (229 in una prova). Costo: vicino agli ostacoli la calca si scioglie più piano (vedi il mucchio, nelle misure).
17. **I controlli del canyon si lanciano a gruppi**, e la copia ferma della telecamera vecchia non c'è più. Costo: un cambio della telecamera uguale in tutte le mappe quel confronto non lo vede; lo vedono le prove della telecamera.
18. **La brughiera e l'arena non cambiano in niente:** senza mappa l'orda dà gli stessi numeri di prima, cifra per cifra. Ora lo controlla uno strumento che resta nel progetto, da lanciare ogni volta che si toccano i nemici.
19. **Quando corri, i nemici ti nascono anche davanti come da fermo.** Prima il conto del giro guardava dov'eri un attimo prima, e scartava per sbaglio da 7 a 10 punti buoni su 100 fra quelli davanti a te. Ora nessuno. Costo: nessuno che si veda; in media a schermo ce ne sono quanti prima.

## Le misure

**Quanto lavora il computer per muovere i nemici**, in millesimi di secondo a fotogramma, su questa macchina (un fotogramma a 60 fps ne dura 16,7). Per ogni caso: prima di K4a, e adesso. "Al guado" è il posto dove costa di più.

| Nemici | Dove | Tu fermo: prima → ora | Tu che corri: prima → ora |
|---|---|---|---|
| 300 | alla partenza | 1,45 → 1,27 | 1,48 → 1,27 |
| 300 | contro il torrente | 1,53 → 1,41 | 1,50 → 1,36 |
| 300 | al primo guado | 1,44 → 1,55 | 1,44 → 1,59 |
| 300 | al secondo guado | 1,46 → 1,52 | 1,47 → 1,48 |
| 1000 | alla partenza | 4,72 → 4,17 | 4,75 → 4,21 |
| 1000 | contro il torrente | 4,74 → 4,51 | 4,76 → 4,41 |
| 1000 | al primo guado | 4,47 → 4,96 | 4,48 → 5,03 |
| 1000 | al secondo guado | 4,65 → 4,94 | 4,69 → 4,67 |
| 2000 | alla partenza | 9,27 → 8,41 | 9,32 → 8,64 |
| 2000 | contro il torrente | 9,28 → 8,83 | 9,28 → 8,76 |
| 2000 | al primo guado | 8,69 → 9,86 | 8,70 → 10,35 |
| 2000 | al secondo guado | 9,06 → 8,99 | 9,08 → 8,68 |

A questo si aggiunge la ricerca della strada, circa 0,5-0,6 mentre ti muovi. In parecchi casi oggi costa meno di prima perché per strada ho reso più svelta la regola della folla.

**Quanto sono sicuri questi numeri:** lo stesso programma, lanciato due volte, può cambiare anche del 10%; una prima serie di misure, presa mentre la macchina faceva altro, l'ho scartata. Valgono come ordine di grandezza, non al centesimo. La misura delle nascite da due lati (punto 2) è più vecchia delle altre: non l'ho rifatta.

- **Obiettivi del piano: raggiunti in questa prova.** Con 300 al massimo +0,15 (limite 0,6); con 2000 al massimo +19% (limite 25%).
- **Non raggiunto se resti fermo un minuto con 1000 o 2000 nemici.** Quelli rimasti sull'altra riva, lontani, si ammassano in un angolo del bordo: in un quadretto largo una unità ce n'erano 43 con 1000 nemici e 282 con 2000. Lì il lavoro sale: con 2000, rispetto a prima di K4a, da 8,5 a 16,8, e quando ti rimetti a correre a quasi 30, cioè il gioco scatterebbe. **Con 300 nemici, il massimo delle ondate, il mucchio non si forma**; per arrivarci devi premere F2 tante volte. Non ho toccato niente: è il primo lavoro di K4b.
- **Fermo un minuto al primo guado con 400 e 600 nemici** (tre prove per numero): il mucchio non si forma, al più 5 e 6 nemici in un quadretto. Il lavoro però sale: con 400 da 2,5 a 2,9 (+17%), con 600 da 3,6 a 4,6 (+27%, appena oltre il 25% che mi ero dato come limite per 2000). È un millesimo in più su 16,7. Per questo in "Come provarla" al guado chiedo due F2 e non tre.
- **La ricerca della strada** doveva stare sotto 1,5 in ogni fotogramma. A macchina tranquilla ci è rimasta in 84 prove su 85; a macchina disturbata una prova su cinque ha avuto almeno un fotogramma sopra. Nelle misure fatte durante il lavoro era circa una su quattro, anche con 300 nemici: il "con 300 mai" che ti avevo scritto era sbagliato. I picchi vengono dalla macchina, non dalla ricerca.
- **Maelstrom sulla riva** con 300 nemici: +0,13 mentre tira. In campo aperto +0,09.
- **Blocchi della Fusione appoggiati alla parete:** uno costa +0,2, cinque insieme +0,8.
- **Tanti nemici che fluttuano mandati a terra sull'acqua nello stesso istante** pesano su quel solo fotogramma: circa 4,5 millesimi per 35 nemici e 9 per 100. Prima di quest'ultima correzione erano 5,5 e 12. Se senti uno scatto lì, dimmelo.

**Quanti nemici a schermo**, in media, in tre partite automatiche di cinque minuti per posto:

| Dove sta il domatore | Canyon | Colline | Canyon rispetto alle colline |
|---|---|---|---|
| Fermo alla partenza | 14,0 | 14,9 | 94% |
| Fermo contro il torrente, lontano dai guadi | 8,9 | 13,4 | **67%** |
| Fermo contro il bordo | 11,9 | 11,0 | 109% |
| Fermo accanto al primo guado | 12,9 | 14,1 | 91% |
| Fermo accanto al secondo guado | 14,8 | 13,0 | 114% |
| Che cammina | 10,4 | 12,8 | 81% |

La riga "che cammina" l'ho rifatta dopo la correzione del punto 19: prima era 84%, e la differenza sta nelle colline, dove non è cambiato niente. È il caso.

Il limite che mi ero dato era il 75%: contro il torrente non ci arriva. **Dopo cinque minuti nessun nemico era rimasto a più di 40 unità da te**, in nessuna delle partite: chi resta indietro il giro lo fa davvero.

**I controlli sulle sagome chiare** (domatore e mostri dietro la roccia) segnavano errori di uno o due pixel. Ho trovato perché: erano sbagliati i controlli, non il gioco. Nelle foto restava un puntino bianco di un altro sistema, e un pixel cade proprio sul bordo della figura. Li ho corretti e ora passano tutti.

## Cosa si vede nelle foto

Ho fatto girare la partita vera, mettendo io nemici ed élite nei posti giusti, e ho guardato le foto una per una.

- **Il guado:** la folla si stringe a ventaglio e passa solo fra le due rive. Nessuno cammina sull'acqua.
- **La parete:** si dividono in due file e girano dalle due punte.
- **Chi fluttua** attraversa il torrente dritto, mentre gli altri partono verso il guado.
- **L'élite di fuoco** salta la parete e un masso con le zampe sopra la pietra. Il cerchio rosso è a terra, dall'altra parte, e atterra proprio lì.
- **L'élite di metallo:** la striscia rossa finisce ai piedi della parete, lui corre fin lì e si ferma.
- **Battuto sull'acqua:** scivola a riva mentre cade, senza saltare. Ci sono andato a piedi, ho premuto E e ho fatto il patto. La polvere della caduta resta sull'acqua, dove è stato colpito.

## Cosa non c'è ancora

- **Le sagome viola** dei nemici dietro le rocce (K4b).
- **I tuoi mostri sparano ancora a un nemico dietro una roccia**, e il colpo si ferma lì. Che scelgano un bersaglio che possono colpire l'hai già deciso: è K4b.
- **Le creature evocate** non sanno girare attorno a una roccia (deciso da te: K4b).
- **Il radar** non disegna torrente e rocce (K4b).
- **Il trattino chiaro** sull'élite schiacciato contro una pietra, con un tuo mostro nascosto dietro, c'è ancora. Dipende da quanto è largo il suo disegno. Si decide in K4b.
- **Una domanda per dopo:** il progetto diceva che alla fine il canyon entra nell'arena da 10 minuti. Ora che la partita vera è la brughiera, va ripensato con te.

## Come provarla

1. Apri il progetto in Godot e premi **F5**.
2. Nella schermata della squadra premi **N** ("Prova la partita nel canyon"). Si riapre una schermata uguale: è quella del canyon.
3. Premi **Z** (Specialista), poi **1**, **2**, **3** e **Invio**.
4. Non muovere il mouse finché non sei arrivato: i tasti qui sotto valgono con la telecamera dritta. Quando sale di livello scegli una carta e continua. Per ricominciare: **R**.

Questi passi li ho fatti coi tasti nella partita vera, partendo da F5, e guardati in foto.

| Cosa fare | Cosa dovresti vedere |
|---|---|
| Tieni **D** per 4 secondi: arrivi contro il torrente. Premi **F2** due volte (200 nemici) e aspetta 5 secondi | Quelli che fluttuano ti arrivano dritti sopra l'acqua. Gli altri arrivano dalla tua riva. Nessuno cammina nell'acqua |
| Ricomincia. **S** per 2 secondi, poi **D** per 4: il guado, più chiaro, è davanti a te a destra. **F2** due volte, aspetta 8 secondi | Chi sta dall'altra parte passa solo dal guado, tutti stretti lì |
| Ricomincia. **S** per 2 secondi, **D** per 7 (passi il guado), **W** per 6, **D** per 2, **W** per 1: sei contro la parete bassa. **F2** due volte, aspetta 7 secondi | Quelli dall'altra parte non attraversano la pietra: girano dalle due punte |

Per gli élite serve aspettare: il primo arriva a 3:00, e il suo elemento è a caso. Questi li ho visti funzionare mettendoli io nel posto giusto, non aspettandoli:

- **Fuoco:** mettiti dietro la parete o un masso. Salta sopra la pietra e atterra nel cerchio rosso.
- **Metallo:** mettiti a qualche passo dalla parete, dall'altra parte. La striscia rossa si ferma alla pietra, e anche lui.
- **Acqua o Aria** (fluttuano): battilo mentre è sul torrente. Scivola a riva; vai lì e premi **E**.

**Gli fps:** premi **F1** per leggerli. In mezzo al campo premi **F2** tre volte (300 nemici), leggi subito il numero e scrivimelo. Poi **R**, vai al guado come sopra, premi **F2** due volte e leggilo di nuovo. Non restare fermo lì a lungo: ti circondano e perdi, e con tanti nemici il gioco lavora sempre di più.

Questo passo non l'ho fatto io: qui non posso misurare gli fps del tuo PC. E negli altri passi il domatore lo curavo di continuo, quindi a te può andare peggio: se cadi, **R**.

**C** torna alla schermata della squadra del canyon. Per la brughiera: **C**, poi **V**.
