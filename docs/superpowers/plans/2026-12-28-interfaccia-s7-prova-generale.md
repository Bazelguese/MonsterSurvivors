# Lo smalto, passo S7: la prova generale

*2026-12-28. "Va bene, fai S7" (Davide; S6 approvato con le stesse parole). Progetto: `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`.*

**Cosa si prova:** partite automatiche intere fino al duello in brughiera (Specialista, Cacciatore, Stratega: 3, 2 e 4 mostri), arena e canyon, coi menu aperti ogni tanto; partite fotografate con la telecamera a 20, 45 e 70 gradi; di notte, nella nebbia, con la luna rossa e davanti al gigante; tutte le prove delle schermate.

**Cosa ha trovato, e corretto:**
- *Opzioni:* la settima voce, "Avvisi" (arrivata con le notifiche), finiva fuori dallo schermo e sopra le istruzioni. Ora le strisce si stringono quante sono (`side_tallest` di `menu_stage.tres`), e la prova della pausa lo controlla.
- *Avvisi:* aprendosi, per un attimo il nastro era aperto e vuoto. Ora ogni riga compare appena il nastro le arriva sotto.
- *Scritte sul campo:* "Liv. N!" e il nome di chi si è evoluto avevano ancora il carattere di Godot. Ora sono in smalto.
- *Partita automatica:* `--class` e `--squad` vogliono i nomi (`stratega`, `colibri_vortice`), non i numeri; coi numeri ripiegava in silenzio sullo Specialista. **Nei passi S2-S6 le "tre classi" delle partite automatiche erano quindi sempre lo Specialista**; i casi con 2 e 4 mostri li coprivano solo le prove delle schermate. Ora un nome sbagliato la ferma, e le tre classi sono state giocate davvero qui.
- *Ostacoli:* i nomi dei due elementi sopra un ostacolo potevano finire sotto un avviso; ora si spostano come gli altri nomi sul campo.

- *Scena dell'evoluzione:* quando arrivava il boss non riceveva l'avviso (il segnale porta l'ora, lei non l'aspettava), quindi una scena in corso non si fermava. Il difetto era già sul ramo principale.

**Foto:** `docs/bozze/interfaccia/23_prova_generale/`.

**Visto e lasciato com'è:** nella scena di luce dell'evoluzione il nome del mostro è in un altro carattere (maiuscolo, bianco); quella scena l'ha approvata Davide così, quindi si cambia solo se lo dice lui.
