# Quattro boss, uno per partita

*2026-12-24. Davide ha chiesto "Altri due boss" e poi ne ha scelti **tre**: Lombrico, Squalo e Sfinge. Con Rampasso fanno quattro. Il resto di questo progetto è una proposta di Claude, **approvata da Davide il 2026-12-25** ("Approvo i boss"). **S1, S2 e S3 sono fatti** (2026-12-25; S2 dopo il suo "Sì, fai il sorteggio", S3 dopo "Sì, fai le regole"). **Giudizio di Davide, 2026-12-25: "Vanno bene".***

**Già deciso da Davide:** il boss si sorteggia a ogni partita (2026-12-22), e ogni roccaforte liberata lo svela un po' (`PIANO_ZONE.md`, approvato).

## 1. I quattro

| Boss | Elementi | Debole a | Resiste a |
| --- | --- | --- | --- |
| Rampasso (c'è già) | Corruzione e Fuoco | Acqua, Terra | Metallo |
| **Lombrico** | Fulmine e Terra | Natura, Metallo | Acqua (tanto), Fuoco, Fulmine |
| **Squalo** | Metallo e Acqua | **solo Terra** | Natura, Metallo |
| **Sfinge** | Terra e Aria | **solo Natura** | Acqua, Terra, Corruzione |

Vengono dalla tabella degli elementi del gioco. **Squalo e Sfinge hanno una debolezza sola:** se nessuno in squadra ha quell'elemento, metterli a terra è lungo. Per questo il sorteggio ha una regola (sezione 3).

## 2. Cosa li rende diversi

Stessi conti e stesso duello. Cambiano gli attacchi, il gigante nella tana e **una regola sola** a testa, che si legge sulla sua targa.

| | Lombrico | Squalo | Sfinge |
| --- | --- | --- | --- |
| **La sua regola** | **Si carica.** Ogni giro prende una scarica nel vetro; alla terza il suo attacco prende tutta la squadra. Metterlo a terra lo scarica. | **Resta piantato.** Dopo l'attacco speciale la testa a incudine resta nel terreno: il giro dopo fa un attacco in meno. | **L'enigma.** A inizio giro mostra un elemento della tua squadra: se la prima mossa è di quell'elemento, prende un colpo di Squilibrio in più. |
| **Cosa ti chiede** | Farlo cadere in fretta | Reggere il colpo grosso, poi approfittarne | Cambiare chi comincia |
| **Attacchi** | Frustata, Scosse a raffica (3 colpi), Crollo, Morso di pietra | Testata, Getti incrociati (2 colpi), Pinnata, Maglio | Artigliata, Raffica di sabbia (3 colpi), Colpo d'ala, Sguardo di pietra |
| **Attacco speciale** | Fulmine fossile | Picchiata d'acciaio | Tempesta del deserto |
| **Nella tana** | Sbuca da sotto; resta giù la testa. Mossa: Skybolt | Piomba dall'alto; resta giù l'incudine. Mossa: Rogue Wave | Salta e atterra; resta giù la zampa. Mossa: Dust Devil |

Rampasso resta com'è, senza regola: è il più semplice. *(Dal 2026-12-28 nella brughiera al suo posto c'è Il Padrone, stessi elementi, regola "Il buio": `docs/superpowers/specs/2026-12-27-boss-padrone-design.md`.)*

*Come sono fatte (passo S3; i dettagli e i numeri sono scelte di Claude):*

- **Si carica.** La carica sale quando tocca a te, quindi con tre cariche hai ancora un turno per metterlo a terra. Poi il primo attacco non speciale prende tutti: il bersaglio il colpo intero, ogni altro mostro il 20% (era il 35%: abbassato il 2026-12-27, perché col corpo in 3D gli attacchi del boss prendono già più mostri). Lo scudo di un mostro ferma la sua parte. La carta di chi interviene dice quanto prenderà ognuno.
- **Resta piantato.** Se cade prima di fare lo speciale, non resta piantato. Fa sempre almeno un attacco.
- **L'enigma.** Chiede solo elementi di mosse che puoi fare in quel momento, e non due volte di fila lo stesso. L'attacco base non conta come risposta. La carta giusta porta scritto "enigma +1". Sbagliare non costa niente.
- **La Sfinge cade dopo 4 colpi di Squilibrio invece di 5**, e gli attacchi di Lombrico e Sfinge fanno un po' meno male di quelli degli altri due: senza, erano più dure delle altre.

