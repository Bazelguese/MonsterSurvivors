# Monster Survivors — istruzioni per Claude Code

Questo file viene letto all'inizio di ogni sessione. Contiene le regole del progetto: seguile sempre.

## Il progetto

Un monster taming in stile Vampire Survivors, sviluppato in **Godot 4** (ultima versione stabile 4.x) con **GDScript**.
Il giocatore è un domatore con 3 mostri che combattono da soli contro un'orda; premendo un tasto (Focus) il tempo rallenta e il giocatore mira e mette in coda le tecniche dei mostri.

Il design completo è in `docs/DESIGN.md`. È la fonte di verità per regole e numeri: leggilo prima di implementare qualunque sistema. Se il design non copre un caso, chiedi invece di inventare.

## Con chi lavori

Davide progetta, non programma. Quindi:

- Spiega cosa fai in parole semplici, senza dare per scontato il gergo tecnico.
- Alla fine di ogni compito digli **esattamente come provarlo** in Godot: quale scena aprire, quali tasti premere, cosa dovrebbe vedere.
- Prima di una decisione che cambia il design o l'architettura, chiedi. Per i dettagli tecnici interni decidi tu e spiega in una riga cosa hai scelto.
- Se qualcosa non funziona e lui ti descrive un problema, chiedi i messaggi di errore dal pannello Output/Debugger di Godot.
- **Quando manda un link a un video** (reel di Instagram, TikTok, trailer): guardalo subito con `node tools/video_frames.js <link> <cartella>` e leggi i fotogrammi, prima di rispondere e senza chiedergli di scaricarlo. I dettagli sono nella skill `video-di-riferimento` (`.claude/skills/`). Non usare `yt-dlp` né `curl` su Instagram: dicono "serve il login" anche per i video pubblici.

## Fase attuale

**Fase 0 — Base tecnica: chiusa il 2026-12-01.** Gate superato sul PC di Davide (300 nemici a schermo a 60 fps; il test è `scenes/tests/test_gate.tscn`).

**Fase 1 — Il cuore: Focus: chiusa il 2026-12-01.** Davide l'ha provata e l'ha dichiarata chiusa. Il gate (Focus usato ogni 15-30 s in 10 run) è stato giudicato da lui giocando, non misurato sulle 10 run; il registro di playtest per misurarlo esiste (`scripts/ui/playtest_log.gd`). Il bilanciamento per ora non interessa: è una versione di prova.

**Fase 2 — Squadra e tipi: chiusa il 2026-12-03.** Davide ha giocato partite intere con le 8 linee (ha vinto con lemure, medusa e lumaca), gli è piaciuta e l'ha dichiarata chiusa. Piano a passi approvato da Davide il 2026-12-01: è in `docs/DIARIO.md`, alla voce "Piano della fase 2", con le decisioni prese e le domande aperte. Tratti firma, numeri e contenuti sono segnaposto: non serve rifinirli.
Contenuto: elementi con debolezze, resistenze e reazioni, knockdown, 3 classi con il loro All-Out, ondate tipizzate, level-up. I 6 mostri come forme colorate per elemento, ognuno con il suo attacco base (deciso da Davide il 2026-12-01).
Gli 8 elementi (deciso da Davide il 2026-12-01) sostituiscono i 4 tipi in ciclo: sono in `docs/DESIGN.md`, sezione "Elementi, debolezze e reazioni". Nel codice ci sono dal passo 9 della fase 2 (2026-12-01): tabella in `data/types/chart.tres`, reazioni in `data/reactions/`.
**I mostri nuovi** (deciso da Davide il 2026-12-02/03): le 8 linee evolutive a un elemento prendono il posto dei 6 mostri del folklore, tolti dal gioco col passo 20 (2026-12-03): da lì gli 8 sono il roster della scelta della squadra. Regole in `docs/DESIGN.md`, sezione "I mostri" (statistiche, livello del mostro, fino a 4 tecniche, passive, evoluzione); una scheda per linea in `docs/MOSTRI.md`. Le 8 linee a due elementi del secondo giro (`docs/LINEE_EVOLUTIVE.md`, sezioni 9-16) arrivano più avanti.
**Seguito della fase 2** (piano a passi approvato da Davide il 2026-12-03, in `docs/DIARIO.md` alla voce "Piano: le 8 linee nel gioco"): passi 14-27, poi il gate.
Gate per passare alla fase 3 (alleggerito da Davide il 2026-12-03): Davide gioca qualche partita intera con le 8 linee nuove e decide lui se la fase 2 è chiusa. Non serve vincere fino a 10:00: i numeri sono segnaposto (prima il gate chiedeva di vincere con due squadre e due classi diverse).

