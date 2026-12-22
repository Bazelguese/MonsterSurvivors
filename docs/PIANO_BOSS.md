# Il boss come duello a turni — progetto

*Approvato da Davide il 2026-12-19. Costruito nei passi D1-D6, chiusi il 2026-12-21. Le regole così come sono nel gioco stanno ora in `docs/DESIGN.md`, sezione "Il boss: duello a turni": se questo documento e il design dicono cose diverse, vale il design.*

*Superato in due punti dal 2026-12-22: le mosse non vanno più per famiglie ma hanno una versione da duello ciascuna, e chi agisce lo sceglie il giocatore (`docs/MOSSE_DUELLO.md`).*

*Scritto il 2026-12-19. Prende il posto del "Piano: il boss" del 2026-12-04 (in `docs/DIARIO.md`), che non era mai stato approvato. **Aggiornato il 2026-12-19 con la vita dei mostri [Davide]** (`DESIGN.md`, "Vita dei mostri"): i mostri hanno vita anche nel duello, il boss può colpirli, le mosse portano stati, cure, provocazione e rialzo dei KO. Le parti cambiate sono segnate "(vita dei mostri)".*

In questo documento ogni scelta è segnata così:

- **[Davide]** = deciso da Davide in chat il 2026-12-19.
- **[Proposta]** = proposta di Claude, da correggere se non va.

I numeri sono tutti segnaposto e stanno nei file di dati, mai negli script.

## 1. Cosa vogliamo e perché

Oggi la partita finisce a 10:00 con la vittoria: il boss previsto dal design ("un élite con due elementi") non c'è ancora. Davide ha proposto di farne **qualcosa di diverso dal resto della partita**: un combattimento **a turni**, come in Persona (debolezze) e in Clair Obscur: Expedition 33 (turni in cui si interviene con un tasto a tempo).

Il perché, per come l'ho capito **[Proposta]**: dopo dieci minuti di orda, il finale deve essere un momento a sé, calmo e teso, in cui conta **cosa hai costruito** (squadra, elementi, mosse) e non quanto corri bene.

## 2. Obiettivi, cose che non facciamo, cose da evitare

**Obiettivi**

- A 10:00 l'orda sparisce e parte un duello a turni contro un boss solo.
- Il duello usa le debolezze, lo Squilibrio, i segni e le reazioni che il giocatore ha già imparato nella partita.
- Nel turno del boss il giocatore non guarda e basta: si difende con un tasto a tempo.
- La squadra che arriva al duello è quella della partita: stessi mostri, stadio, livello, mosse.

**Non facciamo (in questa versione)**

- Tasti a tempo quando si attacca. Il 2026-12-19 Davide ha scartato il "colpo a tempo" per la raffica; qui il tasto a tempo c'è solo in difesa.
- ~~Vita ai mostri.~~ *(vita dei mostri)* Tolta da questa lista il 2026-12-19: i mostri hanno vita anche nel duello [Davide]. Vedi "Il turno del boss" e la sezione 6.
- Altri nemici insieme al boss.
- ~~Gli stati degli elementi.~~ *(vita dei mostri)* Tolti da questa lista il 2026-12-19: nel duello gli stati ci sono, tradotti a turni (sezione 6) [Davide].
- Le carte del level-up che toccano reazioni, domatore e tempo: non passano nel duello.
- Le passive dei mostri, le alterazioni delle mosse e le meccaniche proprie di ogni linea (batteria, ardore, battito, fame, carica sotto terra, rovi) non contano nel duello. Sono quasi tutte legate allo spazio (aree, scie, distanze): si potranno aggiungere una alla volta più avanti.

**Da evitare (lo farebbero fallire anche se funziona)**

- Che sembri un altro gioco: il giocatore deve riconoscere i suoi mostri, le sue mosse e le regole degli elementi.
- Che il tasto a tempo sia obbligatorio per vincere: chi sbaglia i tempi deve poter vincere lo stesso, più a fatica.
- Che duri troppo: un duello di 3-5 minuti, non di 15.

## 3. Vincoli