## 3. Il sorteggio

- Uno dei quattro, deciso dal codice della partita: stesso codice e stessa squadra, stesso boss.
- **Mai uno senza rimedio:** si sorteggia fra i boss la cui debolezza ce l'ha il primo mostro scelto, o uno dei cinque guardiani che si possono reclutare in quella partita. Se non ce n'è nessuno, fra tutti.
- **Mai lo stesso di fila,** quando si può: chi si è appena affrontato si salta. *(Con un codice scritto a mano questa regola non vale.)*

## 4. Le roccaforti lo svelano

All'inizio la tana sulla mappa dice "???".

| Roccaforte libera | Cosa si scopre |
| --- | --- |
| Prima | Il primo elemento |
| Seconda (si apre la tana) | Chi è, il secondo elemento, a cosa è debole |
| Terza | La sua regola e i suoi attacchi |
| Quarta | Comincia con un colpo di Squilibrio già preso |
| Quinta | Un altro |

Le prime tre servono a **scegliere chi reclutare**; le ultime due premiano chi libera tutto. Quello che si sa sta sulla mappa grande (M) e sulla schermata della tana.

**Com'è stato costruito (scelte di Claude, da confermare):**
- Quello che si è scoperto **non si dimentica**: se il Colosso riprende una roccaforte, il boss resta svelato e i colpi di Squilibrio restano.
- Le **vene** hanno attorno nemici del primo elemento del boss, e quella del guscio nomina una sua resistenza: chi le cerca può indovinare chi è prima di liberare niente. È voluto.
- I colpi di Squilibrio della quarta e quinta roccaforte arrivano **quando si rialza** (il duello comincia con lui a terra), e si sommano allo Stendardo rubato, ma da soli non lo fanno mai cadere.
- La terza svela gli attacchi; e la regola di ognuno (passo S3).
- Con pochi codici (circa 2 su 100) l'unico boss con un rimedio è quello appena affrontato: allora può ripetersi.

## 5. I passi

| Passo | Cosa si fa |
| --- | --- |
| **S1** | I tre boss come dati: occhi rossi segnati, attacchi, forma nel duello e nella tana. Si provano dal pulsante del duello di prova (tasto B), scegliendo quale. **Davide li guarda qui** |
| **S2** | Il sorteggio e le roccaforti che lo svelano |
| **S3** | La regola di ognuno, e l'equilibrio rimisurato: 2, 3 e 4 mostri contro tutti e quattro |

## 6. Cosa resta fuori

- Le tre creature **non diventano mostri da reclutare**: per quello servono i loro tre stadi, passive, mosse e tacche. Arrivano col secondo giro delle linee.
- L'arena da 10 minuti tiene Rampasso, così le prove restano confrontabili.
- I nomi propri: per ora si chiamano "Lombrico corrotto", "Squalo corrotto", "Sfinge corrotta". Li sceglie Davide quando vuole.

## 7. Note per chi costruisce

- Un boss è un `BossData`: S1 è quasi tutto dati (`data/bosses/`), più un `MonsterData` ridotto col solo aspetto. Occhi in `data/config/eyes.tres` (`tools/eyes_check.py`).
- Lo Squalo è disteso (nello sprite è alto il 70%) e fluttua: `sprite_size` più alta, ombra sotto, e le inquadrature vanno riguardate (`test_duel_sizes`, `test_duel_hud`).
- Il duello prende il boss da `DuelSetup` (campo nuovo, vuoto = quello della scena). Chi legge `config.boss` nella brughiera (gigante, tana, vene, mappa) deve aspettare `run_drawn`, come per i luoghi. La vena del guscio dipende dalle resistenze: va sorteggiata dopo il boss.
- "Zampa" è scritto nelle frasi del gigante: la parola diventa un dato del boss (zampa, testa, incudine).
- La regola di ognuno è un genere nei dati, mai un `if` sul nome.
- Il progetto del duello nuovo (`PIANO_CLASSI.md` e lo scheletro a 3 azioni) lavora sugli stessi file: S3 va fatto dopo aver guardato a che punto è.
