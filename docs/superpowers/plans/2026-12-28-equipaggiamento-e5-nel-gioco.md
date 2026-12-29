# E5: l'equipaggiamento a pezzi nel gioco

Aspetta l'ok di Davide. Progetto: `docs/superpowers/specs/2026-12-26-set-domatore-design.md`, "L'equipaggiamento a pezzi".
`[D]` = deciso da Davide, `[P]` = proposta di Claude.

## Cosa cambia per chi gioca

Oggi il domatore si veste con tre pezzi grossi (testa, mani, vestito). Dopo: corpo base, mani e viso nuovi, e cinque posti (testa, spalle, busto, braccia, gambe) con 22 pezzi che si mescolano. Si vedono dappertutto: partita, sella, duello, menu.

## Decisioni

- `[D]` **Ogni classe parte col suo vestito intero**, come oggi: Cacciatore cappello, Specialista capo scoperto, Stratega cappuccio (2026-12-28).
- `[D]` **Prima i pezzi si indossano soltanto:** tutti e 22 aperti nel guardaroba. Trovarli in partita è un progetto a parte, subito dopo.
- `[D]` **I nove set non ancora divisi si nascondono** dal guardaroba; restano nel progetto e tornano man mano che si dividono (E2-E4, fermi).
- `[P]` Ogni posto è sempre pieno; solo la testa può restare scoperta. Quindi nel guardaroba: testa 6 scelte, spalle 5, busto, braccia e gambe 4.
- `[P]` Anche cappello, cappuccio, bavero e mantellina si danno a qualunque classe. Con chi si gioca lo dice il colore della sciarpa, come già oggi quando la testa non è quella della classe.
- `[P]` Nessun effetto sulle regole e niente salvataggio su disco: si decidono col progetto di come si trovano.

## Il punto difficile

Un pezzo non è sempre uguale: la manica di una giacca è più magra sotto una mantella, i capelli si schiacciano sotto il cappello, la tuta del Palombaro mostra la vita alta se sopra ha la giacca di un altro. Oggi lo decide il forno, che fa un modello intero per ogni combinazione; le combinazioni sono 1920.

Tre strade:

| Strada | Pro | Contro |
|---|---|---|
| Sfornarle tutte | Nel gioco non c'è niente da montare | 1920 modelli coi loro tessuti: troppo spazio, e ogni set nuovo le moltiplica |
| Pezzi sempre uguali | La più semplice | Tornano i difetti già corretti: capelli che bucano, maniche che spuntano, cinture doppie |
| **Pezzi con le loro versioni** `[P]` | Il gioco monta quello giusto da pochi file; un set nuovo aggiunge solo i suoi | Va controllato che il montaggio dia la stessa figura del forno |

Si fa la terza: il forno trova da solo da quali vicini dipende ogni pezzo e ne scrive solo le versioni davvero diverse. Il montaggio in una figura sola con un foglio solo c'è già (`TamerOutfit`): si allarga da quattro pezzi a sei.

## Passi

Uno alla volta, dopo ognuno video e giudizio. **Si unisce al ramo principale solo alla fine**, così il gioco non resta mai vestito a metà.

### E5a. Il camerino (fatto il 2026-12-28; giudizio, 2026-12-29: "Molto belli")

- Forno: `tamer_gear.py` scrive in `art/tamer/gear/` e `data/tamer/` corpo e pezzi con le loro versioni.
- Gioco: `TamerPieceData` coi cinque posti e le versioni (per quali vicini vale ognuna), `TamerOutfit` a sei pezzi.
- Una scena di prova dove si cambia un posto per volta o tutto a caso. La partita non cambia.
- Da sistemare qui: la giacca del Palombaro che tocca per un istante le falde del Corvo cadendo.
- **Prove:** la figura montata dal gioco ha gli stessi triangoli di quella fatta intera dal forno, per i vestiti interi e per un campione di mescolati che contenga ogni coppia di pezzi vicini; tutti i movimenti senza stoffa bucata su ogni coppia busto-gambe e spalle-braccia; quanto ci mette a vestirsi.
- **Lui vede:** un video col domatore che si cambia a caso, fermo e in corsa.
- **Com'è venuto:** il forno è un file suo, `tools/gear_bake.py`; nel gioco i pezzi sono `GearPieceData` e li monta `GearOutfit`, accanto a quelli del guardaroba di oggi, che così non è stato toccato (in E5b ne resta uno solo). Il foglio di tessuto è 2048 x 1024. Il confronto col forno è su 249 figure, polsi, gomiti e collo su tutte le 1920, la stoffa su 33 figure in cui ogni pezzo incontra ogni pezzo degli altri posti. Al più 10.562 triangoli (oggi 2.700-4.700): gli fps si misurano in E5c.

