# L'élite battuto torna piccolo

**Chiesto da Davide il 2026-12-28:** "la sequenza dove quando viene battuto l'elite poi torna allo stadio base, non ci metterei molta enfasi da isolarlo come momento ma dovrebbe comunque essere animato". Quando: **"Appena battuto"** (scelto da lui, contro "solo col patto").

**Non è una guarigione** (Davide, dopo la prima versione: "mi sembra un po' banale, il colore deve essere un altro, lui mica viene sanato torna solo al primo stadio"). Scelte sue: **si strizza a colpi**, come un cuore, e il piccolo è **ancora corrotto**.

**A cosa serve:** battere un élite gli toglie la forza che lo teneva grande. Chi c'è sotto si vede davvero solo col patto: è il patto che lo salva.

## Come si vede
Tutto nel tempo della partita: niente telecamera, buio o schermate.

1. **Cade** (come prima), viola.
2. **Si strizza** (1,35 s): due battiti. A ognuno si gonfia, si accartoccia verso il cuore diventando nero col bordo lilla, sputa fumo viola e si riapre di uno stadio più piccolo; intanto si raddrizza a strappi. Gli occhi rossi restano sempre accesi.
3. **Il piccolo è lì**, viola e con gli occhi rossi: ringhia e aspetta. Da qui partono gli 8 secondi del patto.
4. **Patto:** il viola si stacca dal basso a brandelli, gli occhi rossi si spengono per ultimi, tornano i suoi colori; esulta e corre al suo posto. Se va in riserva corre dal domatore e svanisce.
5. **Senza patto:** finito il tempo scappa, ancora corrotto. Niente sbuffo.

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

## Come tornare piccolo: le tre strade viste con Davide
- **Si strizza a colpi (scelta):** si vedono tutti gli stadi, ed è un movimento solo suo.
- **Si scioglie** in una pozza da cui si alza il piccolo.
- **Un guscio che si spacca** e il piccolo che striscia fuori: niente stadi in mezzo.

## Pezzi
- Numeri: `data/config/elite_return.tres` (`EliteReturnConfig`). Vuoto nell'orda = come prima (così restano le vecchie scene di prova).
- Regole e tempi: `scripts/systems/horde.gd` (`elite_returning`, `elite_body_left`, `elite_returned`).
- Disegno: `EliteReturn` (`scripts/systems/elite_return.gd`) e una `ReturnFigure` (`scripts/ui/return_figure.gd`) per élite.
- Prova: `scenes/tests/test_elite_return.tscn`.