- Le regole di `CLAUDE.md`: dati nei file `.tres`, un sistema per file, sistemi che si parlano con i segnali, mai `Engine.time_scale`, sprite come quad rivolti alla camera, scena di prova prima di collegare al gioco.
- `docs/DESIGN.md` oggi dice che il boss è un élite nell'arena. Va cambiato, ma **solo dopo l'approvazione di questo progetto**.
- Fa parte della fase 3 (che comprende il boss), quindi si può costruire adesso.

## 4. Le strade considerate

1. **Il duello dentro la partita.** Il boss è un élite più grande nella stessa arena; i turni riusano il Focus, lo Squilibrio e gli attacchi annunciati degli élite. Vantaggio: mosse, potenziamenti, reazioni e passive valgono senza riscriverli. Costo: tocca sistemi grossi e delicati (tempo, attacchi degli élite, orda). *Era la strada consigliata da Claude.*
2. **Una schermata a parte, da JRPG classico.** A 10:00 si cambia scena: squadra da un lato, boss dall'altro, menu. Vantaggio: è l'aspetto più vicino a Persona ed Expedition 33, ed è libera dal codice dell'orda. Costo: le mosse di oggi, pensate per lo spazio (aree, trappole, evocazioni), vanno tradotte in una versione "da menu"; sono due modi di combattere da tenere allineati.
3. **Boss in tempo reale con la sola parata a tempo.** Scartata: Davide ha scelto i turni.

**Scelta: la 2, schermata a parte [Davide].**

## 5. Com'è il duello

### La schermata

Vista di lato, con lo stesso aspetto del gioco (sprite, luce, filtro HD-2D). **[Proposta]**

```
┌──────────────────────────────────────────────────────────────────────────┐
│  BOSS: Divoratore  [Corruzione][Fuoco]                                   │
│  Vita        ██████████████████░░░░░░                                    │
│  Squilibrio  ◆ ◆ ◆ ◇ ◇            segno addosso: (Acqua)                 │
│                                                                          │
│                                                     ▓▓▓▓▓▓▓▓             │
│     (domatore)   mostro 1                         ▓▓  BOSS  ▓▓           │
│                  mostro 2  ◄ tocca a lui          ▓▓ corrotto ▓▓         │
│                  mostro 3                           ▓▓▓▓▓▓▓▓             │
│                                                                          │
│  ┌─ Medusa ─────────────────────────┐                                    │
│  │ ▸ Attacco base        Acqua   0  │   Domatore   ████████░░  78/100    │
│  │   Gorgo               Acqua  25  │   Focus      ██████░░░░  60/100    │
│  │   Getto bollente      Acqua  25  │   All-Out    ████░░░░░░             │
│  │   Morso               Corpo  25  │                                    │
│  └──────────────────────────────────┘   DEBOLE! · 1 reazione             │
└──────────────────────────────────────────────────────────────────────────┘
```

La lista delle mosse ha lo stesso aspetto della lista del Focus (blu notte, fili dorati). Accanto a ogni mossa, prima di sceglierla, si legge cosa farebbe: "DEBOLE!", "resiste", "reazione: Vapore".

### Il giro

Un giro è fatto di due parti: **il tuo turno**, poi **il turno del boss**. **[Davide: a turni]**

**Il tuo turno. [Proposta]** I tre mostri agiscono uno alla volta, nell'ordine in cui sono in squadra. Per ognuno scegli:

- l'**attacco base**: non costa niente, fa poco danno, lascia il segno del suo elemento;
- una delle sue **mosse** (fino a 4): costa Focus;
- l'**All-Out**, se è carico: lo lancia tutta la squadra e chiude il tuo turno.

Tre mostri a turno perché il design vuole un boss "che costringe a usare tutta la squadra", e perché così l'ordine conta: il primo mette il segno, il secondo fa scattare la reazione.

**Il turno del boss. [Davide: tasto a tempo, in difesa]** Il boss fa 2 attacchi (3 quando è sotto metà vita **[Proposta]**). Ogni attacco è una serie di 1-4 colpi sul domatore, con un suo ritmo. *(vita dei mostri)* **Un attacco su tre ha come bersaglio un mostro** invece del domatore: quello che al boss ha fatto più danno, segnato prima che l'attacco parta. Schivata e parata funzionano uguali, con gli stessi tasti: proteggi lui invece del domatore. I colpi sui mostri contano Difesa o Difesa magica (secondo l'etichetta "fisico" o "magico" dell'attacco) e la debolezza o resistenza del mostro all'elemento dell'attacco [Davide]. Per ogni colpo un anello si stringe sul domatore e un suono segna l'arrivo; tu premi al momento giusto. Due gesti, come in Expedition 33 **[Proposta]**:

