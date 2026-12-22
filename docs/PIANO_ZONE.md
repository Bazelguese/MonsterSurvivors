# La brughiera del temporale: progetto della prova

*2026-12-22, seconda versione. L'idea è di Davide: la mappa come un musou, con zone che liberate danno qualcosa di utile, difficoltà che sale e la tana del boss chiusa fino alla fine. **In attesa dell'ok di Davide.** Tutti i numeri sono segnaposto. Lo schema da toccare è la pagina "Mappa delle zone": https://claude.ai/artifact/RDZBLkTE6q9gim8vtgFTWH*

**Deciso da Davide:**
- nella tana entra il giocatore, quando vuole;
- una mappa per tema, grande, con tante attività in giro; niente ambienti diversi nella stessa mappa;
- le orde sono **eserciti che si consumano**: ogni roccaforte ha un numero vero di nemici, chi batti non torna, quasi a zero esce il guardiano, i superstiti rinforzano le altre;
- la partita dura **20 minuti**, poi il boss viene comunque.

La terra (brughiera), le otto attività, la sella, "Vai tu!", il temporale e i numeri sono proposte di Claude: a Davide la mappa piace, i dettagli si confermano con l'ok a questo documento.

## 1. A cosa serve

Oggi la mappa ha le colline, ma nessun motivo per andare in un posto invece che in un altro, e l'orda è un rubinetto: arriva uguale qualunque cosa si faccia. Qui la mappa è una guerra che va avanti anche senza il giocatore, e ogni nemico battuto conta.

**La prova riesce se:**
- vedere scendere il numero di un esercito dà soddisfazione fino all'ultimo;
- Davide sceglie dove andare guardando squadra, premi e numeri, e non sempre nello stesso ordine;
- "entro o ne libero un'altra?" è un dubbio vero.

**Non deve succedere che:** una roccaforte sia obbligatoria; spostarsi annoi; il giocatore debba correre da un'emergenza all'altra (la critica fatta a Dynasty Warriors: Origins).

## 2. Le regole

**La partita.** Si parte al centro di una mappa di 380 unità di lato (oggi 200, quasi quattro volte la superficie). Cinque roccaforti, 14 attività sparse, la tana a nord. Dopo due roccaforti la tana si apre. A 20:00 il boss arriva ovunque si sia.

I 20 minuti sono **tempo di gioco**, come i 10 di oggi: il Focus rallenta l'orologio, quindi la partita vera dura di più. Nella partita automatica, che apre il Focus ogni 7 secondi, 10 minuti veri sono 5:30-6:50 di gioco: a quel ritmo 20 minuti diventano 30-35. Chi usa meno il Focus ci mette meno.

**Le roccaforti**

| Roccaforte | Dove (x, z) | Esercito | Premio |
| --- | --- | --- | --- |
| Cerchio di pietre | (-98, -72) | 600 | Evoluzione: un mostro a scelta evolve subito |
| Quercia folgorata | (104, -66) | 700 | Mosse scordate: un mostro reimpara una mossa sostituita o rifiutata |
| Fonte calda | (-114, 80) | 800 | Vita piena a domatore e mostri, riserva compresa; rialza chi è KO |
| Grande nido | (4, 128) | 900 | Una creatura selvatica entra in riserva |
| Cresta di ferro | (120, 84) | 1000 | Focus massimo +40 fino alla fine, duello compreso |

Posti e premi sono fissi. L'elemento di ogni esercito si estrae a inizio partita (70% dei suoi nemici), così l'ordine migliore cambia. Raggio 29.

**Gli eserciti**

1. Il numero si legge sotto il nome della roccaforte, sulla mappa e quando ci si entra. Nessun pannello fisso nuovo.
2. Chi viene battuto abbassa il numero e non torna.
3. Attorno al domatore ce ne sono sempre abbastanza: 120 vivi alla prima roccaforte, 260 all'ultima, mai più di 300. Finché l'esercito ne ha, quelli che cadono vengono rimpiazzati subito: **una squadra più forte finisce prima**.
4. Quando ne resta il 20% esce il guardiano (gli élite di oggi, col patto). Battuto lui, la roccaforte è libera.
5. I superstiti scappano nelle altre e danno l'allarme: ognuna arriva a 150 nemici in più.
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

**Il boss** cresce col tempo: 50% della vita fino a 8:00, 100% a 20:00; danno dal 70% al 100%. Ogni vena della tana chiusa gli toglie l'8%. Premendo E alla tana si chiede conferma, perché non si torna indietro.

