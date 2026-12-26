# La brughiera del temporale: progetto della prova

*2026-12-22, terza versione: aggiunto il caso (sezione 3). L'idea è di Davide: la mappa come un musou, con zone che liberate danno qualcosa di utile, difficoltà che sale e la tana del boss chiusa fino alla fine. **Prova 1 approvata da Davide il 2026-12-23 ("Comincia la prova 1"), con l'eccezione alla fase 3; le prove 2 e 3 si approvano dopo.** **La prova 1 è finita e unita; la prova 2 è approvata un pezzo alla volta (Davide, 2026-12-23): fatti "Gli altri 5 luoghi" (C1), "La cosa speciale di ogni luogo" (C2, 2026-12-24) "Il gigante nella tana" (C3, 2026-12-24), "I cimeli" (C5, 2026-12-24: 14, tutti tranne il Parafulmine) "Gli eventi a sorpresa" (C6, 2026-12-24: Raduno, La caccia, La grande carica), "La squadra offerta e il posto in più" (C7, 2026-12-24), "Gli ostacoli" (C8, 2026-12-24: Rovi e Rupe), "Gli altri cinque eventi" (C9, 2026-12-24: Il viandante, Filone aperto, I ladri, Assalto, Luna rossa), "Le altre tre vene" (C10, 2026-12-24: guscio, collera, sonno) e "Le quattro attività" (C4, 2026-12-24: branco, élite vagante, vena, pietra; sono 12 per partita finché gli altri quattro tipi non ci sono).** Aspettava la mappa 3D del canyon (`docs/PIANO_CANYON.md`): dal 2026-12-23 anche il passo K2, quello che serviva, è fatto (sezione 7, "A che punto è il canyon"). Tutti i numeri sono segnaposto. L'aspetto è in `docs/PIANO_BRUGHIERA.md` (tre aspetti in sequenza, scelto da Davide). Lo schema da toccare è la pagina "Mappa delle zone": https://claude.ai/artifact/RDZBLkTE6q9gim8vtgFTWH*

**Deciso da Davide:**
- nella tana entra il giocatore, quando vuole;
- una mappa per tema, grande, con tante attività in giro; niente ambienti diversi nella stessa mappa;
- le orde sono **eserciti che si consumano**: ogni roccaforte ha un numero vero di nemici, chi batti non torna, quasi a zero esce il guardiano, i superstiti rinforzano le altre;
- la partita dura **20 minuti**, poi il boss viene comunque;
- è un **roguelike**: la terra è fissa, il resto si sorteggia (sezione 3);
- le roccaforti stanno nella **brughiera grande**; il canyon resta una mappa a sé;
- il primo mostro si sceglie, per ogni altro posto ne escono 3 e se ne prende uno;
- oltre a mappa e carte, sono casuali **cimeli, eventi a sorpresa e boss**. Gli altari maledetti (un guaio in cambio di un vantaggio) non li ha scelti.

La terra (brughiera), le otto attività, la sella, "Vai tu!", il temporale, i singoli cimeli ed eventi e i numeri sono proposte di Claude: a Davide la mappa piace, i dettagli si confermano con l'ok a questo documento.

## 1. A cosa serve

Oggi la mappa ha le colline, ma nessun motivo per andare in un posto invece che in un altro, e l'orda è un rubinetto: arriva uguale qualunque cosa si faccia. Qui la mappa è una guerra che va avanti anche senza il giocatore, e ogni nemico battuto conta.

**La prova riesce se:**
- vedere scendere il numero di un esercito dà soddisfazione fino all'ultimo;
- Davide sceglie dove andare guardando squadra, premi e numeri, e non sempre nello stesso ordine;
- "entro o ne libero un'altra?" è un dubbio vero.

**Non deve succedere che:** una roccaforte sia obbligatoria; spostarsi annoi; il giocatore debba correre da un'emergenza all'altra (la critica fatta a Dynasty Warriors: Origins).

## 2. Le regole

