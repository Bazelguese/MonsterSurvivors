# La camera del duello: sempre in movimento, mai di corsa

*Progetto, 2026-12-28. Le richieste sono di Davide; la forma e i numeri sono proposte di Claude, da approvare. Continua `docs/PIANO_REGIA_DUELLO.md` (sezione 3) e `docs/PIANO_ALLARME.md`.*

## 1. Cosa ha chiesto Davide

- "Nel duello la camera viene gestita in maniera noiosa o troppo velocemente spesso."
- Fra stacchi netti e movimento continuo: "Farei un misto ma generalmente mi piace la camera sempre [in movimento]".
- "La fase di difesa dove si rallenta l'attacco mentre si sceglie la reazione è la mia parte preferita."

**È riuscito se** i colpi si sentono pesanti, si capisce sempre chi fa cosa, e il resto del duello dà la stessa sensazione della fase di difesa.

**Non deve succedere** che il duello diventi lento, che si perda una scritta, che la fase di difesa cambi carattere, o che il movimento disturbi l'anello da premere sul domatore.

**Non cambia:** regole, danni, tasti, schermata, entrata del boss, finale.

## 2. Com'è oggi (misurato il 2026-12-28)

Tre duelli interi giocati dal bot, uno per classe (231-290 secondi). Il bot scorre i mostri ogni 1,1 secondi, quindi i cambi mentre si sceglie sono più di quelli di una persona.

| Cosa | Oggi |
| --- | --- |
| Cambi di inquadratura | 220-286 a duello, uno al secondo; il 20-27% dura meno di 0,5 s |
| Viaggi della camera | il 95% in 0,45 s o meno, anche per 14 unità |
| Chi si carica, da vicino | spesso 0,27 s |
| Partenza | di scatto, al triplo della velocità media |
| Colpo buono | 8 unità in 0,1 s |
| Mentre si sceglie | da un mostro all'altro 0,3-0,4 unità: quasi ferma |
| Colpi del boss | si arriva di fianco in 0,3 s, poi camera immobile (circa 2 s) |
| Varietà | assalto, salto e attacco base hanno la stessa inquadratura; tiro, cielo e posa ne hanno un'altra |

## 3. Le strade

- **Stacchi netti.** Veloci e asciutti, non allungano. A Davide piace di più il movimento.
- **Mai uno stacco.** Elegante, ma su certe strade lunghe la camera deve correre o far aspettare.
- **Misto con base in movimento (scelta da Davide).** Una ripresa continua; lo stacco solo dove il viaggio non racconterebbe niente.

## 4. Le regole

1. **La camera non è mai ferma e non scatta mai.** Parte piano, arriva piano, e arrivata continua a scivolare. Se le si chiede altro a metà strada curva da dove si trova, senza ripartire da zero.
2. **Una mossa, un movimento.** Non più "vicino, poi boss, poi più vicino": scende sul mostro mentre si carica, parte con lui (o col suo colpo) e arriva sul boss insieme all'impatto.
3. **Stacco solo in due casi:** dopo un taglio a tutto schermo (CHIUDE!, All-Out), e quando la strada è lunga e non c'è niente da seguire, come tornare alla generale dopo i colpi del boss.
4. **Il tempo rallenta nei momenti che contano,** come nella difesa: su debolezza, reazione e CHIUDE! il mondo quasi si ferma per circa mezzo secondo e la camera gira attorno al boss. Un colpo normale no, se no stanca.
5. **Mai uguale due volte di fila.** Ogni coreografia ha tre modi di essere ripresa: basso alle spalle, di fianco alla corsa, dall'alto che scende.
6. **Limiti misurabili,** stacchi esclusi: al massimo 30 unità e 150 gradi al secondo (oggi, fuori dalla generale, più di metà dei movimenti passa le 50 unità al secondo e circa uno su cinque i 250 gradi).

## 5. Un giro, momento per momento

