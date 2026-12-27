# Interfaccia I2: pausa e opzioni

**Obiettivo:** un menu di pausa sulla sciarpa del domatore, con le Opzioni salvate e la conferma prima di buttare via una partita.

**Progetto:** `docs/superpowers/specs/2026-12-26-interfaccia-brughiera-design.md` (bozzetti 3 e 4). Approvato da Davide; il via a I2 è del 2026-12-26 ("Va bene, fai I2").

## Come è diviso

| Pezzo | File | Compito |
| --- | --- | --- |
| Opzioni | `scripts/systems/settings.gd` (`SettingsSystem`), `data/config/settings.tres` | Valori, salvataggio in `user://opzioni.cfg`, schermo intero; dice agli altri cosa cambia, solo a segnali. Sta nella partita e nel duello |
| Voce delle opzioni | `scripts/resources/setting_data.gd` (`SettingData`) | Nome, limiti, partenza, parole. Un'opzione nuova è un dato |
| Pausa | `scripts/ui/pause_menu.gd` (`PauseMenu`), `scenes/pause_menu.tscn` | Pagine, tasti, mouse, conferme |
| Scena del menu | `scripts/ui/menu_stage.gd` (`MenuStage`) | Il domatore e le strisce, in un mondo suo; disegna solo da aperto |
| Striscia | `scripts/ui/scarf_strip.gd` (`ScarfStrip`), `shaders/scarf.gdshader` | La stoffa: pieghe, scritta, quanta è tinta. La useranno anche gli altri menu |

## Regole

- Il Tempo decide se la pausa può aprirsi (`menu_allowed_changed`) e ferma il gioco (`on_menu_changed`). Mai durante Focus, presentazione, raffica, All-Out, un'altra schermata o i momenti subito dopo, quando una schermata sta per aprirsi da sola. Durante la grande carica sì.
- R (`RunSystem`) e C (`SquadSelect`) chiedono: `restart_asked`, `change_asked`; il sì torna con `restart_confirmed`, `change_confirmed`. A partita finita la risposta è subito sì. Le scene di prova senza pausa ricominciano come prima (`asks_first` spento).
- Con le opzioni di partenza il gioco è identico a oggi: volume, tremolio e sguardo.
- Il tremolio non passa mai il 100%: nel canyon la telecamera ha un margine misurato.

## Scelte di Claude

- **Squadra e Cimeli non ci sono ancora**: arrivano con I4 e I5. Una voce che non apre niente sarebbe un difetto. Mappa apre la mappa di oggi col gioco fermo, finché I3 non la rifà.
- In alto si leggono classe e tempo che manca: il nome della classe era uscito dallo schermo con I1.
- T continua a cambiare la maniera dello sguardo, e la scelta ora resta salvata.
- Esc non libera più il cursore: lo libera la pausa.

## Cosa può andare storto (e la prova che lo guarda)

1. Pausa aperta mentre sta per aprirsi una carta: le due schermate si coprirebbero.
2. Uscire dalla pausa col mouse: il clic non deve lanciare niente nel gioco.
3. File delle opzioni rovinato o con un valore fuori dai limiti: si torna alla partenza di quella voce.
4. Esc premuto due volte di fretta: chiude e basta.
5. "Ricomincia" dopo aver cambiato le opzioni: restano quelle nuove.

## Passi

- [x] Opzioni: dati, salvataggio, collegamenti a suoni, telecamera, sguardo e duello
- [x] Tempo, R e C
- [x] Striscia, scena, pausa
- [x] Prova `scenes/tests/test_pause_menu.tscn` e foto contro i bozzetti
- [x] Prove esistenti, `CLAUDE.md`, diario, PR