### E5b. Il guardaroba e la partita (fatto il 2026-12-29; giudizio sulle inquadrature rifatte: "Inquadrature ok, fai E5c")

- **Il guardaroba c'è già e non si rifà** (Davide, 2026-12-28: "C'è già il guardaroba, controlla"): è la sartoria nella via delle botteghe, approvata da lui in un'altra chat (PR 217, unita il 2026-12-28). Restano luogo, luce, telecamera senza stacchi, bande nere, lame, nome grande, tasti. Si aggiunge solo:
  - **due lame:** da "tutto, testa, mani, vestito" a "tutto, testa, spalle, busto, braccia, gambe" (`ROWS` di `WardrobeBoard`; le lame vanno strette o avvicinate, perché sotto c'è il nome);
  - **due inquadrature** in `data/config/wardrobe_stage.tres`: quella delle mani diventa braccia, quella del vestito si divide in busto e gambe, nuova quella delle spalle, da dietro la spalla (sono dati, `WardrobeShot`);
  - **la fila in basso**, con le sole scelte del posto che si guarda (4-6; con "Tutto" i set interi), quindi con i rombi più grandi. Dentro, il ritratto del pezzo e non sempre il volto.
- La PR 217 è nel ramo principale: si può cominciare appena Davide ha giudicato E5a.
- `TamerLook` passa a cinque posti; vestito di classe, scelto e mescolato diventano la stessa cosa, montata allo stesso modo. Si tolgono i modelli interi delle tre classi, se nessuno li usa più.
- Partita e sella col modello nuovo, prima schermata, titolo, pausa, bivacco, volto nel medaglione.
- **Prove:** guardaroba, prima schermata, domatore nella partita, sella con tutte le linee, pausa, bivacco, titolo.
- **Lui vede:** la sartoria filmata coi cinque posti, e una corsa nella brughiera con un domatore mescolato.
- **Com'è venuto:** i set intesi come abiti sono `GearSetData` (nomi, frasi e ritratti di ogni pezzo, da `tools/gear_pictures.py`), e in ogni posto il pezzo della propria classe sta per primo. Il lago delle domande è passato qui invece che in E5c, perché usava la stessa sciarpa del gioco; il duello si veste già dai pezzi, ma le sue prove restano in E5c. I modelli interi delle tre classi non li usa più il gioco: li tiene solo la vetrina, e si tolgono in E5c.

### E5c. Il duello, le scene e la prova generale (fatto il 2026-12-29; giudizio: "Unisci la pr, va bene"; restano gli fps sul PC di Davide)

- Duello: volto nelle caselle, presa del boss (la mano gli gira attorno ai fianchi: si misura con ogni busto e ogni gambe), vittoria, caduta.
- Ingresso e caduta del boss nella tana, lago delle domande (lì sta senza sciarpa), hub, Terra intatta, Bosco.
- La mano che fa da cursore sulla mappa: oggi è ricavata dai guanti vecchi, va rifatta su quelli nuovi.
- Via dal gioco i file vecchi di Corvo, Palombaro e Cervo (le ricette restano: servono ai pezzi).
- **Prove:** tutte quelle del duello che toccano il domatore, `--look` nella tana, mappa, lago, e una partita intera automatica fino al boss per ogni classe.
- **Sul PC di Davide:** gli fps con F1 in mezzo all'orda. Il domatore passa da circa 2.800 triangoli a 6.400-10.000. È una figura sola, quindi mi aspetto che non si senta, ma qui senza scheda video non si può misurare. Se pesa, la prima cosa da alleggerire è l'interno dei vestiti, che è fatto di facce doppie.
- **Com'è venuto:** la presa non ha avuto bisogno di cambi. La mano della mappa non si ricava più dal modello: la sforna il forno, con le stesse dita, e indica con l'artiglio o la radice che si indossa. I nove set da dividere restano nella forma vecchia, solo nel loro camerino.

## Cosa resta fuori

- Come si trovano i pezzi, cosa resta fra una partita e l'altra, le imprese: progetto suo, dopo E5.
- I nove set da dividere.
- La mano che si apre o si chiude nei gesti (oggi ha una posa sola).
