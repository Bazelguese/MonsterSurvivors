# Brughiera D7: il quarto che cambia

Progetto: `docs/PIANO_EVENTI.md`, sezione 5. Settimo pezzo della prova 3, chiesto da Davide il 2026-12-24 ("Unisci e fai i quattro quarti").

**Decisioni di Davide (2026-12-24, risposte a scelta):**
- Infestato: raddoppia il premio di ogni attività.
- Incendio: brucia anche i mostri della squadra, che ci possono andare a terra.
- Allagato: ha lasciato decidere a Claude cosa vuol dire "bagnati".

1. Dati e sorteggio: `ZonesQuarterData`, quattro pezzi e quattro regole, `quarter` di `ZonesConfig`.
2. `ZonesQuarter` (dentro o fuori, annunci, scottature) e `ZonesFire` (dove brucia).
3. Orda: fiori, fuoco, salti del Fulmine. Eserciti: 200 nemici in più, pattuglie doppie. Attività: premi doppi.
4. Terreno e piante coi colori del quarto, fiamme, mappa grande, targhetta sotto il radar.
5. Partita automatica, prove, foto, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `ZonesConfig`, gruppo "Il quarto che cambia"):
- I quattro pezzi girano attorno alla Torre caduta e ognuno ha due o tre luoghi. Esce sempre un pezzo con almeno una roccaforte della partita. La Torre sta in mezzo e può essere a cavallo.
- "Erica in fiore" si chiama **Ginestra in fiore**: i fiori sono gialli, per non confonderla con la terra liberata, che è viola d'erica.
- **Ginestra:** ogni 5 nemici caduti spunta un fiore azzurro da 4 Focus, che appassisce in 14 secondi.
- **Incendio:** tre righe di fuoco con dei varchi vanno col vento a 1,5 unità al secondo (il domatore cammina a 6). L'erba si accende quasi tre secondi prima, e la scritta lampeggia. Scotta ogni mezzo secondo: domatore 5, mostri 6 (tolta la difesa), nemici 4, élite 4. I nemici bruciati contano come battuti. Chi è sottoterra o in riserva non si scotta. Col gigante si spegne.
- **Allagato:** il Fulmine salta ai nemici vicini, sei salti per una mossa e due per un attacco base, al 60% del danno. Gli altri elementi funzionano come sempre. Esce solo se all'inizio in squadra c'è un mostro di Fulmine, se no il quarto non farebbe niente.
- **Infestato:** doppie le pattuglie attorno alle sue roccaforti e le guardie delle attività. Branco da 12; la pietra scoppia due volte; l'élite dà anche un livello a tutti; la vena toglie anche l'8% di vita al boss (quella del cuore vale due volte).
- Lo stesso codice di prima dà la stessa partita di prima, più il quarto.