**Fase 3 — Élite, patto e arte. In corso dal 2026-12-03.** Élite, patto di reclutamento, boss a doppio tipo. Pipeline AI completa sui mostri del roster, style bible applicata. Gate (deciso da Davide il 2026-12-03): gli 8 mostri, in tutti e 3 gli stadi (24 disegni), sembrano della stessa mano, anche in mezzo all'orda. Si parte dagli **élite** (scelto da Davide il 2026-12-03): prima un piano a passi da approvare, in `docs/DIARIO.md`.

Fase successiva:

- **Poi:** decisione su pagina Steam e demo.

Le decisioni prese da Davide durante lo sviluppo (Focus a interruttore, costo per tecnica, numeri delle tecniche e altre) sono scritte in `docs/DESIGN.md`: nelle sezioni che toccano e in fondo, in "Decisioni prese durante lo sviluppo".

Non implementare sistemi delle fasi successive (dopo la fase 3: pagina Steam, demo) finché Davide non dice che la fase in corso è chiusa. Eccezione approvata da Davide il 2026-12-01: script di post-processing degli sprite e palette (`tools/`, `art/`), e gli sprite usati nel gioco come segnaposto (mostri carini, nemici corrotti). Quando una fase si chiude, aggiorna questa sezione.

## Regole di architettura (non negoziabili)

1. **I dati stanno fuori dal codice.** Mostri, tecniche, tratti, tipi e ondate sono `Resource` personalizzate salvate come file `.tres` in `data/`. Per aggiungere un mostro si crea un file di dati, non si scrive codice. I numeri di bilanciamento non vanno mai scritti dentro gli script.
2. **Il tempo del gioco non è il tempo del motore.** Un sistema Tempo possiede `sim_speed` (1.0 normale, 0.1 in Focus: deciso da Davide il 2026-12-03, prima era 0.15). Orda, proiettili, cooldown ed effetti moltiplicano il loro delta per `sim_speed`. UI, cursore e anteprime usano il delta reale. Non usare mai `Engine.time_scale`.
3. **L'orda non è fatta di nodi.** I nemici sono array di dati (posizione, velocità, HP, tipo, stato) aggiornati in un unico ciclo e disegnati con un `MultiMeshInstance3D`. Collisioni tramite griglia spaziale, non tramite la fisica di Godot. Niente nodo per nemico.
4. **Camera che gira solo nel Focus e nella raffica, sprite come quad rivolti alla camera.** Nel gioco normale la camera non ruota mai in orizzontale; nel Focus e nella raffica si avvicina, si abbassa e può girare a destra e sinistra (deciso da Davide il 2026-12-04; prima non girava mai). Tutti gli sprite seguono la sua inclinazione (segnale `tilt_changed`) e la sua rotazione (segnale `turn_changed`), con la direzione data da `CameraConfig.sprite_basis`; le ombre restano fisse nel mondo. Ogni sistema nuovo che disegna sprite deve collegarsi a tutti e due i segnali (prova: `scenes/tests/test_camera_turn.tscn`). Nessun billboard. *Deciso da Davide il 2026-12-03 e 2026-12-04.*
5. **Proiettili in un pool**: creati all'avvio e riutilizzati, mai istanziati e distrutti a ogni colpo.
6. **Un sistema per file.** I sistemi comunicano tramite segnali, non leggendo le variabili l'uno dell'altro.
   Eccezione decisa da Davide il 2026-12-01: l'orda offre poche **funzioni di domanda** (`nearest_enemy_position`, `hit_first_enemy`) che gli altri sistemi possono chiamare, perché un segnale non può restituire una risposta. Nessuno legge o modifica direttamente i dati dell'orda. Prima di aggiungere altre funzioni di questo tipo, chiedi. Il 2026-12-03 Davide ha autorizzato a far ricevere a `hit_first_enemy` anche l'autore del colpo. Il 2026-12-04 Davide ha autorizzato una terza funzione di domanda, `strongest_enemy_position`, per Occhi aperti.