**Le attività.** Ogni partita ne mette 14 in 21 posti possibili.

| Attività | Cosa si fa | Nemici | Cosa dà |
| --- | --- | --- | --- |
| Branco in fuga | Si fermano gli inseguitori di creature ancora sane | 60 | Il branco combatte col domatore finché cade |
| Élite vagante | Si butta a terra; se due si incontrano si azzuffano | 30 | Il patto |
| Vena della tana | Si spacca una radice difesa dall'orda | 100 | Boss −8% di vita |
| Pietra dormiente | Ha il segno di un elemento: si sveglia con una tecnica di un altro | 40 | La reazione di quella coppia, enorme |
| Nido assediato | Si tiene un cerchio largo per 30 secondi | 120 | Una passiva in più a un mostro |
| Colonna di rinforzi | Si intercetta per strada | 150 | Una carta, e i rinforzi non arrivano |
| Un lavoro per loro | Si manda un mostro e si riparte | – | Secondo l'elemento |
| Prova del domatore | Una sfida breve sul Focus | 20 | Una mossa potenziata |

Mai più di una chiamata alla volta ("un branco è circondato a est"), e ignorarla costa solo il premio.

**In sella.** Fuori dalle roccaforti il domatore sale su un suo mostro e va al doppio (12 unità al secondo). Quel mostro intanto non attacca.

**"Vai tu!"** Un mostro va a fare un lavoro da solo e torna dopo 30 secondi. Dalla riserva non costa niente, dal campo si combatte con uno in meno. Fuoco brucia un groviglio (forziere), Acqua pulisce una pozza (cura), Terra scava un filone (esperienza doppia lì), Natura fa rifiorire (Focus), Aria scopre la mappa, Fulmine carica un parafulmine (il prossimo fulmine cade dove si vuole), Metallo rompe una gabbia (una creatura combatte con te), Corruzione si infila in una vena (boss più debole).

**Il temporale** attraversa la mappa in dieci minuti e torna indietro. Sotto le nuvole cadono fulmini segnati a terra, che colpiscono anche i nemici, e l'esperienza vale doppio.

## 3. La crescita va rifatta

Più nemici vuol dire più esperienza. Con circa 3600 nemici battuti la partita automatica arriva al livello 19 del giocatore, e a mostri di livello 12-22: oggi lo stadio 3 arriva al più tardi al 12. Il livello del giocatore va bene così (una scelta al minuto, circa). L'esperienza dei mostri va invece allungata, o a metà partita sarebbero tutti allo stadio 3 e il premio del Cerchio di pietre non servirebbe più.

## 4. Il piano: tre prove

Dopo ogni prova decide Davide se andare avanti. Tutto in una demo a parte, che si apre dal menù della squadra: il gioco normale non cambia, e se non piace si toglie.

**Prova 1, la terra e il fronte.** Domanda: *consumare un esercito è divertente?*

| Passo | Cosa si fa | Come si vede che va |
| --- | --- | --- |
| **B1** | La demo, la mappa grande con tre roccaforti (Cerchio, Quercia, Fonte) e la tana, sul radar; la sella | Si gira tutta la brughiera senza annoiarsi |
| **B2** | Gli eserciti: numero, rimpiazzi, chi esce dal bordo, colonne e pattuglie. Misura dei nemici battuti al secondo | Il numero scende e non risale da solo |
| **B3** | Guardiano al 20%, roccaforte libera, allarme alle altre | Si liberano tre roccaforti, coi patti |
| **B4** | I tre premi e la crescita ricalibrata | Ogni premio funziona anche se non serve |
| **B5** | Tana, boss che cresce, arrivo a 20:00; prova generale | Si entra presto e tardi: due boss diversi |

**Prova 2, la vita.** Branco, élite vagante, vena, pietra dormiente; le ultime due roccaforti. **Prova 3, il tema.** Il temporale e "Vai tu!", poi le altre attività una alla volta. I passi delle prove 2 e 3 si scrivono quando la prova prima è piaciuta.

## 5. Cosa si è guardato