| Gesto | Tasto | Finestra | Cosa succede |
|---|---|---|---|
| Schivata | D o Shift | larga | Nessun danno. |
| Parata | Spazio | stretta | Nessun danno e ricarichi Focus. |
| Niente, o fuori tempo | | | Prendi il danno pieno. |

**Un solo tentativo per colpo. [Proposta]** Per ogni colpo conta la prima pressione: premere a raffica non serve. Una parata fuori dalla sua finestra stretta è un errore e prendi il danno pieno, anche se saresti stato dentro la finestra larga della schivata: la parata rende di più perché rischia di più. Un errore costa solo quel colpo: finché non è arrivato, e per un attimo dopo, le altre pressioni non contano, così una doppia pressione o una pressione in ritardo non rovina il colpo seguente. Quando si preme fuori tempo l'anello diventa grigio e compare "fuori tempo". *(Precisato il 2026-12-19 costruendo il passo D1. Il tasto D si è aggiunto a Shift perché su Windows cinque Shift di fila aprono la finestra dei "tasti permanenti".)*

Se pari **tutti** i colpi di un attacco, un mostro della squadra **contrattacca** da solo: un colpo che vale anche per lo Squilibrio. Contrattacca il mostro il cui elemento colpisce una debolezza del boss, se c'è; altrimenti il primo. **[Proposta]**

### Debolezze, Squilibrio, a terra

Sono le regole degli élite, che il giocatore conosce già. **[Proposta]**

- Il boss ha **due elementi**: debolezze e resistenze si calcolano come dice già il design (ogni elemento vale +1 o −1, si sommano).
- Una **mossa** sulla debolezza fa più danno e riempie di un colpo la barra dello Squilibrio. Gli attacchi base no. Il contrattacco sì.
- La barra del boss è da **5 colpi** (quella degli élite è da 3): con tre mostri a turno, al massimo va a terra un giro sì e uno no.
- Barra piena: il boss va **A TERRA**. Finché è a terra prende più danno e la barra non si riempie. È il momento giusto per l'All-Out.
- **Quanto resta a terra. [Proposta]** Perde il resto del turno in cui si trova o, se cade durante il tuo, il suo turno successivo; poi si rialza.
  - Cade durante il tuo turno: i mostri che devono ancora agire lo colpiscono a terra, lui salta il suo turno e si rialza all'inizio del tuo turno dopo.
  - Cade durante il suo turno, per un contrattacco: gli attacchi che gli restavano saltano, resta a terra per tutto il tuo turno dopo e si rialza quando tocca di nuovo a lui. È il premio per chi para tutto.
- Ogni volta che si rialza la barra si allunga di un colpo (5, 6, 7…), così non si può tenerlo a terra per sempre.

### Segni e reazioni

- Ogni colpo lascia sul boss il segno del suo elemento. Il segno dura fino alla fine del tuo turno successivo. **[Proposta]**
- Una **mossa** di un elemento diverso su un boss segnato fa scattare la reazione di quella coppia, se esiste, e consuma il segno. Come nella partita, gli attacchi base lasciano il segno ma non fanno reazioni.
- Nel duello una reazione è semplice **[Proposta]**: il suo nome a schermo, uno scoppio di danno e, per quasi tutte, un effetto in più. *(Precisato il 2026-12-19 col passo D2: nei dati delle 28 reazioni quei campi non ci sono quasi più, quindi quale effetto lascia ognuna sta in una tabella a parte, `reaction_rules` in `data/config/duel.tres`, riempita per tema: 9 frastornano, 7 rendono vulnerabile, 6 bruciano, 6 fanno solo danno. Si cambia nel file.)* Gli effetti:
  - "armatura rotta" → il boss prende più danno fino alla fine del giro dopo;
  - bruciatura → danno all'inizio dei prossimi turni del boss;
  - stordimento, fermo immagine e simili → il boss è **frastornato** (vedi sotto).
- Gli effetti delle 28 reazioni legati allo spazio (nubi che vagano, alberi, tempeste che risucchiano) nel duello non ci sono: restano nome e danno.