7. **GDScript tipizzato** (`var hp: int`, `func f(x: float) -> void`), nomi in inglese nel codice, commenti brevi in italiano dove serve.

## Struttura delle cartelle

```
data/          file .tres (monsters/, moves/ (signatures/, una cartella per elemento, body/), types/, waves/, vfx/, sounds/)
scripts/
  systems/     un file per sistema: run, time, tamer, squad, horde, combat, progression, moves, evolution, monster_levels, elite_attacks, pact, summons (creature evocate), hit_effects, attack_effects, volume_effects, barrier_view, bramble_view, sounds, e altri (arena, zones, pickups, projectiles, camera_rig, all_out, spatial_grid)
  resources/   definizioni delle Resource (monster_data.gd, technique_data.gd, ...)
  ui/          HUD e overlay di debug
scenes/
  main.tscn    la scena di gioco
  tests/       una scena di prova per ogni sistema
art/
  concept/     immagini di concept da Midjourney (Godot non le importa)
  sprites/     sprite da 256 px fatti dallo script (lisci, colori originali), usati nel gioco come segnaposto
  vfx/         fogli di fotogrammi degli effetti, in pixel art: li scrive il forno, non si ritoccano a mano
  palette.hex  i colori degli elementi (32), come riferimento: gli sprite non ci vengono più ridotti
audio/
  sfx/         effetti sonori (WAV) fatti dal forno dei suoni: non si ritoccano a mano
  music/       musica fatta dal forno della musica (WAV del menù, Ogg a strati della partita): non si ritocca a mano
tools/         script di supporto fuori dal gioco (sprite_pipeline.py, video_frames.js, sfx_bake.py, music_bake.py, music_run.py con music_action.py, vfx_bake.py con vfx_core.py, vfx_lines.py, vfx_volume.py e vfx_line_volumes.py, wire_volume_effects.py; wiki_mostri.py, che fa la wiki delle linee dalle schede di docs/MOSTRI.md)
docs/
  DESIGN.md    il design (non modificarlo senza chiedere)
  DIARIO.md    il diario di lavoro (lo aggiorni tu)
```

## Come lavorare

- **Compiti piccoli.** Un sistema o una funzione alla volta. Prima di iniziare un compito grande, scrivi un piano a passi e aspetta l'ok.
- **Scena di test** per ogni sistema nuovo, in `scenes/tests/`, prima di collegarlo al gioco.
- **Overlay di debug** sempre attivo in sviluppo: fps, numero di nemici, Focus, carica dell'All-Out (quando esisteranno).
- **Verifica prima di dire "fatto".** Apri il progetto con Godot in modalità headless per controllare che si carichi senza errori di script. Se non puoi verificarlo, dillo.
- **Godot: autorizzazione permanente.** Davide ha autorizzato una volta per tutte Claude a scaricare Godot 4.7 dal sito ufficiale (GitHub di godotengine) e a eseguirlo da riga di comando, in ogni sessione. **Non chiederlo mai più.** Si usa `tools/godot.sh` (lo scarica la prima volta), per esempio `tools/godot.sh --headless --path . --import`.
- **Git**: un commit per ogni compito che funziona, con un messaggio chiaro in italiano. Se qualcosa si rompe si torna indietro.
- **Diario**: a fine compito aggiungi due righe in `docs/DIARIO.md` (data, cosa è stato fatto, cosa resta aperto).

## Suoni nel prototipo

