# L'interfaccia mentre si gioca: "lo smalto"

*2026-12-27. Proposta di Claude, **approvata da Davide il 2026-12-27** ("Approvo, fai S1"). Davide: l'interfaccia di adesso gli sembra "tanto mobile/webgame"; ha bocciato una versione cupa ("non voglio che perda quella brillantezza, quella immediatezza") e una piatta, ha chiesto "una fusione tra persona e queen domain", e di tre dosi ha scelto "La 2, in equilibrio". Bozzetti in `docs/bozze/interfaccia/15_mentre_giochi/` (G e H), su foto vere del gioco; i numeri scritti sono di esempio.*

## Com'è

- **Pezzi scolpiti a pixel grossi** (un pixel ogni 3 dello schermo): cornice di ferro chiaro smussata, dentro uno smalto di colore puro a bande nette. Niente bagliori, sfumature lisce, caselle tutte uguali.
- **Pezzi storti e strappati** in nero e bianco netti; i musi escono dal riquadro, su raggi del colore del loro elemento.
- **Gemme** per ciò che si conta o si preme: tasti, mosse pronte, riserva, posto nella coda, costo in Focus.
- **Un carattere solo**, Grenze nero corsivo con le cifre alte (licenza OFL), parente del Grenze Gotisch dei menu. Bianco per leggere, giallo per ciò che conta, rosso per il pericolo.
- **Parole grandi di smalto solo nei momenti forti**: patto, evoluzione, All-Out. Niente lettere ritagliate né iniziali su una tessera (tolte il 2026-12-28, Davide: "è troppo uguale a persona"; lo smalto l'ha scelto lui fra tre).
- **Ogni momento ha la sua composizione**: mai due schermate di scelta uguali (regola di Davide per i menu, estesa qui).

## Dove sta ogni cosa

| Informazione | Oggi | Dopo |
|---|---|---|
| Vita e Focus del domatore | spicchio in basso a destra | medaglione in alto a sinistra |
| Riserva | spicchio in basso a sinistra | due gemme sotto il medaglione, col muso; piena o spenta = cambio pronto o no |
| Livello della squadra, esperienza | sotto le caselle | accanto alle gemme; filo giallo lungo il bordo basso |
| Vita dei mostri, mosse pronte | caselle in basso | musi in basso a sinistra, numero, barra, una gemma per mossa |
| Ardore, fame, batteria | barretta nella casella | la gemma col numero del mostro, che si riempie |
| Nome e livello del mostro, secondi di ricarica | casella | scheda di Tab |
| All-Out | sopra lo spicchio destro | in basso a destra, si riempie e diventa d'oro quando è pronto |
| Radar | alto a sinistra | disco di pietra in alto a destra; le direzioni sono gemme sul bordo |
| Orologio | alto al centro | accanto al radar |
| Luogo, evento, élite, gigante | centro in alto | uguale: vince sempre uno solo |
| Avvisi | sotto l'orologio | a destra sotto il radar, detti dal muso se parla un mostro |
| Pericoli | sotto l'orologio | a sinistra, lastra gialla, mai sopra il punto da cui scappare |
| Tasto da premere adesso | sopra le caselle | in basso al centro |
| Quello che dura (temporale, quarto…) | sotto il radar | sotto l'orologio, una riga |

**Cambiano due decisioni di Davide del 2026-12-21 e 24:** il radar passa da sinistra a destra, e gli spicchi negli angoli in basso non ci sono più. Le regole delle zone (una cosa sola al centro, due avvisi al massimo, un tasto alla volta) restano.

## Le altre schermate

- **Focus** (G3): le mosse sono lame accanto al mostro, quella scelta grande col bordo bianco; la coda in alto a destra.
- **Presentazione** (H4), **raffica** (H5: si vede solo la scena, il nome e quanti colpiti), **All-Out** (H6).
- **Carte** (G4) e mossa da imparare: mostro grande a sinistra, scelte a destra.
- **Patto** (H1): la creatura strappata a metà, ancora corrotta di qua, già sua di là; i tre prezzi sotto. "Chi lasci" e "mosse d'inizio" seguono, nella stessa cornice.
- **Evoluzione** (H2), **cimelio** (H3: tre pietre, quella guardata si accende), **premi** (H7: la squadra in piedi, si sceglie chi).

**Fuori da questo progetto:** pausa, mappa, squadra, cimeli appesi, prima schermata, fine partita (piacciono a Davide e non si toccano); squadra offerta e guardaroba (hanno già il loro progetto al tramonto); **il duello**, che resta com'è e si decide dopo.

## Come si costruisce

Tre strade considerate:

1. **Uno shader che scolpisce** (scelta): riceve i vertici del pezzo, la cornice, lo smalto e quanto è pieno, e disegna sulla griglia da 3 pixel. Un pezzo può avere qualunque forma, muoversi e riempirsi senza immagini nuove.
2. Pezzi sfornati come immagini: identici ai bozzetti, ma ogni misura e inclinazione vuole la sua.
3. Tutta l'interfaccia a 640x360 ingrandita: la più semplice, ma le scritte diventano illeggibili.

- Un attrezzo comune (`scripts/ui/enamel.gd`, shader `enamel`, misure e colori in `data/config/enamel.tres`): lama, lastra, gemma, scheggia, raggi, muso, scritta, parola grande (`EnamelWord`). Vetrina: `scenes/tests/test_enamel.tscn`.
- I sistemi non cambiano: stessi segnali, stesse frasi, stessi tasti. `HudMessage` e le zone restano; cambia chi disegna.
- La veste Elettrico resta per il duello.
- Lo shader nuovo va in `shader_warmup.tres`.

## Cosa deve restare vero

- Ogni informazione di oggi si trova ancora, giocando o con Tab: lo controllano le prove, voce per voce.
- Niente scritte sotto i 24 punti (oggi il limite è 16) e niente si copre, con 2, 3 e 4 mostri e coi nomi più lunghi.
- Nel Focus e nella raffica lo schermo si pulisce come adesso.
- Sul PC di Davide restano 60 fps con 300 nemici.

## Passi, uno alla volta, col giudizio di Davide dopo ognuno

- **S1. Il basso e il domatore:** gli attrezzi, medaglione, riserva, squadra, All-Out, esperienza. **Fatto e approvato il 2026-12-27** ("Va bene, fai S2").
- **S2. L'alto:** radar, ora, luogo, avvisi, pericoli, tasti, ciò che dura; gigante, eventi, attività, ostacoli, passaggi. **Fatto il 2026-12-27. Giudizio di Davide: la veste piace, ma lo schermo è troppo pieno ("molto bello ma forse troppo", "troppo pesante per il tipo di gioco, ci serve anche della pulizia a schermo").**
- **S2b. Lo schermo pulito, prima di S3. Fatto e approvato il 2026-12-28 ("Va bene, fai S3").** Davide ha scelto la 2: "Va bene, costruisci 'Respira' ma aumenta la minimappa". Il radar è largo 190 (nel bozzetto 132, prima 216). Misurato nel gioco: copre il 6% mentre si combatte e il 22% quando arriva tutto insieme e i testi sono ancora aperti (prima 30% e 56%). Ritocchi chiesti da lui lo stesso giorno: radar largo 232, domatore e mostri più grandi di un quarto, l'All-Out come barra gialla sotto il Focus, e quando è pronto i musi si caricano di luce (copre il 7-8% dello schermo combattendo e il 23% nel momento più affollato). Gli avvisi sono notifiche laterali che si aprono, si chiudono e si tolgono (tasto N).
- **S3. Il Focus:** mosse, coda, mira, presentazione, raffica, All-Out. **Fatto e approvato il 2026-12-28 ("Va bene, fai S4")** (piano in `docs/superpowers/plans/2026-12-28-interfaccia-s3-focus.md`, foto in `docs/bozze/interfaccia/18_focus/`).
- **S4. Le carte e la mossa da imparare.** **Fatto e approvato il 2026-12-28 ("Va bene, fai S5")** (piano in `docs/superpowers/plans/2026-12-28-interfaccia-s4-carte.md`, foto in `docs/bozze/interfaccia/19_carte/`).
- **S5. Patto ed evoluzione.** **Fatto e approvato il 2026-12-28 ("Va bene, fai S6")** (piano in `docs/superpowers/plans/2026-12-28-interfaccia-s5-patto-evoluzione.md`, foto in `docs/bozze/interfaccia/20_patto_evoluzione/`).
- **S6. Cimelio, premi, squadra offerta, conferma della tana.** **Fatto e approvato il 2026-12-28 ("Va bene, fai S7")** (piano in `docs/superpowers/plans/2026-12-28-interfaccia-s6-brughiera.md`, foto in `docs/bozze/interfaccia/21_brughiera/`).
- **S7. Prova generale:** partite automatiche intere in brughiera, arena e canyon, foto di tutto. **Fatta il 2026-12-28** (`docs/superpowers/plans/2026-12-28-interfaccia-s7-prova-generale.md`).

Fra S1 e S6 convivono pezzi nuovi e vecchi: è previsto. Fino al suo sì si lavora sul ramo, non nel gioco principale.

## Lo schermo pulito: tre proposte (2026-12-28)

*Di Claude; Davide ha scelto la 2 il 2026-12-28, con la minimappa più grande. Bozzetti in `docs/bozze/interfaccia/16_schermo_pulito/`, su una battaglia vera del gioco (sorgenti `P_*.html` e `parts7.js` in `15_mentre_giochi/sorgenti/`). La percentuale è quanti pixel dello schermo l'interfaccia copre: per oggi misurata nel gioco (mondo spento, si contano i pixel disegnati), per le proposte sui bozzetti con gli stessi messaggi.*

| | mentre combatti | quando succede tutto insieme |
|---|---|---|
| Oggi | 30% (squadra 10, domatore 7, luogo 5, All-Out 4, radar 4) | 45% |
| 1. Più piccola | 9% | 16% |
| 2. Respira (consigliata) | 4% | 10% |
| 3. Addosso al gioco | meno dell'1% | 4% |

Vale per tutte: via il nero dietro ai pezzi, stessa veste (smalto, pezzi storti, musi, gemme), niente scritte sotto i 24 punti, e quello che sparisce si legge tenendo premuto Tab.

- **1. Più piccola.** Gli stessi pezzi di oggi, grandi circa la metà. Si vede sempre tutto; è la meno rischiosa e la meno pulita.
- **2. Respira.** A riposo: volto piccolo con vita e Focus come fili, tre musi su rombo col filo della vita, nome del luogo e nemici rimasti, radar e ora, la gemma dell'All-Out che si riempie. **Un pezzo cresce solo quando gli succede qualcosa**: la vita del domatore quando è poca, un mostro quando è ferito grave (col suo numero), una gemma accanto al muso finché una mossa si ricarica (nessuna gemma = tutto pronto), l'All-Out che torna lastra d'oro quando è pronto. Premio, righe sotto agli avvisi e nome di ciò che dura si leggono all'arrivo, poi si ritirano: dell'avviso resta una riga, di ciò che dura una gemma.
- **3. Addosso al gioco.** Vita e Focus sono due archi ai piedi del domatore, la vita dei mostri è sotto di loro, negli angoli restano l'ora e la gemma dell'All-Out; niente radar né nome del luogo se non con Tab. È la più pulita, ma in mezzo all'orda gli archi si coprono e si perde la veste che gli piace.