**La partita.** Si parte vicino al centro di una mappa di 480 unità di lato (oggi 200, quasi sei volte la superficie; era 380, allargata coi conti di `PIANO_STRADA.md`). Cinque roccaforti, 14 attività sparse, la tana. Dopo due roccaforti la tana si apre. A 20:00 il boss arriva ovunque si sia.

I 20 minuti sono **tempo di gioco**, come i 10 di oggi: il Focus rallenta l'orologio, quindi la partita vera dura di più. Nella partita automatica, che apre il Focus ogni 7 secondi, 10 minuti veri sono 5:30-6:50 di gioco: a quel ritmo 20 minuti diventano 30-35. Chi usa meno il Focus ci mette meno.

**Le roccaforti.** Sono 5, sorteggiate fra 8 luoghi fatti a mano (sezione 3). Raggio 29. L'esercito di base cresce con la distanza dalla partenza: 600, 700, 800, 900, 1000. Il 70% dei nemici è dell'elemento della roccaforte.

**Gli eserciti**

1. Il numero si legge sotto il nome della roccaforte, sulla mappa e quando ci si entra. Nessun pannello fisso nuovo.
2. Chi viene battuto abbassa il numero e non torna.
3. Attorno al domatore ce ne sono sempre abbastanza: 120 vivi alla prima roccaforte, 260 all'ultima, mai più di 300. Finché l'esercito ne ha, quelli che cadono vengono rimpiazzati subito: **una squadra più forte finisce prima**.
4. Quando ne resta il 20% esce il guardiano (gli élite di oggi). Battuto lui, la roccaforte è libera, e il guardiano dà **tutti e due**: il patto con lui, come oggi con gli élite, e un cimelio scelto fra tre **(deciso da Davide il 2026-12-22)**. Con la riserva piena il patto chiede chi lasciare, come oggi.
5. I superstiti scappano nelle altre e danno l'allarme: ognuna arriva a 150 nemici in più. Partono a gruppi, e in sella si raggiungono: dove si fermano, i rinforzi non arrivano (`PIANO_STRADA.md`, sezione 5).
6. Ogni 4 minuti dalla tana parte una **colonna di 150 nemici** verso la roccaforte ancora in piedi più vicina. Si vede marciare: si intercetta, oppure quei 150 si sommano all'esercito.
7. Se si esce, l'orda insegue solo fino a poco fuori dal bordo (già scelto da Davide in `IDEE_MONDO.md`). Chi resta indietro torna nel numero: scappare non consuma l'esercito, ma non lo riempie neanche.
8. Fra una roccaforte e l'altra girano pattuglie piccole, tolte dall'esercito più vicino. Anche loro contano.

**Perché questi numeri.** Misurati il 2026-12-22 con la partita automatica (tre squadre, bot immortale):

| | Nemici battuti al secondo di gioco |
| --- | --- |
| Partita di oggi | 2,4-2,7 (non ne nascono di più) |
| Con 200 nemici sempre attorno | 25-27 |

Un giocatore vero sta nel mezzo, perché deve schivare. Il progetto conta 5 al secondo alla prima roccaforte e 9 all'ultima: vengono 2-3 minuti a roccaforte, guardiano compreso. **È l'ipotesi più incerta di tutte**, ed è la prima cosa da misurare: se è sbagliata si cambiano gli eserciti, non le regole.

