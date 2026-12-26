# Brughiera, pezzo C4: le quattro attività

*Regole approvate: `docs/PIANO_ZONE.md`, "Le attività". Chiesto da Davide il 2026-12-24 ("Unisci e fai le attività"): branco in fuga, élite vagante, vena della tana, pietra dormiente. Le altre quattro attività, gli eventi, i cimeli e gli ostacoli no.*

## Pezzi

1. **Dati**: `ZonesErrandData` (`data/zones_spike/errand_*.tres`), 30 posti calcolati da `tools/moor_data.py`, numeri nel gruppo "Attività" di `zones_config.gd`.
2. **Sorteggio** (`zones_draw.gd`): quali posti, che elemento, che creature, quali vene, i giri degli élite. Con un generatore suo: le mappe dei codici di prima non cambiano.
3. **Guardie** (`zones_war.gd`, `Kind.GUARD`): una banda ferma per attività, nello stesso tetto di 300 vivi.
4. **Regole** (`zones_errands.gd`, `ZonesErrands`): le quattro attività e le chiamate, solo a segnali.
5. **Branco** (`zones_pack.gd`, `ZonesPack`, che estende le creature evocate). **Élite vagante** e **pietra** nell'orda (`zones_horde.gd`).
6. **Vene**: vita del boss in `ZonesLair`, anelli in `DuelSetup.ring_ease`.
7. **Disegno** (`zones_errand_view.gd`, shader `moor_errand`) e **scritte** (`zones_errand_hud.gd`): cartello, mappa, radar, freccia della chiamata, mira.
8. **Prove**: gruppo `errands`, foto, partita automatica con `--errands`.

## Scelte di Claude (il progetto non le dice)

- Dodici attività per partita (3 branchi, 3 élite, 2 vene, 4 pietre): il 14 del progetto conta otto tipi.
- Si vedono tutte sulla mappa grande (M) dal primo secondo; sul radar solo quelle vicine e quella chiamata.
- Le chiamate: la prima dopo 45 secondi, poi una ogni 80, mai dentro una roccaforte. Scade da sola e non succede niente.
- Branco: sei creature di una linea. Fermati quattro inseguitori su cinque gli altri scappano. Da lì segue il domatore, anche al galoppo; ogni morso costa vita a chi morde. Nel duello non entra.
- Élite vagante: di un elemento che nessuna roccaforte ha. Cammina fra tre posti; più roccaforti libere, più vita ha. Da lontano sparisce ricordando le ferite. In una zuffa due élite perdono vita ma non muoiono: bisogna finirli.
- Vena: sei mosse che la toccano la spezzano, anche con le guardie ancora in piedi. Cuore = il boss perde il 15% di vita. Occhi = gli anelli del duello si stringono più piano (oggi: attacco speciale e colpo mortale).
- Pietra: chi le sta attorno prende il suo segno e subito il colpo della tecnica, così parte la reazione vera della coppia. Una volta sola. Mirando si legge quale reazione farebbe; una tecnica dello stesso elemento non la sveglia.
