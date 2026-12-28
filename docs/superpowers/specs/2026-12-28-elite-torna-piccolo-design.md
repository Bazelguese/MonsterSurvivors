# L'élite battuto torna piccolo

**Chiesto da Davide il 2026-12-28:** "la sequenza dove quando viene battuto l'elite poi torna allo stadio base, non ci metterei molta enfasi da isolarlo come momento ma dovrebbe comunque essere animato". Quando: **"Appena battuto"** (scelto da lui, contro "solo col patto").

**A cosa serve:** battere un élite lo libera dalla corruzione. Si vede chi c'era sotto, e lo si incontra prima di stringere il patto.

## Come si vede
Tutto nel tempo della partita: niente telecamera, buio o schermate.

1. **Cade** (come prima), ancora viola.
2. **Il viola si stacca** (0,65 s): brandelli scuri salgono via, sotto torna il disegno vero; gli occhi rossi si spengono per ultimi.
3. **Rimpicciolisce** (0,75 s): resta una sagoma chiara che scende di uno stadio alla volta e intanto si rimette in piedi. Una nota più bassa a ogni passo.
4. **Il piccolo è lì**, coi suoi colori: si scuote, poi aspetta guardando il domatore. Da qui partono gli 8 secondi del patto, con "TI ASPETTA" al posto di "SCONFITTO".
5. **Patto:** esulta e corre al suo posto. Se va in riserva corre dal domatore e svanisce.
6. **Senza patto:** finito il tempo fa un saltello e scappa via, libero. Niente sbuffo.

## Regole
- Gli 8 secondi si contano da quando è piccolo: il tempo per il patto non si accorcia.
- Il patto si può aprire solo da allora.
- Se il mostro nuovo ha già il livello per evolvere, evolve dopo essere arrivato, con la sua scena.
- Chi col patto arriva già cresciuto (Raduno, Colosso) si ferma allo stadio con cui arriva.
- Vale per tutti gli élite: arena, canyon, brughiera, guardiani, creature delle tracce.

## Modi considerati
- **Una controfigura con le ossa sopra l'orda (scelto):** l'orda tiene tempi e regole, un pezzo a parte disegna. Il piccolo respira, esulta e corre davvero.
- **Cambiare specie al nemico dentro l'orda:** meno codice, ma l'orda non ha ossa: resterebbe un cartoncino fermo.
- **Riusare la scena dell'evoluzione al contrario:** ferma la partita, proprio quello che Davide non vuole.

## Pezzi
- Numeri: `data/config/elite_return.tres` (`EliteReturnConfig`). Vuoto nell'orda = come prima (così restano le vecchie scene di prova).
- Regole e tempi: `scripts/systems/horde.gd` (`elite_returning`, `elite_body_left`, `elite_returned`).
- Disegno: `EliteReturn` (`scripts/systems/elite_return.gd`) e una `ReturnFigure` (`scripts/ui/return_figure.gd`) per élite.
- Prova: `scenes/tests/test_elite_return.tscn`.