- **Everything is Crab:** le creature si danno la caccia sulla mappa ([Rogueliker](https://rogueliker.com/everything-is-crab-review/)); dopo qualche partita stanca ([But Why Tho](https://butwhytho.net/2026/05/everything-is-crab-review/)).
- **PokeBonk:** ogni zona ha l'altare di un guardiano, le creature si indeboliscono e si prendono ([guida](https://pokebonk.gg/beginner-guide)).
- **Dynasty Warriors: Origins:** le basi cambiano la battaglia ([Game Rant](https://gamerant.com/dynasty-warriors-origins-review/)); correre fra le emergenze stanca ([GamingBolt](https://gamingbolt.com/dynasty-warriors-origins-review-a-compelling-reboot)).
- **Ravenswatch:** attività che indeboliscono il boss, boss anticipabile ([wiki](https://ravenswatch.wiki.gg/wiki/Locations)).
- **Elden Ring Nightreign:** terreno fisso, luoghi che cambiano ([guida](https://itemlevel.net/elden-ring-nightreign-complete-limveld-map-guide/)).
- **Temtem: Swarm:** difendere le uova può annoiare ([games.gg](https://games.gg/temtem-swarm/guides/temtem-swarm-before-you-play/)): qui 30 secondi, in un cerchio largo.

Scartati: più ambienti nella stessa mappa (Davide), un esercito unico per tutta la mappa e la sola aggiunta di nemici a schermo (Davide ha scelto gli eserciti per roccaforte), una barra del morale (un'altra cosa da guardare).

## 6. Note per chi costruisce

- **File.** Script in `scripts/zones_spike/`, numeri in `data/config/zones_spike.tres`, scena `scenes/tests/test_zones_spike.tscn`, sul modello di `scripts/linked_spike/linked_test.gd`.
- **Mappa.** Il lato è `size` in `data/config/arena.tres` (la demo usa una copia); le colline della brughiera sono un `TerrainData` nuovo. I posti vanno ricontrollati in piano quando le colline ci sono. Fps da rimisurare sul PC di Davide.
- **Eserciti.** L'esercito è un contatore: in campo esistono solo i nemici vicini al domatore, creati con `spawn_requested`. Una versione di prova di `RunSystem` tiene i vivi al numero voluto e scala il contatore coi battuti. L'orda oggi non toglie chi resta lontano: serve, e chi viene tolto così non conta come battuto. Serve anche sapere a quale esercito appartiene un nemico.
- **Guardiano.** `Horde.on_elite_requested` lo fa nascere fuori dallo schermo: qui nasce nella roccaforte, con vita e danno moltiplicati. La vita massima è per specie (`_kind_max_hp`), quindi serve una versione di prova dell'orda.
- **Evoluzione.** `EvolutionSystem` evolve chi è nella sua fila d'attesa: il premio ce lo mette, il resto è quello di oggi. Se sono tutti allo stadio 3: +2 livelli a uno.
- **Mosse.** `MovesSystem` ricorda le rifiutate (`refused_moves`) ma non le sostituite: vanno segnate da `move_learned` e confrontando `techniques_changed`, perché `Squad._give_signature` toglie una mossa senza quel segnale. Se non ce ne sono, si sceglie fra 3 che può imparare. Schermate con `ChoicePoster`, `ChoiceHeader` e `ChoiceRibbon`.
- **Fonte.** `MonsterHealth.on_monster_healed` salta chi è KO e chi è in riserva: serve una strada sua.
- **Pausa.** Una scelta ferma il gioco passando dal Tempo. `choosing_changed` è solo la sua risposta: la richiesta è una delle funzioni `on_..._changed`, e due pause non devono sovrapporsi.
- **Duello.** `DuelGate` salta il duello se la partita è dentro un'altra scena: qui invece deve partire. La forza del boss passa da `DuelSetup` con due moltiplicatori che di norma valgono 1. Finito il duello si torna alla demo: oggi `boss_duel_run` torna sempre a `main.tscn`. Dalla prova 2, anche il Focus massimo della Cresta (nel duello oggi è fisso, `focus_max` in `duel.tres`).
- **Branco (prova 2).** Le creature evocate (`SummonSystem`) sanno già seguire il domatore, ma durano pochi secondi e non hanno vita.
- **Terreno.** Quello che si disegna a terra prende il campo `terrain` e la quota da `TerrainData.ground`.
- **Per togliere la demo:** la cartella e i suoi file, il pulsante in `squad_select`, il tasto in `project.godot` e le aggiunte a `DuelGate`, `DuelSetup`, `DuelSystem` e `boss_duel_run`.

## 7. Cosa comporta l'ok

- È un lavoro **fuori dalla fase 3**: serve un'eccezione di Davide, come per la mappa e la telecamera. L'arte della fase 3 aspetta.
- È più grande della prima versione. L'ok vale per la **prova 1** (B1-B5); le altre due si approvano dopo.
- Se entra nel gioco vero cambiano in `DESIGN.md`: durata, scaletta delle ondate e degli élite, evoluzione, esperienza dei mostri, boss sempre uguale.
