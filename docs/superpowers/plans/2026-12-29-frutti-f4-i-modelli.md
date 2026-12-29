# F4, i 45 frutti in 3D — piano

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ognuno dei 45 frutti che cambiano l'attacco base ha il suo modello in 3D e la sua foto, da guardare in una vetrina.

**Architecture:** lo stesso forno dei cimeli e dei frutti delle MT (`relic_model.main`), con ricette nuove divise per gruppo in cinque file. Un frutto dice il suo modello col **nome del file** (campo `look`), così i 45 modelli si leggono solo quando servono. La vetrina estende quella che c'è già.

**Tech Stack:** Python con numpy e Pillow (`model_core`, `relic_core`, `fruit_core`), Godot 4.7.

**Spec:** `docs/superpowers/specs/2026-12-28-frutti-attacco-base-design.md`, "Come si vedono" e passo F4.

## In parole semplici (per Davide)

**Stato: approvato da Davide il 2026-12-29 ("Sì"), insieme all'altro piano della stessa data.**

**Come sono.** Il contrario dei 24 che hai già visto: quelli hanno la forma vera e il colore strano, questi hanno **il colore vero e un dettaglio strano che racconta il nome**. Così sull'albero non si confondono. Stessa mano del domatore e dei cimeli: scuri, a pixel, pochi piani netti, **niente faccine**.

**Come si procede: prima otto, poi tutti gli altri.** Ne faccio otto molto diversi fra loro e li guardi. Se lo stile ti piace, faccio gli altri 37 di fila.

**I primi otto**

| Frutto | Che frutto è | Il dettaglio |
| --- | --- | --- |
| **Doppianana** | due banane gialle | nascono dallo stesso picciolo e sono identiche, una specchiata nell'altra |
| **Pompelmotore** | mezzo pompelmo rosa | gli spicchi sono le pale di una turbina, e dalla buccia escono due tubi di scarico |
| **Trottoliva** | oliva verde | ha la punta di ferro di una trottola e lo spago avvolto attorno |
| **Melagranata** | melagrana | la spoletta e l'anello al posto del picciolo, e i chicchi che si vedono da una crepa |
| **Pomodorosso** | pomodoro rosso | è spaccato, e dentro le crepe c'è la brace |
| **Corazzucca** | zucca arancione | ogni costola è una piastra di ferro coi rivetti |
| **Susinferno** | susina viola scuro | si apre come una bocca di forno, col fuoco dentro |
| **Languria** | fetta d'anguria | è così stanca che cola: si piega e gocciola |

**Gli altri 37**

| Frutto | Il dettaglio |
| --- | --- |
| Ventananas | ananas col ciuffo aperto a ventaglio, piatto |
| Kumquattro | quattro kumquat su un rametto a croce, uno per lato |
| Ciliegemelle | due ciliegie uguali, e il picciolo che le lega è un filo teso |
| Fantasmango | un mango, e dietro la sua copia pallida che ne esce |
| Concedro | un cedro grosso e uno piccolo che si tengono coi viticci |
| Mirtilotto | tre mirtilli col bollo chiaro e il numero, come le palline del lotto |
| Cocomerone | un cocomero talmente grosso da schiacciarsi, e la cinghia che non lo tiene |
| Dattilografo | datteri in fila su due rametti, ognuno col suo tasto di macchina da scrivere |
| Mangostanco | un mangostano sgonfio, col cappello di foglie calato davanti |
| Fragolosa | una fragola gonfia, aperta davanti, piena di fragoline |
| Boomerancia | un'arancia piegata ad angolo, come un boomerang |
| Orbitangerino | un mandarino con gli spicchi che gli girano attorno come un anello |
| Pesca grossa | una pesca col picciolo ad amo e la lenza attorno |
| Carambolata | una carambola tonda come una palla da biliardo, col bollo e il numero |
| Ananascosto | un ananas nascosto nelle sue foglie, che gli si chiudono davanti |
| Avvocado | mezzo avocado col colletto bianco e le facciole da avvocato |
| Trapera | una pera che finisce a punta di trapano, col solco a spirale |
| Lamponembo | un lampone fatto di nuvole nere, con sotto una saetta |
| Coccolpo | un cocco ammaccato con la crepa a stella, fasciato come il pugno di un pugile |
| Uvalanga | un grappolo che rotola giù: acini minuscoli in cima, enormi in fondo |
| Semelone | mezzo melone coi semi già germogliati, che si sparano fuori |
| Succhiamora | una mora coi granelli che finiscono a ventosa |
| Dominespola | tre nespole piatte in fila che cadono, coi puntini del domino |
| Tamarapido | un baccello di tamarindo curvo come se corresse, coi filamenti che restano indietro |
| Scivolanana | la buccia di banana aperta, vuota |
| Fiacco d'India | una pala di fico d'India floscia, coi frutti che pendono |
| Cacaos | una cabossa di cacao storta, con le costole che non vanno d'accordo e le fave ovunque |
| Albiscossa | un'albicocca con due poli di rame e la scintilla in mezzo |
| Limalimone | un limone di ferro con la buccia da lima |
| Melamarcia | una mela mezza marcia, nera e viola, col buco |
| Ribrezzo | ribes bianco: chicchi trasparenti con dentro il seme scuro, tutti voltati verso di te |
| Nocciolo duro | una pesca mangiata, e il nocciolo in mezzo è una palla di ferro |
| Inchiodurian | un durian con chiodi veri al posto delle spine |
| Fichiodi | un fico aperto, pieno di chiodi invece che di semi |
| Melontano | un melone coi crateri, come una luna |
| Camamelonte | un melone a scaglie di colori diversi, e il picciolo arrotolato come una coda di camaleonte |
| Macedonia | mezza buccia piena di pezzi di tutti gli altri |

