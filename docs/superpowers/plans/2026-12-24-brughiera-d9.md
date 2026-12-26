# Brughiera D9: i passaggi "Vai tu!"

Progetto: `docs/PIANO_OSTACOLI.md`, sezione 4, e `docs/PIANO_ZONE.md` ("Vai tu!"). Nono pezzo della prova 3, chiesto da Davide il 2026-12-24 ("Unisci e fai i passaggi").

**Decisioni di Davide (2026-12-24, risposte a scelta):**
- Se più mostri possono andare, parte prima chi è in riserva.
- Se si è mandato uno del campo e gli altri cadono tutti, torna di corsa a combattere: niente premio, il passaggio resta lì, la partita va avanti.

1. Dati: `Kind.PASSAGE` fra le attività, tre `ZonesPassageData`, sorteggio in `zones_draw.gd`.
2. Regole: `ZonesPassages` (chi va, il viaggio, il masso, i premi), solo a segnali.
3. Il mostro via: posto tenuto in `ReserveSystem`, campo che si accorcia in `Squad`, duello con `DuelGate.on_away_changed`.
4. Premi: cura, carta regalata (`ProgressionSystem.on_card_gifted`), mossa scordata.
5. Disegno, scritte, mappa grande.
6. Prove, foto, partita automatica, documenti.

**Scelte di Claude, da giudicare giocando** (numeri in `ZonesConfig`, gruppo "Passaggi", e in `PASSAGES` di `tools/moor_data.py`):
- Due per partita, di tipo diverso e con dentro cose diverse. Uno dei due la squadra di partenza lo sa sempre fare.
- Si manda con **E** da vicino (5 unità). In basso si legge chi va, quanto sta via e cosa c'è dentro; se nessuno può, chi servirebbe. A sinistra, fra quanto torna.
- I 15 secondi sono di gioco: nel Focus vanno piano, e nelle schermate si fermano.
- Un solo mostro via per volta. Mai uno a terra, mai l'ultimo in piedi. Quello che si cavalca va solo se non c'è nessun altro.
- Chi è via tiene il suo posto: un patto non glielo prende, non si può scambiare, e se comincia la battaglia della tana o il boss torna subito.
- **Cura:** come il premio delle roccaforti; se state tutti bene non parte e resta lì. **Carta:** una scelta di carta come a un livello, senza salire. **Mossa:** solo mosse scordate di chi è in campo; se non ce ne sono, o si preme Esc, una carta al suo posto.
- **Masso:** 40 nemici stanno sotto, a valle. Parte due secondi e mezzo dopo che il mostro è arrivato, corre per 34 unità, toglie 14 e li fa volare. Non tocca domatore e mostri. In fondo si spacca.
- Nel quarto infestato il premio in più è un livello a tutta la squadra.
- La chiamata ("C'è un cunicolo a est") arriva solo per i passaggi che la squadra adesso sa fare. Sulla mappa grande è acceso chi si può fare.
- Lo stesso codice di prima dà la stessa partita, più i due passaggi (può cambiare il giro degli élite vaganti).