**La difficoltà** sale con le roccaforti: eserciti più grandi, più nemici insieme, più stadio 2 (+10% per ogni roccaforte libera, mai oltre l'80%), guardiani con vita ×1 / ×1,4 / ×1,8 / ×2,2 / ×2,6.

**Il boss** cresce col tempo: 75% della vita fino a 8:00, 100% a 20:00; danno dall'85% al 100% (scelto da Davide il 2026-12-23; prima erano 50% e 70%, ed entrare presto conveniva sempre). Ogni vena della tana chiusa gli toglie un'arma (`PIANO_EVENTI.md`, sezione 4). Premendo E alla tana si chiede conferma, perché non si torna indietro. Dentro c'è **il gigante**: il boss, enorme, da far cadere prima del duello (scelto da Davide il 2026-12-22; regole in **`docs/PIANO_TANA.md`**). Le roccaforti ancora in piedi non lo rendono più forte.

**Le attività.** Ogni partita ne mette 14, in posti sorteggiati fra una trentina.

| Attività | Cosa si fa | Nemici | Cosa dà |
| --- | --- | --- | --- |
| Branco in fuga | Si fermano gli inseguitori di creature ancora sane | 60 | Il branco combatte col domatore finché cade |
| Élite vagante | Si butta a terra; se due si incontrano si azzuffano | 30 | Il patto |
| Vena della tana | Si spacca una radice difesa dall'orda | 100 | Il boss perde un'arma |
| Pietra dormiente | Ha il segno di un elemento: si sveglia con una tecnica di un altro | 40 | La reazione di quella coppia, enorme |
| Nido assediato | Si tiene un cerchio largo per 30 secondi | 120 | Una passiva in più a un mostro |
| Colonna di rinforzi | Si intercetta per strada | 150 | Una carta, e i rinforzi non arrivano |
| Passaggio nascosto | Si manda il mostro adatto e si riparte (`PIANO_OSTACOLI.md`, sezione 4) | – | Una cura, una carta o una mossa scordata |
| Prova del domatore | Una sfida breve sul Focus | 20 | Una mossa potenziata |

Mai più di una chiamata alla volta ("un branco è circondato a est"), e ignorarla costa solo il premio.

**In sella.** Fuori dalle roccaforti il domatore sale su un suo mostro e va al doppio (12 unità al secondo). Quel mostro intanto non attacca. Slancio, carica d'ingresso, otto andature e cosa si incontra per strada sono in **`docs/PIANO_STRADA.md`**.

**I luoghi** *(chiesto da Davide, 2026-12-22)*. Ognuno degli otto ha la sua battaglia, sempre uguale: da dove arriva l'orda e una cosa che succede solo lì. Tutto in **`docs/PIANO_LUOGHI.md`**.

**Gli ostacoli** *(idea di Davide, 2026-12-22)*. Ogni roccaforte ha dentro un ostacolo della corruzione. Un mostro dell'elemento giusto lo distrugge: l'arena cambia per tutta la battaglia e i nemici hanno il 25% di vita in meno. Senza, si combatte a vita piena. Tutto in **`docs/PIANO_OSTACOLI.md`**.

**"Vai tu!"** Un mostro entra da solo in un passaggio e torna dopo 15 secondi col premio. Dalla riserva non costa niente, dal campo si combatte con uno in meno. Costruito il 2026-12-24 (D9): parte prima chi è in riserva, e se gli altri in campo cadono tutti chi è via torna di corsa, senza premio (decisioni di Davide).

**Il temporale** attraversa la mappa in dieci minuti e torna indietro. Sotto le nuvole cadono fulmini segnati a terra, che colpiscono anche i nemici, e l'esperienza vale doppio.

*Costruito il 2026-12-24 (pezzo D1).* Deciso da Davide: i nemici colpiti e rimasti in piedi sono **Carichi**, così le tecniche della squadra fanno reazione. Il resto sono scelte di Claude, in `docs/superpowers/plans/2026-12-24-brughiera-d1.md`: il cielo non è mai nell'inquadratura, quindi il temporale è ombra che corre a terra, pioggia e lampi; il fulmine è segnato 2,2 secondi prima, al domatore fa 6, ai mostri niente. La strada viene dal codice della partita, ed è scelta perché chi gira la mappa lo incontri sempre (misurato su 600 codici: circa due minuti a partita).

## 3. Il caso

**Il principio.** Il sorteggio crea il problema, il giocatore trova la soluzione. Quindi ciò che conta si vede **prima** di scegliere: roccaforti, elementi, eserciti e premi sono sulla mappa dal primo secondo. Le sole sorprese sono gli eventi, annunciati 20 secondi prima.

Cambiare solo i posti non basta: Nightreign lo fa su una mappa sola e la critica più comune è che si ripete. Per questo cambiano anche la squadra e le regole (i cimeli).

| Cosa | Sempre uguale | Sorteggiato |
| --- | --- | --- |
| La terra | Colline, strade, 8 luoghi | Quali 5 sono roccaforti; partenza (4 punti); tana (3 punti, a nord) |
| Gli eserciti | Più lontani, più duri | Elemento (tutti diversi) e carattere |
| Gli ostacoli | 4 tipi, uno per roccaforte e uno doppio | Quale sta dove |
| I premi | Una cura c'è sempre, e un posto in più per chi non è già a 6 | Gli altri 3, e dove stanno tutti |
| Le attività | 8 tipi | Quali 14, e dove |
| La squadra | Il primo mostro è scelto | 3 offerte per ogni altro posto |
| La crescita | Mosse e carte come oggi | I cimeli |
| Gli eventi | 3 a partita, uno per atto | Quali, su 14 |
| Un quarto di mappa | La terra è la stessa | Quale quarto, e la sua regola (4) |
| Il boss | Si entra quando si vuole | Chi è |

**I luoghi** (posizioni sulla mappa da 380: per quella da 480 si moltiplicano per 1,26). Cerchio di pietre (-98, -72), Quercia folgorata (104, -66), Fonte calda (-114, 80), Cresta di ferro (120, 84), Grande nido (4, 128), Torre caduta (4, 8), Torbiera (-156, -2), Mulino spezzato (156, 6). Tana in (0, -142), (-150, -146) o (150, -146). I tre luoghi che non sono roccaforti restano da vedere.

**I premi.** Cura (domatore e mostri, riserva compresa, e rialza i KO); Evoluzione; Mosse scordate; Focus massimo +40, anche nel duello; un mostro nuovo in riserva; una seconda passiva accesa a un mostro; una reazione a scelta che scoppia due volte; due livelli a tutta la squadra; **un posto in più** (sotto).

**Un posto in più** *(chiesto da Davide il 2026-12-22; lo stesso giorno: in campo mai più di 4)*. Il giocatore sceglie: campo o riserva. **Al massimo 4 in campo, e 6 in tutto.**

| Classe | Parte con | Può arrivare a | Quante volte esce |
| --- | --- | --- | --- |
| Cacciatore | 2 in campo, 2 in riserva | 4 + 2 oppure 3 + 3 | 2 |
| Specialista | 3 in campo, 2 in riserva | 4 + 2 oppure 3 + 3 | 1 |
| Stratega | 4 in campo, 1 in riserva | 4 + 2 | 1 |

Il posto nuovo in campo si riempie subito dalla riserva, o resta vuoto se la riserva è vuota (e allora vale per la Sedia vuota).

*Fatto (C7, 2026-12-24).* Davide: ogni classe può trovare un posto, e il danno per classe non c'è più. Per questo **nella brughiera chi porta 4 mostri parte con un posto solo in riserva** *(confermato da Davide il 2026-12-24)*; nella partita normale ne ha ancora due. *(Dal 2026-12-26 è lo Stratega: lui e lo Specialista si sono scambiati i numeri, `PIANO_CLASSI.md`.)*

**I caratteri.** Sciame (×1,5, fragili), Veterani (la metà, quasi tutti stadio 2), Di corsa (più veloci del domatore a piedi), Corazzati (a terra solo al secondo colpo), Due guardiani, Imboscata (sbucano attorno).

**La squadra.** Il primo si sceglie con passiva e mosse, come oggi. Gli altri arrivano come un reclutato del patto: passiva a caso, mosse d'inizio scelte dal giocatore. Fra le tre offerte almeno una batte un elemento a cui il primo è debole. Il Cacciatore riceve un'offerta, lo Specialista due, lo Stratega tre. Le tre si possono cambiare **una volta a partita** (Davide, 2026-12-24). R ricomincia con lo stesso primo mostro e offerte nuove. *Fatto (C7).*

**La fortuna onesta**

1. Una delle due roccaforti più vicine ha un elemento che la squadra batte.
2. La più vicina non ha mai un carattere.
3. Almeno 2 roccaforti e 2 premi diversi dalla partita prima.
4. Un cimelio che non può servire adesso non viene offerto (il Fischietto con la riserva vuota), e mai tre della stessa famiglia.
5. In una delle due roccaforti più vicine la squadra di partenza sa rompere l'ostacolo; in almeno una delle cinque no.
6. Ogni partita ha un codice: con lo stesso codice esce la stessa partita. Serve per le prove e per i bug.

Le prime tre e la quinta sono provate nella pagina con 20.000 sorteggi: mai violate.

**I cimeli.** Un cimelio cambia una regola, non dà mai solo "+10%". Come le mosse, ognuno ha la versione da duello. Uno per ogni guardiano battuto, quindi fino a 5 a partita, in più del patto. Con patto, cimelio e premio insieme la squadra cresce in fretta: se nelle prove diventa troppo forte si alzano eserciti e guardiani, non si tolgono i premi.

| Famiglia | Cimelio | Nella partita | Nel duello |
| --- | --- | --- | --- |
| Focus | Clessidra crepata | La prima tecnica di ogni Focus è gratis, ma il Focus non si ricarica più da solo | La prima mossa del giro è gratis, niente Focus a inizio turno |
| Focus | Coda di cometa | La terza tecnica di una raffica si ripete a metà danno | La terza mossa del giro si ripete a metà danno |
| Focus | Tre corde | Una raffica con tre elementi diversi ridà 30 Focus | Un giro con tre elementi ridà 15 Focus |
| Reazioni | Mortaio d'ossidiana | Dopo una reazione resta il segno del secondo elemento | Uguale |
| Reazioni | Vetro di fulmine | La prima reazione di ogni Focus scoppia due volte | La prima reazione del giro scoppia due volte |
| Reazioni | Seme testardo | Chi cade col segno lo passa ai tre più vicini | Il boss comincia col segno scelto dal giocatore |
| Squadra | Fischietto d'osso | Chi entra dalla riserva lancia subito una tecnica gratis | Il primo che agisce usa una mossa gratis |
| Squadra | Sedia vuota | Con un posto libero in campo gli altri fanno +40% | Vale anche con un KO |
| Squadra | Campanella | Dopo un KO gli altri hanno subito pronte le tecniche | Dopo un KO la mossa seguente è gratis |
| Domatore | Sella di nuvola | Il mostro cavalcato continua ad attaccare | Il primo colpo preso in ogni turno del boss fa metà danno *(proposta di Claude: la schivata a tempo non c'è più)* |
| Domatore | Bastone del pastore | Finché il domatore è fermo, attacchi 40% più rapidi | Dopo un intervento, la prima mossa del giro seguente fa +40% *(deciso da Davide il 2026-12-24)* |
| Domatore | Stivali del viandante | Correre carica l'All-Out | L'All-Out parte carico a metà |
| Eserciti | Stendardo rubato | Ogni 100 battuti, un'onda manda a terra chi circonda | Un colpo di Squilibrio ogni due roccaforti libere |
| Eserciti | Corno d'ambra | I branchi salvati restano fino al boss | Il branco colpisce a ogni giro |
| Eserciti | Parafulmine | Ogni tanto, dopo un'attesa lunga e a caso, un fulmine sui nemici vicini; sotto il temporale i fulmini colpiscono solo loro | Un fulmine sul boss ogni due giri |

*Fatti il 2026-12-24 (C5). Con due mostri nel duello bastano due mosse o due elementi. Le altre scelte di Claude: `docs/superpowers/plans/2026-12-24-brughiera-c5.md`.*

**Gli eventi.** Tre a partita, uno per atto: un'occasione attorno a 5:00, una minaccia attorno a 10:00, un grande momento attorno a 15:00. I 14 eventi, le vene, il quarto di mappa che cambia e la ricerca sono in **`docs/PIANO_EVENTI.md`**.

**Il boss.** Ogni roccaforte lo svela: primo elemento; secondo elemento (e quindi le debolezze, proprio quando la tana si apre); attacchi e loro ordine; poi un colpo di Squilibrio già fatto, e un altro. Oggi il boss è uno: il sorteggio parte quando sono almeno tre, cioè con le linee a due elementi. Svelarlo funziona già con uno. *(2026-12-24: Davide ha scelto gli altri tre, progetto in `PIANO_BOSS_SORTEGGIO.md`.)*

## 4. La crescita va rifatta

Più nemici vuol dire più esperienza. Con circa 3600 nemici battuti la partita automatica arriva al livello 19 del giocatore, e a mostri di livello 12-22: oggi lo stadio 3 arriva al più tardi al 12. Il livello del giocatore va bene così (una scelta al minuto, circa). L'esperienza dei mostri va invece allungata, o a metà partita sarebbero tutti allo stadio 3 e il premio Evoluzione non servirebbe più. Regole e numeri in **`docs/PIANO_CRESCITA.md`** (approvata da Davide).

## 5. Il piano: tre prove

Dopo ogni prova decide Davide se andare avanti. Tutto in una demo a parte, che si apre dal menù della squadra: il gioco normale non cambia, e se non piace si toglie.

*(B1-B5 fatti il 2026-12-23: la prova 1 è finita e si gioca col tasto V nella schermata della squadra. Le prove 2 e 3 aspettano il giudizio di Davide.)*

**Prova 1, la terra e il fronte.** Domanda: *consumare un esercito è divertente?*

| Passo | Cosa si fa | Come si vede che va |
| --- | --- | --- |
| **B1** | La demo, la mappa grande con tre luoghi (Cerchio, Quercia, Fonte) e la tana, sul radar; la sella con slancio e carica d'ingresso | Si gira tutta la brughiera senza annoiarsi |
| **B2** | Gli eserciti: numero, rimpiazzi, chi esce dal bordo, colonne e pattuglie. Misura dei nemici battuti al secondo | Il numero scende e non risale da solo |
| **B3** | Guardiano al 20%, roccaforte libera, allarme alle altre coi fuggiaschi da inseguire | Si liberano tre roccaforti, coi patti |
| **B4** | Tre premi (Cura, Evoluzione, Mosse scordate) e la crescita ricalibrata. Elementi e premi si sorteggiano, col codice | Ogni premio funziona anche se non serve; stesso codice, stessa partita |
| **B5** | Tana, boss che cresce, arrivo a 20:00; prova generale | Si entra presto e tardi: due boss diversi |

**Prova 2, il caso.** Domanda: *dopo cinque partite, sono state cinque partite diverse?* Gli altri cinque luoghi, la squadra offerta, il posto in più, sei cimeli, i primi eventi (`PIANO_EVENTI.md`, sezione 7), i primi due ostacoli (Rovi e Rupe) e quattro attività (branco, élite vagante, vena, pietra dormiente).

**Prova 3, il tema.** Il temporale, gli altri due ostacoli e i passaggi ("Vai tu!"), poi il resto un pezzo alla volta. Cimeli ed eventi che usano il temporale arrivano qui; il boss a sorteggio quando i boss sono almeno tre. I passi delle prove 2 e 3 si scrivono quando la prova prima è piaciuta.

## 6. Cosa si è guardato

- **Everything is Crab:** le creature si danno la caccia sulla mappa ([Rogueliker](https://rogueliker.com/everything-is-crab-review/)); dopo qualche partita stanca ([But Why Tho](https://butwhytho.net/2026/05/everything-is-crab-review/)).
- **PokeBonk:** ogni zona ha l'altare di un guardiano, le creature si indeboliscono e si prendono ([guida](https://pokebonk.gg/beginner-guide)).
- **Dynasty Warriors: Origins:** le basi cambiano la battaglia ([Game Rant](https://gamerant.com/dynasty-warriors-origins-review/)); correre fra le emergenze stanca ([GamingBolt](https://gamingbolt.com/dynasty-warriors-origins-review-a-compelling-reboot)).
- **Ravenswatch:** attività che indeboliscono il boss, boss anticipabile ([wiki](https://ravenswatch.wiki.gg/wiki/Locations)).
- **Elden Ring Nightreign:** terreno fisso, luoghi che cambiano ([guida](https://itemlevel.net/elden-ring-nightreign-complete-limveld-map-guide/)).
- **Temtem: Swarm:** difendere le uova può annoiare ([games.gg](https://games.gg/temtem-swarm/guides/temtem-swarm-before-you-play/)): qui 30 secondi, in un cerchio largo.

- **Hades:** le stanze sono disegnate a mano ([Kotaku](https://kotaku.com/hades-level-design-is-less-random-than-it-seems-1845254545)); il simbolo sulla porta dice il premio prima di combattere ([Shacknews](https://shacknews.com/article/122186/door-symbol-meanings-hades?amphtml=1)). Letti solo nel riassunto della ricerca.
- **Nightreign, la critica:** una mappa sola, la ripetizione arriva presto ([RPGFan](https://www.rpgfan.com/review/elden-ring-nightreign/), dal riassunto della ricerca).

Scartati: gli altari maledetti (Davide), una mappa generata a caso (non si impara e non si cura a mano), più ambienti nella stessa mappa (Davide), un esercito unico per tutta la mappa e la sola aggiunta di nemici a schermo (Davide ha scelto gli eserciti per roccaforte), una barra del morale (un'altra cosa da guardare).

## 7. Note per chi costruisce

- **File.** Script in `scripts/zones_spike/`, numeri in `data/config/zones_spike.tres`, scena `scenes/tests/test_zones_spike.tscn`, sul modello di `scripts/linked_spike/linked_test.gd`.
- **Mappa.** Il lato è `size` in `data/config/arena.tres` (la demo usa una copia); la brughiera si costruisce **dopo il canyon e con i suoi strumenti** (il forno delle mappe, il rilievo preso da una forma, gli ostacoli, il campo di direzioni dell'orda): se quei passi cambiano qualcosa, questo progetto si aggiorna. Quelli di `PIANO_OSTACOLI.md` non chiudono nessuna strada, quindi non hanno bisogno del campo di direzioni. I posti vanno ricontrollati in piano quando le colline ci sono. Fps da rimisurare sul PC di Davide.
- **A che punto è il canyon (controllato il 2026-12-23, sera).** **K2 è fatto e unito in `main`:** il rilievo del gioco viene dalla forma di una mappa (`TerrainData.shape`), col bordo vero per domatore, mostri, orda, mira e radar (`map_shape`). Il giudizio di Davide su K2 giocando non è ancora scritto da nessuna parte. K3-K6 (ostacoli, orda che ci gira attorno, ingresso nel gioco) non sono fatti e **alla prova 1 non servono**.
- **Come si usa qui** *(cambiato il 2026-12-23, cominciando la prova 1)*. La scena eredita `main.tscn` e cambia i dati, come `scenes/tests/test_canyon_game.tscn`. Il terreno invece **non** passa dal forno delle mappe: la brughiera è fatta solo di colline dolci e nella prova 1 non ha ostacoli, quindi basta l'elenco di colline di `TerrainData`, già in uso nel gioco. Forno, contorno e rocce che fermano servirebbero solo se la brughiera entra nel gioco.
- **Regge 480? (misurato in una copia)** Leggere le altezze del canyon costa 36 millesimi di secondo una volta sola; per una mappa da 600 unità, col contorno, se ne stimano circa 170. Le domande sul bordo costano in proporzione ai suoi punti, non alla sua lunghezza: con 120 punti la metà del canyon (15 microsecondi contro 27). Quindi **contorno semplice, al massimo circa 120 punti**, e l'indice del contorno previsto in K3 non va aspettato. Non misurati: gli fps sul PC di Davide e il tempo del forno.
- **Eserciti.** L'esercito è un contatore: in campo esistono solo i nemici vicini al domatore, creati con `spawn_requested`. Una versione di prova di `RunSystem` tiene i vivi al numero voluto e scala il contatore coi battuti. L'orda oggi non toglie chi resta lontano: serve, e chi viene tolto così non conta come battuto. Serve anche sapere a quale esercito appartiene un nemico.
- **Sorteggio.** Un solo punto che, dal codice della partita, decide tutto prima che si cominci e lo lascia in una "scheda della partita"; gli altri sistemi la leggono. Ha un suo generatore di numeri casuali: carte, danni e nascite non devono spostarlo. Luoghi, premi, caratteri, cimeli ed eventi sono file di dati.
- **Cimeli.** Ognuno è un effetto fra quelli che un sistema sa già fare; chi conosce la regola lo applica quando riceve il segnale "cimelio preso". La schermata usa poster e fasce, come il patto.
- **Un posto in più.** Oggi campo e riserva li dice la classe a inizio partita (`field_monsters`, `reserve_monsters`), e gli elenchi per mostro arrivano già a 6. Devono poter cambiare a partita in corso, passando da `ReserveSystem` e `field_changed`. Con al massimo 4 in campo, duello, striscia e lista del Focus vanno già bene così.
- **Guardiano.** `Horde.on_elite_requested` lo fa nascere fuori dallo schermo: qui nasce nella roccaforte, con vita e danno moltiplicati. La vita massima è per specie (`_kind_max_hp`), quindi serve una versione di prova dell'orda.
- **Evoluzione.** `EvolutionSystem` evolve chi è nella sua fila d'attesa: il premio ce lo mette, il resto è quello di oggi. Se sono tutti allo stadio 3: +2 livelli a uno.
- **Mosse.** `MovesSystem` ricorda le rifiutate (`refused_moves`) ma non le sostituite: vanno segnate da `move_learned` e confrontando `techniques_changed`, perché `Squad._give_signature` toglie una mossa senza quel segnale. Se non ce ne sono, si sceglie fra 3 che può imparare. Schermate con `ChoicePoster`, `ChoiceHeader` e `ChoiceRibbon`.
- **Fonte.** `MonsterHealth.on_monster_healed` salta chi è KO e chi è in riserva: serve una strada sua.
- **Pausa.** Una scelta ferma il gioco passando dal Tempo. `choosing_changed` è solo la sua risposta: la richiesta è una delle funzioni `on_..._changed`, e due pause non devono sovrapporsi.
- **Duello.** `DuelGate` salta il duello se la partita è dentro un'altra scena: qui invece deve partire. La forza del boss passa da `DuelSetup` con due moltiplicatori che di norma valgono 1. Finito il duello si torna alla demo: oggi `boss_duel_run` torna sempre a `main.tscn`. Dalla prova 2, anche il Focus massimo della Cresta (nel duello oggi è fisso, `focus_max` in `duel.tres`).
- **Branco (prova 2).** Le creature evocate (`SummonSystem`) sanno già seguire il domatore, ma durano pochi secondi e non hanno vita.
- **Terreno.** Quello che si disegna a terra prende il campo `terrain` e la quota da `TerrainData.ground`.
- **Per togliere la demo:** la cartella e i suoi file, il pulsante in `squad_select`, il tasto in `project.godot` e le aggiunte a `DuelGate`, `DuelSetup`, `DuelSystem` e `boss_duel_run`.

## 8. Cosa comporta l'ok

- È un lavoro **fuori dalla fase 3**: serve un'eccezione di Davide, come per la mappa e la telecamera. L'arte della fase 3 aspetta.
- È più grande della prima versione. L'ok vale per la **prova 1** (B1-B5); le altre due si approvano dopo. Parte quando il canyon è finito.
- Se entra nel gioco vero cambiano in `DESIGN.md`: durata, scelta della squadra, scaletta delle ondate e degli élite, evoluzione, esperienza dei mostri, boss sempre uguale, e la regola che il boss non si affronta nell'arena.