**Suoni fatti dal codice (dal 2026-12-04, deciso da Davide):** come per gli effetti visivi, nessun file registrato. Il "forno dei suoni" (`tools/sfx_bake.py`) ha una ricetta per suono (onde, rumore, filtri, eco) e scrive i WAV in `audio/sfx/`; `python3 tools/sfx_bake.py --preview <cartella>` disegna anche forma d'onda e spettrogramma di ognuno (Claude non può ascoltarli: li giudica Davide). Nel gioco li suona il sistema `SoundSystem` (`scripts/systems/sounds.gd`, nodo `Sounds` in `scenes/main.tscn`): lettori creati all'avvio e riusati, un limite di copie insieme per suono, tre canali (Mondo, Interfaccia, Musica); in Focus Mondo e Musica si ovattano e i suoni del Mondo vanno più lenti e gravi (deciso da Davide il 2026-12-04). Attacco base e tecnica hanno un suono per elemento (`data/sounds/elements/`). Focus: apertura e chiusura, lista (cursore, cambio di mostro, tecnica scelta, indietro), cristallo della coda, annuncio, un fendente per cut-in, finale della raffica e nemici a terra subito dopo un colpo. **Un solo sistema audio** (deciso da Davide il 2026-12-04: l'`AudioSystem` di un'altra sessione, con i suoni CC0, è stato tolto); ogni scena di prova del Focus ha il nodo `Sounds`. Partita (passo S5): nemico eliminato (uno per fotogramma, anche se ne cadono tanti), domatore colpito e a terra, élite che carica l'attacco, attacco che si abbatte, élite a terra. **Volume generale** (`master_volume_db` in `sounds.tres`, canale Master): -10 dB, abbassato da Davide il 2026-12-04 perché era troppo forte; in più Mondo e Interfaccia a -5 dB (gli effetti erano ancora forti). Interfaccia (passo S3): scelta della squadra (segnali `choice_changed` e `choice_refused` di `squad_select.gd`), level-up, carte, rimescolata, evoluzione, oggetti raccolti, mostro che sale di livello. Ogni suono è un file di dati in `data/sounds/` (volume, variazione di tono, copie insieme); quale suono per ogni momento sta in `data/config/sounds.tres`. **Musica (passo S4, "Avventura fantasy" scelta da Davide il 2026-12-04):** la scrive il forno della musica, `tools/music_bake.py` (riusa gli strumenti di `sfx_bake.py`): archi, arpa, flauto, violino, basso e un ritmo leggero, 16 battute (~40 s) in `audio/music/`, in stereo, con il punto di ripetizione scritto nel file (Godot lo legge da solo). La suona un lettore a parte del `SoundSystem` (`play_music`, `stop_music`; parte da sola se `music_on_start` è vero), sul canale Musica: in Focus si ovatta e va più lenta e grave (`focus_music_pitch` in `sounds.tres`, deciso da Davide: "ovattata e lenta"). Quella è la musica del **menù** (schermata della squadra). **Musica della partita** (deciso da Davide il 2026-12-04): Battaglia orchestrale o Rock sinfonico, **una a caso per partita**, scritte da `tools/music_run.py` (strumenti in `tools/music_action.py`, dove ci sono anche le 4 proposte iniziali): ~1:30 in quattro parti, **cinque strati** (Ogg in `audio/music/<brano>_<1-5>.ogg`, lunghi uguali) che si accendono ai secondi della partita di `layer_times` in `sounds.tres`, sempre all'inizio di una battuta, più lo **strato dell'élite** (`_elite.ogg`: coro, campane, tamburi di guerra e tromboni / organo, coro, doppia cassa) che con un élite in campo suona al posto della melodia (Davide: l'élite ha "un cambio tutto suo", non porta al massimo), e due colpi (annuncio e vittoria). Dati: `MusicTrackData` (`data/sounds/music_battle.tres`, `music_rock.tres`); nel `SoundSystem` un lettore sincronizzato (`AudioStreamSynchronized`). Si ascoltano in `scenes/tests/test_sounds.tscn`. (c'è anche il pulsante della musica) **Video con l'audio per Davide:** `scenes/tests/test_sounds_video.tscn` (partita automatica con il nome di ogni suono scritto a schermo) registrata con il Movie Maker di Godot: `xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . --write-movie <file>.avi --fixed-fps 30 res://scenes/tests/test_sounds_video.tscn -- --seconds=90 --quit-at-end` (le altre opzioni sono quelle di `test_autoplay`), poi `ffmpeg` per farne un MP4. Piano a passi (S1-S5) in `docs/DIARIO.md`, alla voce "Piano: i suoni". Sono segnaposto (DESIGN.md).

## Grafica nel prototipo

**Effetti di colpi e tecniche (dal 2026-12-03):** pixel art fatta dal codice, sul modello di pixelfx indicato da Davide. Ogni effetto è una piccola simulazione scritta in `tools/vfx_bake.py` (il "forno"), che la disegna a bassa risoluzione e salva i fotogrammi in `art/vfx/` e i dati in `data/vfx/`. Il gioco (`AttackEffects`) li riproduce e li colora con la scala dell'elemento (`data/config/vfx_ramps.tres`). Gli strumenti di disegno sono in `tools/vfx_core.py`, gli effetti delle 8 linee di mostri in `tools/vfx_lines.py`; nel gioco questi ultimi stanno nella "libreria" di `data/config/attack_effects.tres` e si scelgono dai dati (`vfx_sheet` di una tecnica, `base_attack_vfx_sheet` di un mostro). Si guardano tutti in `scenes/tests/test_vfx.tscn`. Per cambiare o aggiungere un effetto si modifica il forno e si rilancia `python3 tools/vfx_bake.py --preview <cartella>`, guardando le anteprime prima di dire che va bene.

**Effetti a volume vero (dal 2026-12-03, deciso da Davide: il gioco è in 2.5D):** gli effetti si stanno rifacendo perché occupino davvero lo spazio. Un effetto a volume (`VfxVolume`, in `data/vfx/volumes/`) ha tre parti: un foglio steso a terra, un foglio in piedi rivolto alla camera e un elenco di cose che volano (scintille, sassi, fuoco, fumo), mosse una per una dal sistema `VolumeEffects` con altezza, rimbalzo e ombra. Si scrivono in `tools/vfx_volume.py`. `AttackEffects` passa al sistema a volume gli effetti già convertiti (campi `*_volume` in `data/config/attack_effects.tres`: vuoto = torna il foglio piatto). Un effetto a volume può anche restare per i secondi che gli si chiedono (i fogli ripetono la parte centrale, le cose che volano ripartono a ogni giro), seguire il domatore, e avere la parte in piedi in più punti (ogni lingua di fuoco e ogni spuntone al suo posto). Convertiti: scoppio, colpo a terra, colpo a segno, polvere dei passi, caduta, nemico eliminato; quelli che restano (fiamme, spuntoni, nebbia, gorgo, scudo, cura, esca); e gli effetti delle linee di mostri (`tools/vfx_line_volumes.py`, che riusa i disegni di `vfx_lines.py` dividendoli in parte a terra e parte in piedi con `PartFrame`; nel gioco `library_volumes` in `data/config/attack_effects.tres`, nello stesso ordine di `library`). Si guardano tutti in `scenes/tests/test_vfx3d.tscn` (camera che gira, solo per le prove). Ogni effetto a volume usato va anche nell'elenco `volumes` di `data/config/volume_effects.tres`. Gli effetti lungo un cono o una linea: **deciso da Davide il 2026-12-03, a terra restano solo la crepa e le onde d'acqua** (il loro foglio piatto, che `VolumeEffects` gira nella direzione del colpo e allunga); ciò che vola non va dipinto sul terreno. Gli altri usano i "pezzi che volano" (campi `flier*` di `VfxVolume`; nel forno `FLIER` e `fliers()`), sempre con la loro ombra a terra, in due modi. Pezzi piccoli che partono a ventaglio e frenano (foglie, folate della ventata, onde dello sguardo): un foglio disegnato rivolto a destra, di cui ogni copia vola a mezz'aria stesa nel verso in cui va, col lato largo verso la camera. Oppure un pezzo lungo quanto il colpo (`SPANS = True`: stoccata, getto, piuma, scintilla, morso): lo stesso disegno di prima, ma sollevato da terra lungo la direzione (`stood()` in `tools/vfx_line_volumes.py`). Restano solo fogli piatti: l'ago (è un proiettile), la tagliola del gioco (va potuta togliere prima del tempo) e l'anteprima fantasma della mira. **Gerarchia (prova, chiesta da Davide il 2026-12-04):** gli effetti degli attacchi base partono a forza ridotta (`base_attack_strength` in `data/config/attack_effects.tres`: fogli e cose che volano diradati a scacchi, meno luce), quelli delle mosse a forza piena. `AttackEffects` lo dice a `VolumeEffects` con un segnale a parte, `volume_strength_changed`: il segnale `volume_requested` non va cambiato, perché lo ascoltano le prove delle mosse. **Ogni scena che ha `AttackEffects` deve avere anche `VolumeEffects`**, altrimenti lì gli effetti a volume non si vedono: per una scena nuova basta lanciare `python3 tools/wire_volume_effects.py`, che aggiunge nodo e collegamenti mancanti.

**Ombre e luce sugli sprite (dal 2026-12-03):** mostri, nemici e domatore fanno ombra a terra (la loro sagoma stesa sul terreno, sempre dalla stessa parte qualunque sia l'inclinazione della camera) e si accendono per un attimo quando un effetto a volume fa luce lì vicino. Numeri in `data/config/sprite_shade.tres`. Le ombre dei nemici non costano conti in più: sono lo stesso MultiMesh dell'orda disegnato una seconda volta con lo shader `enemy_shadow`; la posa è condivisa in `shaders/enemy_anim.gdshaderinc`. La luce arriva dal segnale `lights_changed` di `VolumeEffects`.

**Atmosfera (dal 2026-12-03):** stile HD-2D alla Octopath Traveler. Un filtro sullo schermo (`scenes/hd2d_filter.tscn`, numeri in `data/config/hd2d.tres`) dà sfocatura a modellino, bagliore, colori caldi e angoli scuri; in Focus la scena si scurisce attorno al mostro scelto. Scintillii in `scenes/sparkles.tscn`. L'interfaccia del Focus usa gli ornamenti di `scripts/ui/ornate_ui.gd` (blu notte, fili dorati, rombi).

**Nemici corrotti (dal 2026-12-03, deciso da Davide):** i nemici sono le creature delle 8 linee (stadi 1 e 2; il 3 per élite e boss) passate nello shader della corruzione (`shaders/corruption.gdshaderinc`, numeri in `data/config/corruption.tres`): sagoma viola con un velo che si muove piano, bordo lilla e **occhi SEMPRE rossi** (mai spegnibili; unica eccezione, decisa da Davide il 2026-12-04: si spengono mentre un élite si purifica col patto, perché torna alleato; occhi segnati a mano per sprite in `data/config/eyes.tres`, controllo con `python3 tools/eyes_check.py <png>`). Nessun colore dell'elemento sui nemici: lo dice l'icona sopra di loro. Un nemico è una creatura col campo `monster` + `stage` di `EnemyData`; la parte di stadio 2 cresce con la run (`stage_two_share` dei tratti delle ondate). Vetrina: `scenes/tests/test_corruption.tscn`.

Forme segnaposto: capsule, sfere, quad colorati. In più, dal 2026-12-01, gli sprite di `art/sprites/` come segnaposto: ogni mostro e nemico ha un campo `sprite` nei dati; se è vuoto resta la forma colorata. Gli sprite si importano senza compressione né sfumature (`detect_3d/compress_to=0` nei file `.import`). Colori per elemento: Fuoco rosso, Acqua blu, Terra marrone/ocra, Natura verde, Aria azzurrino, Fulmine giallo, Metallo grigio, Corruzione rosa. L'orda viola. Il domatore bianco. Gli alleati con un contorno o un alone che li distingua dall'orda.
