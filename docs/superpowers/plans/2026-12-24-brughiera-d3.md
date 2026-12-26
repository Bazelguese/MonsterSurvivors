# Brughiera D3: la Creatura rara

Progetto: `docs/PIANO_EVENTI.md`, atto primo. Terzo pezzo della prova 3, chiesto da Davide il 2026-12-24 ("Unisci e fai la Creatura rara").

**Decisioni di Davide (2026-12-24):**
- La passiva si sceglie fra tutte e sei quelle della sua linea, anche dello stadio 3, e a ogni evoluzione può tenerla ("Una fra tutte e 6, resta").
- Per prenderla va messa a terra, come un élite, prima che esca dalla mappa ("Metterla a terra").

1. `PactSystem`, `PactScreen`: la pagina "Quale passiva?" dopo il prezzo, solo per chi ha avuto `on_choice_granted`.
2. `Squad`, `EvolutionSystem`, `EvolutionScreen`: la passiva scelta arriva col mostro; a ogni evoluzione c'è la terza voce "Tieni".
3. Evento `RARE` in `ZonesEvents`: la strada, la corsa, vinto o perso.
4. `ZonesHorde.on_rare_wanted`: vicino al domatore corre nell'orda, con la sua vita.
5. Mappa grande, riquadro dell'evento, partita automatica, prove, foto, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `ZonesConfig`, `rare_*`):
- Venti secondi di avviso: la mappa grande (M) mostra tutta la strada, e freccia e colonna di luce segnano dove passerà più vicino (35-65 unità dal domatore).
- Corre a 10,5 al secondo: meno di chi galoppa (12), più di chi va in sella piano (8) o a piedi (6). Va dritta e non attacca nessuno.
- Ha il 70% della vita di un guardiano. Fermarla o stordirla la rallenta davvero, e fa guadagnare tempo. Se la si perde di vista continua a correre, con la vita che le è rimasta.
- È allo stadio 1, di una linea che la squadra non ha. A terra resta 20 secondi, più di un élite, perché chi insegue deve tornare indietro.
- Tre passive della Talpa funzionano solo dallo stadio 2, una della Tartaruga e due della Medusa solo dallo stadio 3, perché parlano di mosse che prima non hanno. Si possono scegliere lo stesso: la schermata lo scrive ("Fa effetto dallo stadio 3").
- Chi, evolvendo, prende un'altra passiva perde per sempre la possibilità di tenere quella di prima.

**Misurato** (partite automatiche che le vanno incontro in sella): con mostri a livello 7 presa 7 volte su 8, a livello 3 presa 3 volte su 4. Chi non le taglia la strada e la insegue da dietro quasi sempre la perde. Sono pochi casi: è un'indicazione.
