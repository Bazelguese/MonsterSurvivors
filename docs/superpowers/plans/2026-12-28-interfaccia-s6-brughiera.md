# Lo smalto, passo S6: cimelio, premi, squadra offerta, conferma della tana

*2026-12-28. "Va bene, fai S6" (Davide; S5 approvato con le stesse parole). Progetto: `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`; bozzetti: `docs/bozze/interfaccia/15_mentre_giochi/H3_cimelio.jpg` e `H7_premio.jpg`. Squadra offerta e tana non avevano un bozzetto: le composizioni sono di Claude.*

**Cosa cambia:** solo chi disegna. Regole, segnali, numeri e tasti restano; in più si guarda con A/D (nelle liste W/S) o le frecce, e Invio prende.

**Le composizioni, tutte diverse fra loro e dalle altre:**
- *Cimelio:* medaglioni di pietra in riga; quello guardato è grande, gira davvero, ha dietro una scheggia di raggi; sotto, una targa con cosa fa nella partita e nel duello. Dal viandante, uguale con quelli che si hanno.
- *Premi:* una figurina alta per mostro, col nome su una lama che la attraversa. Chi evolve si vede già com'è dopo, con quello di adesso piccolo in un angolo. Per le mosse scordate la figurina scelta resta a sinistra e accanto ci sono le mosse. Un posto in più: due figurine, campo e riserva.
- *Squadra offerta:* schermo tagliato in tre fette storte, quella guardata si allarga; sotto, sul nero, tutto quello che se ne sa; in fondo i posti della squadra.
- *Tana:* lo schermo è una bocca coi denti e il boss ci sta dentro; ai lati "Entra adesso" e "Non ancora" coi numeri uno di fronte all'altro. Guardando "Entra" i denti si chiudono. Col Seme testardo, una gemma per segno.

**Pezzi nuovi:** `EnamelBoard` (la base: strati, scelta guardata, mouse, tasti), `ZonesRelicBoard`, `ZonesPrizeBoard`, `ZonesOfferBoard`, `ZonesLairBoard`; in `MoveSlab` la riga e i testi delle mosse d'inizio, comuni col patto.

**Prove:** nuova `test_moor_choices` (50 controlli: ogni cimelio, mostro, passiva, premio, mossa, boss e vena); `test_choice_tour -- --only=prize|relic|lair|offers` nella brughiera vera; `test_zones_checks`, `test_zones_squad`, `test_relic_models` aggiornate.

**Scelte di Claude, da giudicare:** la bocca coi denti per la tana; le tre fette per "Chi ti segue?"; quello che si sa del boss sta sotto di lui e non più fra i numeri; via "clic o tasti 1-3" dai titoli, perché i tasti sono scritti sulle gemme.

**Corretto strada facendo:** la seconda statistica dell'indole, a pari valore, cambiava da una volta all'altra; "Forte contro ." per chi non batte nessuno; certe frasi dei cimeli dal viandante, con più di tre, non dicevano la regola del duello.
