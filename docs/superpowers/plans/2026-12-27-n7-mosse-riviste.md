# N7: le mosse riviste, dall'Acqua alle firme

*Davide, 2026-12-27: "Continua smettila di chiedermelo". Gli elementi si fanno uno dopo l'altro senza fermarsi a ogni passo; il giudizio alla fine. Le regole sono nelle schede di `docs/nuovo_sistema/`: qui c'è solo come si costruiscono.*

**Per ogni mossa:** dati dell'orda, versione da duello, intervento (via se la scheda dice "Intervento: No": `attack_only`, e l'intervento di prima in `data/duel/help_samples/`), frase sulla carta (`TechniqueInfo`), alterazioni, prova, filmato se cambia quello che si vede. Un commit per elemento.

**"Lascia solo il segno"** = `leaves_element_state = false`. Ogni elemento tiene una sola mossa che lascia il suo stato: Sea Spray (rallentato), Tremor e Upheaval (sbilanciato), Spore Burst e Fairy Ring (indebolito), Sirocco (confuso), Ball Lightning (carico), Can Opener e Caltrops (armatura rotta), Miasma (corrotto).

## Pezzi comuni (campi di TechniqueData, mai `if` sul nome)

| Pezzo | Campi | Chi lo usa |
| --- | --- | --- |
| Più danno a chi ha già qualcosa | `prey_state`, `prey_bonus`, `prey_spends` | Water Jet (rallentato, stordito, fermo), Downdraft (confuso, lo consuma), Railshot (armatura rotta), Grave Burst (corrotto, lo consuma), Wither (fetta più grande) |
| Il segno o lo stato vale più volte | `mark_uses`, `state_uses` | Ripple (2 reazioni), Upheaval (3 cadute), Ball Lightning (2 scariche) |
| Lo stato solo finché si è dentro | `state_inside_only` | Fairy Ring, Caltrops |
| Il Focus che torna | `state_focus` | Flare, Skybolt |
| Protezioni e cure su chi si sceglie | `ally_target` | Bubble Guard, Ironclad |

## Elementi

- **Acqua:** Rogue Wave li ammucchia tutti in un punto; Downpour ha una nuvola che segue un nemico e passa al più vicino; Hot Spring cura e basta; Ebb Tide anche i mostri.
- **Terra:** Boulder Toss forte al centro; Ground Pound cresce col salto; Sinkhole tiene giù chi cade; Crystal Shower lascia cristalli che scoppiano alla caduta.
- **Natura:** Thorn Volley conta le cose in campo; Bramble Patch punge chi si muove e dura di più; Flytrap tiene fermo finché non si riapre.
- **Aria:** Headwind resta e frena chi avanza; Dust Devil cresce coi nemici dentro; Slipstream porta via il domatore; Wind Shear taglia due volte; Second Wind fa correre anche il domatore.
- **Fulmine:** Static Pulse lascia il mostro elettrico; Forked Lightning non conta i salti su chi ha uno stato; Flash Step forte se è la prima e passa le rocce; Overclock fa partire due volte la mossa dopo.
- **Metallo:** Bayonet Charge si ferma sull'élite; Tripwire aspetta un attimo.
- **Corruzione:** Contagion passa tutti gli stati; Shadow Brood dura di più per ogni nemico finito.
- **Corpo:** Feather Dart torna; Tail Sweep due colpi senza spinta; Rend riapre le ferite; Evil Eye raddoppia tutti gli stati; Eye Beam ignora le resistenze; Battering Ram apre il passaggio.
- **Firme:** Riposte forte se il domatore è appena stato colpito; la crepa di Fault Line si riapre con Undermine; Wing Frenzy tiene il battito al massimo; Ravage salta su chi scappa; le mire dicono l'area e il danno di adesso.