### Il Focus nel duello

Il Focus diventa la moneta del duello. **[Proposta]**

- Arrivi con il Focus che avevi a 10:00.
- Una mossa costa quanto nella partita (25). L'attacco base è gratis.
- Si ricarica: un po' all'inizio di ogni tuo turno, a ogni parata riuscita, e quando il boss va a terra.
- Le ricariche delle mosse (i secondi di attesa) nel duello non contano: il limite è il Focus.

### All-Out

Arrivi con la carica che avevi. Nel duello cresce a ogni mossa usata, come regola base. Quando è piena puoi lanciarlo nel tuo turno al posto delle azioni che restano: danno ×3, ×2 ancora se il boss è a terra (i numeri di oggi). **[Proposta]** Le regole di carica proprie delle tre classi arrivano in un passo successivo.

### Come finisce

- Boss a zero: vittoria, con la schermata di oggi.
- Domatore a zero: sconfitta.
- *(vita dei mostri)* Tutti e tre i mostri KO: sconfitta [Davide]. Un mostro KO nel duello **resta KO** e salta i suoi turni finché una mossa di cura non lo rialza [Davide].
- Nessun limite di tempo: è a turni. **[Proposta]**

## 6. Come arrivano le mosse dalla partita

Le 92 mosse di oggi sono pensate per lo spazio. Nel duello ognuna tiene **nome, elemento e il suo disegno** (l'effetto parte sul boss), e prende comportamento e danno dalla sua **famiglia**. La famiglia si ricava da sola dal "gesto" che ogni mossa ha già nei dati; non si riscrive niente mossa per mossa. **[Proposta]**

| Famiglia | Gesti di oggi | Nel duello |
|---|---|---|
| **Colpo** | colpo su un punto, salto, scatto, linea lunga, cono, onda, colpo singolo | Un colpo forte, che lascia lo stato del suo elemento. |
| **Raffica** | pioggia, catena (e le firme a più colpi: aghi, graffi, fulmini, cristalli) | Lo stesso danno di un Colpo, diviso in più colpi piccoli (al massimo 5). Solo il primo conta per segno, stato, reazione e Squilibrio. |
| **Resta** | area che resta, trappola, evocazione | Colpo al lancio, poi danno all'inizio dei prossimi 2 turni del boss, più lo stato del suo elemento. |
| **Controllo** | risucchio, esca (e stordimenti) | Poco danno. Il boss è **frastornato** nel suo prossimo turno: l'anello si stringe più piano, quindi parare e schivare è più facile. *(vita dei mostri)* Le mosse **esca** fanno da **provocazione**: il prossimo attacco del boss va sul mostro che l'ha lanciata, così si protegge chi è ferito. |
| **Difesa** | protezione del domatore, barriera | Scudo che assorbe il prossimo colpo che passa, oppure cura, secondo la mossa. *(vita dei mostri)* Su un bersaglio scelto dal giocatore: il domatore o un mostro. Le cure **rialzano anche un mostro KO**, con un quarto della vita. |
| **Potenziamento** | potenziamento | La squadra fa più danno per 2 giri. |

*(vita dei mostri, Davide 2026-12-21)* La medusa allo stadio 3 salva sé stessa e il domatore anche nel duello (torna stadio 1; nel duello non ricresce).

*(vita dei mostri, Davide 2026-12-19)* Le mosse nel duello restano **per famiglie**: niente effetto scritto mossa per mossa (scartato). Le famiglie hanno tutti i mattoncini scelti da Davide: danno in un colpo o in più colpi, danno nei turni dopo, stati degli elementi, frastornare, cura o scudo su domatore o mostri, provocazione, potenziamento, rialzare un KO. Senza una mossa di cura in squadra, un KO nel duello è per sempre.

**Gli stati a turni** *(vita dei mostri, Davide 2026-12-19)*. Ognuno dura fino alla fine del giro dopo:

| Stato | Nel duello |
|---|---|
| Bruciatura (Fuoco) | Danno all'inizio di ogni turno del boss. Un'altra mossa di Fuoco la fa crescere e durare di più. |
| Rallentato (Acqua) | Come frastornato: l'anello si stringe più piano. |
| Sbilanciato (Terra) | La prossima mossa, di qualsiasi elemento, riempie lo Squilibrio anche senza debolezza. |
| Indebolito (Natura) | I suoi colpi fanno meno danno. |
| Confuso (Aria) | Metà dei colpi del suo prossimo attacco colpiscono lui (arrotondata per eccesso: il primo, il terzo...; nel codice dal passo V10). |
| Carico (Fulmine) | Il prossimo colpo che lo prende fa una scarica di danno in più. |
| Armatura rotta (Metallo) | Prende più danno. |
| Corrotto (Corruzione) | Prende più danno dalla squadra, ma fa più danno a domatore e mostri. |
| Stordito / terrorizzato (mosse di controllo) | Salta il suo prossimo attacco. |

**Il danno. [Proposta]** I numeri di danno di oggi non si possono portare nel duello così come sono: sono pensati per colpire tanti nemici insieme, e vanno da 2 a 150 per mosse che costano lo stesso Focus. Nel duello il danno di partenza lo dà la famiglia (un numero per famiglia nel file del duello: per esempio Colpo 30, Resta 15 più 10 a turno, Controllo 10, attacco base 10). Su quello contano, come oggi, il mostro (Potenza, livello, stadio, carte statistica), i potenziamenti sul danno presi in partita (nella stessa proporzione) e la debolezza o la resistenza del boss. Una singola mossa si può correggere a mano nel file. L'All-Out resta "somma degli attacchi base ×3", coi numeri del duello.

Per le mosse firma, che non hanno un gesto, la famiglia viene dal loro effetto. La tabella è un file di dati, con la possibilità di correggere a mano una singola mossa.

## 7. Cosa passa dalla partita al duello

| Dalla partita | Nel duello |
|---|---|
| I 3 mostri, col loro stadio e il loro aspetto | Gli stessi. |
| Livello, stadio, statistica Potenza, carte statistica | Fanno il danno, con lo stesso calcolo di oggi. |
| Le mosse imparate (fino a 4 a mostro) | Le stesse, tradotte per famiglia. |
| Potenziamenti delle mosse | Contano quelli sul danno, in proporzione (una mossa col danno a +20% fa +20% anche nel duello); area, gittata e ricarica no. |
| Vita del domatore | La stessa, ma si entra con almeno metà vita. **[Proposta]** |
| Vita dei mostri *(vita dei mostri)* | La stessa che avevano a 10:00; chi a 10:00 è KO entra con un quarto della vita. Vita, Difesa e Difesa magica come nella partita. |
| Focus e carica dell'All-Out | Gli stessi. |
| Classe | Per ora solo la regola base dell'All-Out. |
| Passive, alterazioni, meccaniche di linea | Non contano (vedi sezione 2). |

## 8. Il boss

- **Che creatura è. [Proposta]** Una creatura di stadio 3 di una linea, più grande, corrotta come gli élite (viola, occhi rossi), con un secondo elemento aggiunto. Era la risposta consigliata nel piano del 2026-12-04; si cambia quando arriveranno le linee a due elementi.
- **Quali elementi. [Proposta]** Una coppia fissa scritta nel file del boss. Per la prova: la linea del tasso (Corruzione) con Fuoco come secondo elemento. È un segnaposto: si cambia modificando il file.
- **I suoi attacchi.** Ognuno è un file di dati: nome, elemento (per colore e suono, e *(vita dei mostri)* per le debolezze e resistenze dei mostri che colpisce), etichetta "fisico" o "magico" *(vita dei mostri)*, danno per colpo, quanti colpi e con che ritmo, quanto in fretta si stringe l'anello. Per la prova ne bastano 4, di ritmo diverso (uno lento e pesante, uno a tre colpi regolari, uno con una finta, cioè una pausa prima dell'ultimo colpo, uno veloce).
- **Vita.** Tale che il duello duri 6-10 giri con una squadra normale.