**Dove li vedi.** In una vetrina da aprire in Godot (`scenes/tests/test_attack_fruits.tscn`): ci cammini col domatore, una fila per parte del colpo. E già in gioco: il pannello **F5** mostrerà la foto accanto al nome, così in partita impari a riconoscerli.

**Scelte mie:** maturo è lo stesso frutto, senza un modello a parte; sugli alberi ce li metto col passo F5.

## Global Constraints

- Al massimo **800 triangoli** e un foglio da 512, come i 24 delle MT; sospesi, centro nell'origine, davanti +Z; girando stanno nel riquadro (`REACH`). Lo controlla il forno.
- **Colori naturali**, mai presi da `data/types/`, mai il disegno di un tipo sulla buccia né il picciolo a ricciolo (`curl`, `design`), che sono dei frutti delle MT. Colori con le stesse sei bande di scuro-chiaro (`scale_of`).
- **Un colore acceso al massimo**, solo dove il nome lo chiede (brace, scintilla, saetta).
- Niente faccine, occhi, bocche coi denti, contorno scuro. Il viola solo dove è il colore vero del frutto o il marcio di Melamarcia.
- Ogni frutto si riconosce **dalla sola sagoma o dal colore** fra i 45: quelli che partono da frutti simili (meloni e angurie, pesche e albicocca, le due banane, i due ananas, gli agrumi) non si confondono nella foto da 48 pixel.
- I file dei cimeli e dei 24 frutti delle MT restano identici, impronta per impronta.
- Mai un modello precaricato da `fruits.tres`.

## Review Focus

1. **Il pannello F5 con un frutto senza foto** (dati cambiati a metà): resta il nome, niente errore. (Task 2)
2. **Aprire il pannello in partita non deve fare scatti**: si leggono solo le foto della pagina aperta. (Task 2)
3. **Il retro**: il gioco non disegna il rovescio delle facce, e un frutto aperto (Susinferno, Scivolanana, Macedonia, Fichiodi) girando mostrerebbe un buco. (Task 1 e 3)
4. **Di notte e da lontano**: i più scuri (Trottoliva, Susinferno, Uvalanga) si devono vedere sul terreno della brughiera nelle tre ore. (Task 1 e 3)

## I file

| File | Cosa ci sta |
| --- | --- |
| `tools/attack_fruit_model.py` (nuovo) | elenco dei 45 e lancio del forno (`--only`, `--kind`, `--preview`, `--check`) |
| `tools/attack_fruit_core.py` (nuovo) | colori naturali, bucce, polpa, ferro, brace; i pezzi comuni |
| `tools/attack_fruit_{count,road,touch,state,body}.py` (nuovi) | le ricette, un file per gruppo |
| `art/attack_fruits/` | `.glb`, `_cloth.png`, `_photo.png` di ognuno, col nome del file di `data/fruits/` |
| `scripts/resources/fruit_data.gd`, `tools/fruits.py` | `look: StringName`, `model()`, `cloth()`, `photo()` |
| `scripts/ui/fruit_panel.gd` | la foto accanto al nome |
| `scenes/tests/test_attack_fruits.tscn`, `scripts/ui/attack_fruits_test.gd` | vetrina e prova |

---

### Task 1: Il forno e i primi otto

**Interfaces — Produces:** `FRUITS: dict[str, tuple]` = nome del file di `data/fruits/` → (gruppo, ricetta, giro, inclinazione, colori accesi); ricette `def melagranata(m) -> None`; `natural(name: str)` = la scala di sei toni di un colore vero.

- [ ] **Step 1:** `--check` con l'elenco degli otto e ricette vuote: fallisce per ognuno.
- [ ] **Step 2:** colori e materiali, poi le otto ricette, guardando `--preview` (sei lati, da sopra e da sotto) dopo ognuna.
- [ ] **Step 3:** `--check` verde; impronte di `art/relics/` e `art/fruits/` uguali a prima; import; commit.

### Task 2: Dati, vetrina, pannello

**Interfaces — Produces:**

```gdscript
@export var look: StringName = &""   # nome del file in art/attack_fruits/, vuoto = non ce l'ha ancora
func model() -> PackedScene          # null se manca
func cloth() -> Texture2D
func photo() -> Texture2D
```

- [ ] **Step 1:** prova `test_attack_fruits -- --check --quit-at-end`, che fallisce: ogni `look` non vuoto ha i tre file; il modello sta in 800 triangoli e gira col suo centro; `fruits.tres` da solo non carica nessun `.glb`; fra tutte le foto a 48 pixel nessuna coppia è più simile della soglia misurata sui 24 delle MT; un frutto senza `look` nel pannello scrive solo il nome.
- [ ] **Step 2:** campo e dati, vetrina (una fila per pagina di `PAGES`, col nome sopra e i due effetti di quello più vicino), foto nel pannello lette quando si apre la pagina.
- [ ] **Step 3:** foto della vetrina nelle tre ore; prova verde, `test_fruit_attacks -- --only=pannello`; commit.
- [ ] **Step 4:** filmato e foglio degli otto a Davide. **Ci si ferma qui finché non giudica lo stile.**

### Task 3: Gli altri 37

- [ ] **Step 1:** l'elenco completo: la prova pretende i 45 e fallisce per 37.
- [ ] **Step 2:** le ricette, un file per volta (quanti e come fatti, strada, tocco, addosso e resta, cosa sono), ognuno con `--check`, anteprime guardate, import e commit.
- [ ] **Step 3:** la prova delle foto simili su tutti; chi si confonde si rifà.
- [ ] **Step 4:** revisione indipendente coi fogli di foto; filmato per Davide, documenti, PR.
