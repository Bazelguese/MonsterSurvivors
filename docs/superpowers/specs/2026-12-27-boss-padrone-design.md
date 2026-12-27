# Il Padrone: progetto

**Stato: approvato da Davide il 2026-12-27** ("Incredibile bravo, continua pure"). **P1 è approvato** ("Corpo ok, fai P2"). **P2 è approvato** ("Movimenti ok"). **P3 è fatto, nel duello di prova, e aspetta il suo giudizio.** Video: `docs/bozze/padrone/padrone_duello.mp4` (il duello), `padrone_movimenti.mp4` (i movimenti) e `padrone_corpo.mp4` (il corpo); la prova della testa di prima: `testa_padrone.mp4`.

## Perché lui
È l'unico boss che è una creatura domata, in un gioco sulle creature, e la lettura di Davide (`docs/TEMI_BOSS.md`) gli dà una storia che si vede dal corpo. Il Coro resta un candidato valido: ha già il corpo (C1).

## Chi è
Una creatura che per anni ha aspettato un "bravo" da un domatore che guardava solo sé stesso. Alla fine l'ha divorato e ne ha preso il posto: cappotto, sciarpa, faccia. Che l'abbia divorato si intuisce, non si mostra.

## La regola di qualità
Davide: "i modelli 3d non possono presentare errori o cose che renda chiaro che sia fatto in modo dozzinale". Per questo:
1. **Una pelle sola.** Niente pezzi infilati uno nell'altro. Vestiti, faccia e lacci sono oggetti a parte, appoggiati.
2. **Zero incastri**, contati da un controllo e non a occhio, in ogni posa e poi in ogni movimento.
3. **Si guarda da tutti i lati.** Il giro completo ha trovato il collo che bucava la sciarpa da dietro: dalle foto davanti non si vedeva.
4. **Si guarda nel motore**, da vicino e alla distanza del gioco.
5. **Niente sangue:** le gengive sono marroni, non rosse.

## Il corpo
| Parte | Com'è |
|---|---|
| Testa della bestia | Teschio lungo da levriero, pelato, pelle tirata. Denti da persona piantati nelle gengive. Mandibola in due mezze, con la pelle che si tira in mezzo. Orecchie mozzate. |
| Faccia di lui | **Una faccia vera, strappata, non una maschera** (Davide, 2026-12-27): orecchie, rughe, borse sotto gli occhi, sopracciglia, ciglia, nei, attaccatura dei capelli, il bordo secco dello strappo. Senza sangue. Manca dalla bocca in giù: da lì esce il muso della bestia. Staccata si affloscia. **Gli occhi rossi che si vedono nei buchi sono quelli dell'animale, mai della maschera** (Davide, 2026-12-27). |
| Vestiti | Un cappuccio alzato che copre collo, orecchie e lacci: all'inizio deve sembrare **un uomo con un lungo muso** (Davide, 2026-12-27). Cappotto troppo piccolo, che deve sembrare **un capo cucito vero** (Davide, 2026-12-27), dello stesso panno del cappuccio. Sciarpa ocra della stessa famiglia di quelle del domatore e de L'ultimo domatore (Davide, 2026-12-27): **era del suo padrone** (Davide, 2026-12-27), resta anche a quattro zampe. |
| Corpo | Schiena curva, braccia fino ai ginocchi, zampe dietro da bestia. In piedi e a quattro zampe ha le stesse ossa, ma è scolpito due volte (scelta di Claude): così ogni posizione è disegnata apposta, col cappotto che a quattro zampe si spacca sulla schiena. Il cambio avviene quando cade il cappuccio. |

## I momenti
| Momento | Cosa si vede |
|---|---|
| Aspetta | In piedi male, ondeggia. Ogni tanto si liscia la faccia di lui, col palmo. |
| L'ordine | Tende la mano, aspetta, si guarda attorno. Nessuno risponde. |
| Metà vita | Afferra la faccia di lui, tira a strappi, se la trova in mano: sotto c'è il teschio della bestia, con gli occhi rossi scoperti. La guarda un attimo, poi crolla a quattro zampe e il cappotto si spacca. La faccia gli resta appesa al collo: lo odia e non se ne libera. (Il cappuccio non cade sulle spalle, come diceva il progetto: se ne va coi brandelli. Scelta di Claude.) |
| A terra | Si sdraia dando le spalle alla faccia. |
| Vinto | Prova a rimettersela, non ci riesce, la posa davanti a te. Si accuccia e aspetta un ordine. |

La regola di combattimento ("ti imita") resta quella di `docs/PROGETTI_BOSS_QUARTA_SERIE.md`. Si progetta nei numeri prima di P4.

## Peso
**Low-poly come L'ultimo domatore** (Davide, 2026-12-27: "non è in lowpoly come l'altro"; la prima testa, 13.700 triangoli col rilievo, era fuori stile). Piani netti, nessun rilievo, crepe e ombre disegnate a pixel. Intero è 5.300 triangoli in piedi e 5.172 a quattro zampe (se ne vede uno per volta). L'ultimo domatore è 5.000: il massimo per lui è 6.000.

**Da non confondere con L'ultimo domatore**, che ha già cappuccio, volto pallido e sciarpa ocra: lo distinguono il muso, le gambe da bestia nude e la faccia umana colorata.

## Passi, uno alla volta, dopo ognuno il giudizio di Davide
- **P1, il corpo (fatto il 2026-12-27):** intero, in piedi e a quattro zampe, nella vetrina, con lo scheletro e il controllo degli incastri.
- **P2, i movimenti (fatto il 2026-12-27):** in piedi fermo, si liscia la faccia, ordine, camminata, colpito, caduta, a terra, si rialza, metà vita; a quattro zampe fermo, camminata, corsa, colpito, caduta, a terra, si rialza, fine. Nella vetrina, coi tasti 1-8 e 0.
- **P3, il duello (fatto il 2026-12-27, solo nel duello di prova):** Davide ha rimandato il posto ("Ci pensiamo poi") e ha scelto "Padrone nel duello": tasto B, poi Tab. Vita, elementi e attacchi sono quelli di Rampasso, in prestito. Colpisce buttandosi addosso con tutto il corpo: zampata, artigliata, morso, e da lontano sputa. A metà vita si strappa la faccia e combatte a quattro zampe.
- **P3, correzioni (2026-12-27):** Davide: "sembra piccolo", "le animazioni fanno ridere", "non guarda mai il bersaglio", "sono da rifinire le animazioni da attacco". Fra i due corpi di prova ha scelto "lunghissimo", con la testa più grande ("se viene sproporzionata va bene, purché resti inquietante e non esageratamente ridicola"). Rifatti: proporzioni (`tools/padrone_proportions.py`), tutti i movimenti (pesanti, testa bassa, niente voli), attacchi (carica, corpo che ci cade sopra, tempo di rialzarsi), sguardo sul bersaglio (`BossModel.watch`, misurato da una prova). **Aspetta il suo giudizio.**
- **P4, gli attacchi e la regola.**
- **P5, la tana.** Compresi i movimenti dell'ingresso (`arise`, `bow`, `leer`, `command`, `crush`, `stir`), che ha solo L'ultimo domatore.
- **P6, la prova generale.**

## Decide Davide
1. Se regge nel duello.
2. Quale dei quattro posti prende (rimandato da lui), prima di P4.
