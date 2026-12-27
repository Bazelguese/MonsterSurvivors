# Il cambio con la riserva nel duello

*2026-12-27. **Deciso da Davide:** nel duello si può cambiare un mostro con la riserva, e costa una delle tre azioni ("Sì, cambio nel duello"). Il resto delle regole e i passi sono proposte di Claude. **Costruito tutto il 2026-12-27 (C1-C3, "Costruisci il cambio"); approvato da Davide giocando il 2026-12-27 ("Si sente, vai avanti").***

## 1. A cosa serve

Finora nel duello entrava solo chi era in campo, e i mostri presi col patto restavano fuori dal finale. Col cambio contano anche loro, e le passive che parlano di entrare e uscire valgono anche lì.

**Non deve succedere** che il cambio sia un modo gratuito per non far cadere mai nessuno (stessa regola di `PIANO_RISERVA.md`). Per questo costa un'azione ed è l'ordine di quel giro.

## 2. Le regole

- È un ordine del domatore, "Cambia": costa un'azione, niente Focus. Di ordini se ne dà uno per giro, quindi un cambio per giro. L'ultima azione si può usare anche per cambiare: chi entra allora non agisce, ma difende a forza piena.
- Entra un mostro della riserva che è in piedi, al posto di chi si vuole, anche di uno a terra. Senza nessuno da far entrare l'ordine non si offre.
- Chi entra può agire subito, se resta un'azione, anche se quello uscito aveva già agito. Finché non agisce difende a forza piena.
- Chi esce tiene vita e tacche della sua Meccanica, ferme. Potenziamenti e scudo finiscono. Chi è a terra resta a terra.
- Quello che ha lasciato sul campo o sul boss resta: rovi, trappole, creature, stati, preparazioni di quel giro.
- Classi: per lo Specialista chi entra "rientra" (come nell'orda); per lo Stratega chi entra e agisce conta fra i compagni.
- Si perde come oggi: tutti quelli in campo a terra, anche con la riserva sana.
- Nel turno del boss non si cambia. Se il boss puntava chi è uscito, sceglie fra chi c'è.

## 3. Come si costruisce

Nel duello un mostro è un numero, e quel numero è il suo **posto**: lo usano le regole, la scena e la schermata. Il cambio quindi non allunga gli elenchi: scambia il contenuto del posto (il `DuelFighter` e tutto quello che il duello si ricorda di lui) con quello messo da parte per chi era fuori. Così chi non sa della riserva continua a funzionare.

| Passo | Cosa si fa | Come si prova |
| --- | --- | --- |
| **C1. Le regole** | `reserve` in `DuelSetup`, riempita da `DuelGate`; un pezzo nuovo del duello che tiene chi è fuori e fa lo scambio; l'ordine "Cambia" in `data/duel_orders/`; interruttore in `duel.tres` | Prova nuova, senza schermo: 2, 3 e 4 mostri, le tre classi, chi è a terra, vita e tacche ferme, niente che resta attaccato al posto sbagliato |
| **C2. Scena e schermata** | Chi esce torna dal domatore, chi entra arriva al suo posto; menu "chi esce?" e "chi entra?" con vita ed elemento; la riserva accanto alle caselle | Schermata a 2, 3 e 4 mostri, foto, e un video per Davide |
| **C3. Equilibrio** | Il bot dei duelli automatici impara a cambiare; si rimisura la forza del boss sui mostri (`monster_hit_by_squad`) con 0, 1 e 2 in riserva; una partita automatica intera | Tabella prima e dopo |

**Com'è venuto (2026-12-27).** C1: `DuelBench` (`scripts/systems/duel_bench.gd`). C2: la scena è in `DuelOrderScenes._change`, la riserva sotto le caselle è `DuelBenchStrip`. C3: il boss colpisce i mostri più forte per ogni mostro in piedi che la riserva aveva all'inizio (`reserve_hit_by_squad`); la tabella è in `DESIGN.md`, "Quanto dura e quanto è difficile". Scelte di Claude: chi esce ha la sua vita ferma; se ne può entrare uno solo la domanda "chi entra?" si salta; la forza in più del boss.

## 4. Da guardare con attenzione

- **Il duello diventa più facile:** la squadra ha più vita in tutto. La misura arriva in C3, e i numeri si toccano solo lì.
- **Il Cacciatore ci guadagna di più** (due in campo e due fuori). Va misurato a parte.
- **La medusa** in riserva non salva nessuno: il suo salvataggio vale solo in campo, come nell'orda.
- **I corpi con lo scheletro** di chi è in riserva si caricano prima, se no il cambio farebbe uno scatto.
