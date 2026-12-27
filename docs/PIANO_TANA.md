# La tana del boss: il gigante

*2026-12-22. Chiesta da Davide. Completa `docs/PIANO_ZONE.md`. L'idea del gigante l'ha scelta lui; **le regole qui sotto le ha approvate lo stesso giorno**, dopo aver visto un video di prova ("Sì, approvo il gigante"). I numeri sono segnaposto. **La parte "prova 2" (gigante, zampata, apertura, caduta, duello col boss a terra) è costruita: pezzo C3, 2026-12-24**; scelte fatte costruendo in `docs/superpowers/plans/2026-12-24-brughiera-c3.md`. **Gli altri due colpi, la rabbia e lo sbucare alle 20:00 sono costruiti: pezzo D10 della prova 3, 2026-12-24**; scelte in `docs/superpowers/plans/2026-12-24-brughiera-d10.md`.*

**Deciso da Davide (2026-12-22):**
- prima del duello c'è **il gigante**: il boss è già lì, enorme, in mezzo all'orda; lo si fa cadere e parte il duello. Scartati lo specchio, la fuga, il fuoco da campo e la tana a stanze;
- le roccaforti lasciate in piedi **non pesano sul finale**: chi non le libera perde solo il loro premio.

Sostituisce, se entra nel gioco vero, la regola del 2026-12-19 "il boss non si affronta nell'arena" (`DESIGN.md`). Il duello a turni resta com'è.

*Dal 2026-12-27 il gigante è il boss in 3D (`docs/superpowers/specs/2026-12-26-boss-3d-design.md`): dove qui si parla di sprite, zampa a parte e shader `duel_boss`, è storia.*

## 1. Il rischio: due volte lo stesso boss

Se nell'arena il gigante ha una barra della vita, il duello diventa un doppione. Quindi i due momenti chiedono cose diverse:

| | Nell'arena | Nel duello |
| --- | --- | --- |
| Domanda | Dove sto? | Cosa scelgo? |
| Obiettivo | Farlo **cadere** | Batterlo |
| Barra | 10 tacche di Squilibrio, **niente vita** | La vita |
| L'orda | C'è, e si usa | Sparisce |

Cadere non è un preambolo: **il duello comincia con lui già a terra**, e il primo turno è tutto del giocatore.

## 2. Come va

1. **Si entra.** La tana è una conca larga e aperta, con le colline attorno e un varco solo. Al bordo si preme E e si conferma. Si scende in sella: il gigante dorme, con la sua ultima orda attorno. *(Dal 2026-12-27 è sotto terra ed esce in una scena: `docs/superpowers/specs/2026-12-27-ingresso-boss-design.md`.)* La carica d'ingresso lo sveglia, e il varco si chiude.
2. **Attacca.** L'area del colpo è segnata a terra prima, come per gli élite, ma molto più grande. Il colpo **prende anche l'orda**: farlo colpire dove i nemici sono più fitti è il modo migliore di liberarsene.
3. **Se manca il domatore, la zampa resta piantata** per 3 secondi di gioco. È l'apertura: ogni mossa che la colpisce fa una tacca, due se è la sua debolezza. Gli attacchi base no.
4. **Se prende il domatore**, danno e nessuna apertura.
5. **A metà barra** si arrabbia: due colpi di fila, e la zampa resta piantata solo dopo il secondo.
6. **A 10 tacche cade.** L'onda butta a terra l'orda rimasta, la camera si avvicina, parte il duello.

È il ritmo che il gioco cerca già in piccolo (caos → apertura → Focus → raffica), fatto in grande. E funziona **con qualsiasi squadra**: la debolezza fa andare più in fretta, ma nessuno resta bloccato senza l'elemento giusto.

**Quanto dura.** Con due o tre aperture, a occhio 45-90 secondi. Misurato il 2026-12-24 con la partita automatica, coi tre colpi e la rabbia: 35, 37, 41 e 52 secondi di gioco, che contando il Focus diventano 80-110 veri. Sono quattro partite sole, e il giocatore automatico schiva quasi tutto: a mano sarà un po' di più.

