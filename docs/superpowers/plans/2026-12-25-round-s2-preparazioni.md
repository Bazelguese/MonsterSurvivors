# S2: chi prepara non chiude — piano

> **Per chi esegue:** superpowers:executing-plans, un compito alla volta, prova che fallisce prima del codice.

**Obiettivo:** nel duello una mossa che chiude prende il bonus solo se, in quel round, un altro mostro ha preparato nel modo giusto.

**Come:** ogni mossa che prepara lascia uno stato comune (`DuelOpeningData`, un file di dati); ogni mossa che chiude ne vuole uno. `DuelMoves` ricorda chi ha preparato e con quale stato, `forecast` applica il bonus, la schermata lo dice con due segnali nuovi.

**Spec:** `docs/PIANO_CLASSI.md`, sezioni 2, 4, 6 e 8. "Vai con S2" (Davide, 2026-12-25).

## Regole che valgono per tutti i compiti

- Bonus uguale per tutte le chiusure che fanno danno: +60%, moltiplicato a parte, fuori dal tetto di +100%.
- Prende il posto delle condizioni di oggi; quello che una mossa consuma continua a consumarlo.
- Conta solo un **altro** mostro, con lo stato **giusto**, nello **stesso** round. La preparazione non si consuma: può aprire due chiusure.
- Vale anche se la mossa che prepara non tocca il boss.
- Ebb Tide e Wither tengono la loro condizione.
- Powder Keg (in ritardo) tiene la preparazione di quando la si posa.
- Interruttore `preparations` in `DuelConfig`: spento, tutto come dopo S1. Le prove che misurano altro lo spengono da sole.
- Un'informazione nuova va in `test_duel_hud`; niente sugli occhi del boss. I sistemi parlano a segnali. Dati fuori dal codice.

## Interfacce

- `DuelOpeningData`: `display_name: String`, `color: Color`.
- `DuelMoveData.opening: DuelOpeningData` (chi prepara: lo stato che lascia; chi chiude: quello che vuole), `closing_damage: float` (danno di partenza quando chiudono i compagni; 0 = `damage`).
- `DuelConfig.preparations: bool`, `closing_bonus: float`.
- `DuelMoves.prepared: Array[DuelOpeningData]` (uno per mostro, null = no), `waits_companion(data) -> bool`, `is_opened(fighter, data) -> bool`, `opens(fighter, data) -> PackedStringArray`, `clear_preparations()`.
- `DuelSystem`: `preparations_changed(openings: Array[DuelOpeningData])`, `choice_openings_offered(openings: Array[DuelOpeningData])`.

## Compiti

### 1. Dati
`data/duel_openings/{spiazzato,distratto,logorato}.tres`; tabella provvisoria e controllo delle coppie in `tools/duel_openings.py`; frasi delle chiusure senza le condizioni vecchie. Prova: `test_duel_preparations.tscn -- --only=Dati` (ogni mossa che prepara ha uno stato; ogni chiusura che aspetta un compagno ne vuole uno; ogni mostro ne lascia tre).

### 2. Regola
Prova prima (`--only=Regola`): da sola niente; compagno giusto +60%; stato sbagliato niente; lo stesso mostro niente; il round dopo niente; una preparazione apre due chiusure; una mossa che non tocca il boss prepara; fuori dal tetto; consuma ancora le tacche e gli stati; Ebb Tide e Wither come prima; Powder Keg; interruttore spento; la previsione è il danno vero per tutte e 21.

### 3. Schermata
Carta: "prepara: spiazzato" / "vuole: spiazzato"; "apre Flèche"; "CHIUDE! +60%"; casella di chi ha preparato; foglietto accanto al boss. Prova: `test_duel_hud -- --only=preparations`, foto.

### 4. Bot e misure
I due bot imparano a preparare per un compagno. `test_duel_balance` con 2, 3 e 4 mostri, i tre modi di difendersi, contro la base di S1 (95%, 100%, 100%).

### 5. Il resto
Le prove di prima (quattro boss), frasi in partita (`TechniqueInfo.duel_line`), documenti: DESIGN, DIARIO, PIANO_CLASSI, MOSSE_DUELLO, CLAUDE.

## Dove deve guardare chi rilegge

Overclock e mossa doppia; un solo mostro in piedi; ricominciare con R a metà round; All-Out in mezzo; chiusura a più colpi; scritte lunghe coi nomi lunghi e quattro mostri; la mossa in ritardo quando chi l'ha posata è a terra.
