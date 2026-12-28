# Il menù principale e i caricamenti

*2026-12-28. Chiesto da Davide: "Serve integrare nel gioco un menù principale che raccolga le modalità più la partita attuale e che faccia i vari caricamenti con schermate di loading". Proposta di Claude approvata lo stesso giorno ("La brughiera, procedi"); costruito e giudicato il 2026-12-28 ("Va bene, unisci"). È il passo F4 di `2026-12-27-schermate-mancanti-design.md`, con in più modalità e caricamenti; bozzetto `docs/bozze/interfaccia/9_titolo.jpg`.*

## Perché

- Le modalità erano nascoste dietro il tasto P della prima schermata.
- Ogni passaggio fra scene teneva lo schermo fermo. Misurato qui, senza scheda video: 1-7 secondi di lettura (brughiera 6), più il montaggio e il primo disegno.

## Come si vede

- **Titolo:** il tramonto della prima schermata, il domatore di spalle, la sagoma del boss con gli occhi accesi. Voci: Parti, Modalità, Opzioni, Esci dal gioco.
- **Modalità:** Arena da 10 minuti, Canyon, Da un mostro solo, Duello col boss, Visita l'hub, Guarda il canyon. Di quella guardata si legge una frase; quelle in prova sono segnate "in prova". I tasti di prima (V N O B H M) valgono ancora, anche dalla prima pagina.
- **Opzioni:** la stessa pagina della pausa.
- **Caricamento:** lo stesso tramonto, un mostro (il primo dell'ultima squadra, o uno a caso) corre verso il sole. Quanto manca al sole è quanto manca alla fine. Sotto, dove si va e un consiglio. Resta finché la scena è montata e i suoi disegni sono pronti.
- **Parti:** la brughiera si legge mentre si guarda il titolo. Se è pronta, sul tramonto non compaiono né mostro né scritte, a meno che il montaggio duri più di un momento.
- **Tornare al titolo:** Esc al primo passo della prima schermata, "Torna al titolo" nella pausa (Esci) e a fine partita; Esc da duello di prova, hub e vetrina.

## Cosa non cambia

- R e C ripartono subito, senza caricamento. Dalla partita al duello si passa come prima.
- Niente salvataggio a metà partita: "Continua" non c'è (è un lavoro a parte).
- Le regole di nessuna modalità.

## Strade guardate

1. **Una scena del titolo leggera, e una schermata di caricamento sopra a tutto (scelta).** Il titolo compare subito; la schermata sta fuori dalle scene, quindi resta mentre cambiano.
2. **Il titolo dentro la brughiera, sopra la prima schermata.** Nessuno stacco, ma il gioco si aprirebbe solo dopo aver letto tutta la brughiera, a schermo fermo: proprio quello che non si vuole.
3. **Schermata di caricamento con un'immagine ferma.** Più semplice, ma non dice quanto manca.

## Scelte di Claude, da correggere se non vanno

- Il duello finito nel canyon torna nel canyon, non più alla brughiera.
- "Esci dal gioco" chiude senza chiedere conferma: lì non c'è una partita da perdere.
- La musica del menù non ricomincia passando da titolo a caricamento a prima schermata.
- K e U (domande e "tutti i mostri", solo da soli) restano sotto P: sono comandi di quella prova, non modalità.