## 9. Per chi lo costruisce

**Cosa c'è di nuovo**

- Una scena a parte, `scenes/boss_duel.tscn`, con un suo sistema dei turni e la sua interfaccia. Non usa l'orda, le zone, né il sistema Tempo della partita: ha un suo orologio, che va col tempo vero (le finestre del tasto a tempo sono in secondi veri).
- Dati nuovi: il boss e i suoi attacchi (`data/bosses/`), la configurazione del duello (`data/config/duel.tres`: finestre di parata e schivata, costi e ricariche del Focus, giri degli effetti, tabella gesto → famiglia ed effetto → famiglia, correzioni per singola mossa, danno base delle reazioni).
- Una "fotografia" della squadra che la partita consegna al duello: mostri, stadio, livello, mosse con il loro danno già calcolato, vita, Focus, carica, classe. La partita la compone dai segnali che i sistemi mandano già; dove manca un dato (per esempio il moltiplicatore di Potenza per le mosse) si aggiunge un segnale, non una lettura diretta delle variabili di un altro sistema.

**Cosa si riusa così com'è**

- `TypeChart` (`data/types/chart.tres`) per debolezze e resistenze a due elementi, e l'elenco delle reazioni con i loro nomi e numeri.
- `TechniqueData` e `MonsterData`: nome, elemento, danno, numero di colpi, gesto, effetto, disegno.
- Sprite, shader della corruzione e del contorno, filtro HD-2D, ornamenti di `scripts/ui/ornate_ui.gd`.
- `AttackEffects` con `VolumeEffects` per far partire sul boss il disegno di ogni mossa (ogni scena con il primo deve avere il secondo: `python3 tools/wire_volume_effects.py`).
- `SoundSystem` (nodo `Sounds`): i suoni per elemento di attacco base e mossa. I suoni nuovi (anello che si stringe, parata, schivata, contrattacco, colpo preso) si aggiungono al forno dei suoni.

