# Eventi della brughiera, passo V4: Fuochi fatui, Cade una stella, La sfida

Piano del passo V4 di `docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md` (sezione 4). "Comincia il V4", Davide, 2027-01-02. Domanda: ci vai volentieri?

1. **Dati.** Tre `Kind` nuovi in `ZonesEventData` (`WISPS`, `STAR`, `CHALLENGE`), atto 1, righe in `EVENTS` di `tools/moor_data.py`; numeri nel gruppo "Fuochi, stella e sfida" di `ZonesConfig`. Fuori dal Bosco (`wood_data.py`).
2. **Fuochi fatui.** `ZonesWisps` (la scia, i tre bivi, l'imboscata, le tre creature e la scelta) e `ZonesWispsView` (fiammelle in un MultiMesh solo, le tre che dormono con le loro ossa). Chi si sceglie entra dal patto, senza offerta: `PactSystem.on_gift_offered`, poi solo le mosse d'inizio.
3. **Cade una stella.** `ZonesStar` (ombra, conto, impatto) e `ZonesStarView` (il masso che cade, il cratere che resta). L'orda: quanti ce ne sono dentro, e chi schiaccia.
4. **La sfida.** `ZonesChallenge`: chi è sfidato, chi guarda, com'è finita. L'orda: il cerchio che guarda e lo sfidante. Gli altri mostri stanno fermi sul bordo (stesso meccanismo di chi è preso, V3); niente All-Out, niente sella; l'élite mira solo lo sfidato.
5. Regista, scritte, mappa, prova (`events_wisps`, `events_star`, `events_dare`), foto, partita automatica, documenti.

Casi da guardare: posto in squadra che sparisce a metà; un patto aperto mentre si sceglie; lo sfidato va a terra, in riserva, evolve; chi guarda entra dalla riserva a metà; si scende nella tana; F10; pausa; Focus aperto quando cade la stella; nessuno che possa portare il domatore.