## 3. I tre colpi

| Colpo | Area | Come si evita |
| --- | --- | --- |
| **Zampata** | Un cerchio grande dove sta il domatore | Si esce di lato |
| **Spazzata** | Mezzo giro davanti a lui | Si va dietro, o gli si sta sotto |
| **Mossa della sua linea** | Quella dell'élite della stessa linea, più grande | Cambia da boss a boss |

I colpi feriscono anche i mostri nell'area, come fanno già élite e boss.

## 4. Cosa cambia da una partita all'altra

- **Quando si entra.** Il danno dei colpi va dal 70% al 100%, come la vita nel duello. Le tacche sono sempre 10.
- **Cosa si sa.** La seconda roccaforte dice le debolezze, la terza anche i suoi colpi (`PIANO_ZONE.md`, "Il boss").
- **Le vene** (`PIANO_EVENTI.md`, sezione 4) si sentono anche qui: *degli occhi*, le aree restano segnate più a lungo; *del sonno*, dopo la carica dorme ancora un po' e le prime mosse contano tutte. Le altre valgono solo nel duello. *(Nel gioco dal 2026-12-24, C10.)*
- **Alle 20:00** il gigante sbuca dalla terra dove si trova il domatore. Dal 2026-12-27 esce con una scena corta (`docs/superpowers/specs/2026-12-27-ingresso-boss-design.md`). Stessa battaglia, a forza piena. Così non c'è un secondo finale da costruire, e aspettare non è una scorciatoia.

## 5. Cosa ha insegnato la prova

Provato il 2026-12-22 in una copia a parte del progetto, con una messa in scena (tutto deciso prima, niente si gioca):

- **La camera di sempre non basta.** Centrata sul domatore, del gigante si vedono solo le zampe. Deve inquadrare tutti e due: punto a metà strada, più lontana (27 invece di 18,5) e più bassa (36 gradi). Il mouse la gira ancora, attorno a quel punto.
- **190 nemici lo nascondono, 95 no.** Qui l'orda è più rada che nelle roccaforti, coi rimpiazzi fino a 100.
- **Alto 9 unità** (un élite è 2,8) fa effetto e resta tutto nello schermo.
- **Il disegno regge ingrandito**, perché da corrotto è una sagoma. Manca però una **zampa a parte** che arrivi a colpire: oggi lui sta fermo e il colpo compare a terra. È il pezzo di arte da fare.

## 6. In che ordine

- **Prova 1 (B5):** la tana è solo un posto: si preme E e parte il duello di oggi. La domanda di quella prova è un'altra (consumare un esercito diverte?).
- **Prova 2:** il gigante con zampata e apertura. La domanda: *il duello dopo sembra un premio o una ripetizione?* Se è una ripetizione, si accorcia l'arena a 5 tacche. **Risposta di Davide, 2026-12-24: "Sembra un premio".** Resta a 10 tacche.
- **Prova 3:** gli altri due colpi, la rabbia a metà barra, lo sbucare alle 20:00. *(Fatto il 2026-12-24, D10.)*

## 7. Note per chi costruisce

- Il gigante non può stare negli array dell'orda come un élite qualsiasi: ha una barra senza vita, e la zampa si colpisce in un punto diverso da dove sta lui. Serve un sistema suo, con lo shader del boss del duello (`duel_boss.gdshader`).
- I colpi degli élite oggi non toccano l'orda (`elite_attacks.gd`): qui sì, con un'area di danno mandata all'orda come le altre.
- `DuelSetup` deve poter dire "comincia a terra". Poi vita del boss e durata del duello vanno rimisurate (`test_duel_balance.tscn`), perché il primo giro vale di più.
- Domatore e mostri entrano nel duello con le regole di oggi (almeno metà vita per il domatore).
- La squadra può perdere anche qui: la partita finisce.
