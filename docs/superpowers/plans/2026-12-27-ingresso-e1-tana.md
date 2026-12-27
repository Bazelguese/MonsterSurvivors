# E1, l'ingresso nella tana: piano

> Da eseguire in questa sessione, un compito alla volta (superpowers:executing-plans). Progetto: `docs/superpowers/specs/2026-12-27-ingresso-boss-design.md`, approvato da Davide il 2026-12-27 ("BRAVISSIMO! Costruisci pure!"), con la maschera chiusa per tutta la battaglia nella tana.

**Obiettivo:** confermato di scendere, parte una scena di circa 20 secondi in cui il boss esce dalla terra; prima la tana è vuota.

**Come:** un regista nuovo, `ZonesEntrance`, tiene l'orologio della scena e parla solo a segnali. Il gioco è fermo (`sim_speed` 0): nessuno attacca, niente ricariche. Chi deve muoversi nella scena lo muove il regista con un aggancio spento negli altri casi.

## Regole che valgono per ogni compito
- Numeri nei `.tres`; mai un `if` sul nome del boss; mai `Engine.time_scale`; niente disegni piatti per i colpi della mano.
- Saltata con Invio, a metà o all'inizio, la scena lascia tutto nello stesso punto di quando finisce da sola.
- La maschera non si apre mai: né nella scena né per tutta la battaglia nella tana.
- Agganci nuovi spenti = tutto come prima (arena, canyon, prove).

## Compiti
1. **Movimenti del boss** (`tools/boss_moves.py`): `reach` (una mano sale piano dalla terra e resta su), `climb` (le altre mani si piantano, il corpo esce), `bow` (abbassa il volto fino al domatore), `command` (si rialza e tiene su una mano); `wake`, `emerge` e la rabbia nella tana (`rage`) a maschera chiusa. Prova: `boss_model.py --check`, e un controllo che in questi la maschera non si muova.
2. **Movimenti del domatore** (`tools/tamer_moves.py`): `walk`, cammina piano; `stoop`, si china verso la sciarpa e si ritrae. Prova: `tamer_model.py --check` e la vetrina (cappotto).
3. **Agganci**: `TimeSystem.on_staged_changed`, `CameraRig.on_directed`, `Tamer.on_staged_changed` / `on_led`, `Squad.on_staged`, `ZonesHorde.on_hushed`, `CameraLook.on_staged_changed`.
4. **La scena**: `ZonesEntrance` (`scripts/zones_spike/zones_entrance.gd`), `ZonesEntranceConfig` con le inquadrature (`ZonesShot`) in `data/config/zones_entrance.tres`, `ZonesEntranceView` (velo di luna e nebbia, sciarpa nella terra, bande nere, nome). `ZonesGiant`: fasi `BURIED` (tana vuota) ed `ENTERING` al posto di `ASLEEP` e `CALLED`.
5. **Suoni**: vento, sciarpa strappata, la mano, i tonfi delle mani, l'ordine; la musica tace e riparte col colpo.
6. **Prove e filmato**: `--only=entrance` in `test_zones_checks`; le altre prove della tana la saltano. Video per Davide.

## Da non dimenticare
- In sella, col Focus aperto, con una mossa appena lanciata, con un mostro a terra o via per un passaggio.
- La vena del sonno spezzata: dopo il colpo resta intontito, colpibile, per gli stessi secondi di prima.
- Il branco ferito dalla grande carica (`on_wounded`): le tacche già fatte restano.
- F7 premuto due volte, la partita che finisce, il tempo che scade: niente resta acceso (velo, bande, cursore).
- Finestra stretta o larga: il velo copre tutto.
