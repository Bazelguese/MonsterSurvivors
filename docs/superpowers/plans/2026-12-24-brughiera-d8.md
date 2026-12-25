# Brughiera D8: gli ultimi due ostacoli

Progetto: `docs/PIANO_OSTACOLI.md`, sezioni 3 e 5, già approvato da Davide ("Sì, così reggono", 2026-12-22). Ottavo pezzo della prova 3, chiesto da lui il 2026-12-24 ("Comincia gli ostacoli"). La vita tolta è il 25%, come per gli altri (sua decisione).

1. Dati: `Kind.MARSH` ed `EYE`, quattro terreni nuovi in `tools/moor_data.py`.
2. Regole: la scossa e lo sguardo in `ZonesObstacles`, applicati dall'orda; telecamera più lontana nell'aria pulita.
3. Disegno: pozza, vesciche e miasmi; pietra ritta con l'occhio che segue il domatore; quattro terreni nello shader; due simboli.
4. Sorteggio: tutti e quattro i tipi, più uno doppio.
5. Prove, foto, partita automatica, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `GROUNDS` di `tools/moor_data.py`):
- **Acqua pulita:** ferisce tutti i nemici, 0,4 al secondo.
- **Aria pulita:** i nemici fanno il 35% di danno in meno e la telecamera guarda il 18% più da lontano finché il domatore è nell'arena.
- **Campo carico:** ogni 5 secondi una scossa parte dalla pietra e attraversa l'arena: 2 danni e mezzo secondo fermi a chi la incontra.
- **Sguardo voltato:** uno spicchio di luce va e viene in 9 secondi; chi ci finisce va alla metà della velocità, fa metà danno e perde 1,5 al secondo.
- La Palude sta fra i nemici, dove stanno i Rovi; l'Occhio verso il bordo, dove sta la Rupe.
- Finché sono in piedi miasmi e occhio si vedono e basta: proteggono l'orda come gli altri due, tenendole la vita piena.
- Nelle frasi la Pietra con l'occhio si chiama "l'Occhio", per non confonderla con la pietra dormiente delle attività.
- **"In almeno una delle cinque no"** adesso vale sempre con due o tre mostri di un elemento. Con lo Specialista, che ne ha quattro, può capitare di saperli rompere tutti.
- Lo stesso codice di prima dà ostacoli diversi da prima.