**Lasciato a chi costruisce**

- Le firme legate a una meccanica di linea che nel duello non c'è (per esempio Wing Frenzy e Blow a Fuse) passano dalle correzioni per singola mossa: una famiglia scelta a mano.
- Un élite ancora vivo a 10:00 sparisce con l'orda.

- Se il duello è un cambio di scena vero o uno strato sopra `main.tscn` con la partita ferma, purché la partita non venga letta direttamente.
- Camera fissa nel duello: gli sprite prendono la direzione da `CameraConfig.sprite_basis` (regola 4), senza billboard.
- Come passare il risultato alla partita: `run_ended` deve partire come oggi, così schermata finale, registro di playtest e musica continuano a funzionare. Il registro scrive anche "vinto battendo il boss" o "perso contro il boss".
- Musica: quella della partita con lo strato dell'élite acceso.
- I nomi dei tasti nel progetto e l'aspetto di dettaglio dell'interfaccia.

**Controlli automatici.** Come per gli altri sistemi: una prova che gioca il duello da sola in tre modi (para tutto, schiva tutto, non preme mai) e controlla danni, Squilibrio, a terra, reazioni, Focus, vittoria e sconfitta.

## 10. Ordine di lavoro

1. **D1 — Prova del cuore.** Scena di prova (`scenes/tests/test_boss_duel.tscn`) con una squadra fissa e il boss: turni, mosse come danno ed elemento, 4 attacchi del boss, schivata e parata a tempo, vittoria e sconfitta. Grafica minima. **Davide la prova e dice se il tasto a tempo diverte.** Se no, ci si ferma qui e si ripensa.
2. **D2 — Regole degli elementi.** Squilibrio, a terra, All-Out, segni, reazioni, Focus come moneta, contrattacco. *(vita dei mostri)* Più gli stati tradotti a turni e la vita dei mostri nel duello (attacchi del boss sui mostri, KO, sconfitta con tre KO): sono i passi V9 e V10 del "Piano: la vita dei mostri" in `DIARIO.md`, che si fanno qui.
3. **D3 — Famiglie delle mosse.** Raffica, Resta, Controllo, Difesa, Potenziamento. *(vita dei mostri)* Con provocazione, cura e scudo sui mostri, rialzo dei KO.
4. **D4 — Regia.** Disegni delle mosse sul boss, suoni, inquadrature, scritte ("DEBOLE!", "A TERRA", "REAZIONE: …", "PARATA!").
5. **D5 — Collegamento alla partita.** A 10:00 annuncio, l'orda sparisce, si entra nel duello con la squadra vera; vittoria, sconfitta, registro di playtest.
6. **D6 — Documenti e prova generale.** `docs/DESIGN.md` e `CLAUDE.md` aggiornati, prova di una partita intera, video.

Ogni passo ha il suo commit, la sua voce nel diario e le istruzioni per provarlo in Godot.