| Momento | Cosa si vede |
| --- | --- |
| Scegli il mostro | La generale gira piano attorno al gruppo e si sporge di più verso chi guardi |
| Entri da vicino | Scende su di lui in circa 0,7 s; menu e tasti rispondono subito |
| La mossa | Un solo movimento dal mostro al boss; da 1,3 a circa 1,7 s |
| Colpo buono | Il mondo rallenta, la camera gira attorno al boss, poi tutto riparte |
| Il boss attacca, scegli chi interviene | **Come adesso.** Cambia solo il passaggio da un mostro all'altro: da 0,18 a circa 0,45 s, morbido |
| Hai scelto | Il tempo riparte e la camera va di fianco in un movimento solo, partendo da chi hai scelto |
| I colpi del boss | La camera continua a girare piano, invece di fermarsi |
| L'anello sul domatore | Ferma, come adesso |

Il duello si allunga di circa mezzo minuto su quattro (stima, da misurare). Invio tenuto premuto accelera come oggi.

## 6. I passi

| Passo | Cosa | Alla fine Davide |
| --- | --- | --- |
| **K1** (fatto il 2026-12-28, "Sì, fai K2") | La camera nuova su un giro solo, con 3 mostri: scelta, una mossa da vicino, una da lontano, un colpo buono, un attacco del boss con intervento | guarda lo stesso giro filmato prima e dopo, e decide |
| **K2** (fatto il 2026-12-28, "Mi piace, fai K3") | Tutte le mosse, i tre modi di riprenderle, squadre da 2, 3 e 4 | gioca |
| **K3** (fatto il 2026-12-28; "forse così è troppo": nei colpi del boss la metà, e la schermata se ne va durante gli attacchi) | Tutto il turno del boss: spazzata, pugni, presa, attacco speciale; ogni boss | gioca |
| **K4** (fatto il 2026-12-28) | Ordini, effetti che partono da soli, KO; prova generale con le misure della sezione 2 | gioca |

### Le risposte di Davide per K4

- **Ordini:** la schermata "se ne va ma rimane invece le porzioni di hud interessata". Con Soccorri resta la casella di chi si rialza, con Concentrati il Focus, con Punta il debole la barra del boss, e così via.
- **Effetti che partono da soli a fine turno:** "via finché non hanno finito". Dalla tua ultima mossa alla scelta di chi interviene è una scena sola.

### La prova generale (2026-12-28)

Tre duelli interi giocati dal bot, uno per classe, con la camera di prima e con quella nuova. I duelli non sono identici (6-8 giri con la nuova, 5-7 con la vecchia), quindi la durata si confronta a giro. Il bot sceglie più in fretta di una persona.

| Cosa | Prima | Adesso |
| --- | --- | --- |
| Camera ferma | 21-31% del tempo | 0-1% |
| Velocità massima | 185-189 unità al secondo | 30-39 |
| Tempo oltre le 30 unità | 3,4-4,9% | 0-0,4% |
| Giro più veloce | 625-964 gradi al secondo | 133-175 |
| Inquadrature che durano meno di mezzo secondo | 29-34% | 5-20% |
| Stacchi netti | 0 | 18-20 a duello, circa 3 a giro |
| Durata di un giro di duello | 29-37 s | 30-40 s |

I limiti della regola 6 (30 unità e 150 gradi) sono rispettati in tutte le scene provate una per una. Nel duello intero si passano ancora per qualche istante quando il bot sceglie una mossa mentre la camera sta ancora correndo da un'altra parte.

## 7. Per chi costruisce

- Il movimento sta in `DuelCamera`; i numeri e le inquadrature in `duel_stage.tres`. Un interruttore riporta la camera di prima, per il confronto e per le prove vecchie.
- `hold()` oggi ferma la camera da `boss_attack_started` a `boss_attack_finished` per non disturbare il tasto a tempo, che ora esiste solo sul domatore (`tamer_ring_started` / `tamer_ring_ended`). Il fermo vale solo lì. La presa usa `look_through_hold`: da rivedere in K3.
- Durante i colpi, posto della mano del boss e scritte dipendono dall'inquadratura d'arrivo (`aim()`): lo scivolare dev'essere piccolo, e va misurato quanto si spostano.
- Le regole che restano: occhi del boss mai coperti, squadra a sinistra e boss a destra, niente piante davanti (`shots()`), il numero nasce all'impatto, mai `Engine.time_scale`, mai rallentare coi colpi del boss in arrivo.
- Ogni inquadratura nuova va in `test_duel_sizes`, `test_duel_scenery` e `test_duel_hud`. `test_duel_camera` cambia dove controlla che la camera sia ferma, e misura i limiti della regola 6.
