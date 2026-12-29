# Frutti F1: le scelte fatte da Claude

*Costruendo il passo F1 (`2026-12-28-frutti-f1-il-colpo-che-cambia.md`) queste cose il piano non le diceva, o le diceva in un modo che non funzionava. Ogni riga: cosa, perché, cosa costa se è sbagliata. Si cambiano tutte.*

## Da far decidere a Davide

- **Con tre frutti maturi a testa il Focus, nell'arena, non serve quasi più** (tabella nel progetto, "Quanto pesano"). Se far arrivare più nemici o legare di più i frutti alle mosse si decide in F6.
- **Nel duello il colpo non cambia aspetto coi frutti**: il progetto lo vuole, il piano di F1 no. Da mettere in F2 o F3.
- **Con tre frutti maturi lo scoppio della medusa copre il domatore per un istante** (il progetto dice che si deve vedere sempre).

## Le scelte

- (prima di cominciare) Volley e ShotRoad.make ricevono in più reach e stretch — le statistiche del mostro devono contare anche in volo — costa solo due argomenti.
- (compito 1) ORBIT da solo finisce sull'anello, esce per la tangente solo se dopo c'è BACK — il piano si contraddice (la prova vuole +2*reach) — se sbagliato, le lame spariscono invece di volare via.
- (compito 1) Turn_back risponde bool (c'è un ritorno?), più is_returning(); pip ha long*0.5 — servono agli aghi e alle onde piccole.
- (compito 2) I colpi in volo sono oggetti Shot riusati (non colonne di array) — ognuno ha già strada e colpo suoi — costa un po' di fluidità, misurata nel Task 4.
- (compito 2) Le copie le fa FruitShots (non la Squadra) per chi vola; un'onda in più aspetta con strada negativa — nessun costo.
- (compito 2) Se il mostro si sposta di più di 3 unità in un fotogramma il colpo torna dov'era — niente segnale nuovo — un balzo vero non arriva a tanto.
- (compito 2) Il chiodo è in piedi, non steso — da vicino si legge meglio — solo aspetto.
- (compito 2) Foglio fruit_ring = un fotogramma per misura — il filo resta spesso uguale.
- (compito 3) Il segnale dell'orda si chiama fruit_struck, non shot_struck — due prove dei colpi legati definiscono già shot_struck in una sottoclasse dell'orda — nessun costo.
- (compito 3) Il colpo vero è quello più al centro fra le copie (FruitRecipe.lane) — se no con quattro stoccate mancava il bersaglio e l'ardore non saliva.
- (compito 3) Sul posto cerca più lontano quanto è più lungo il colpo (Cocomerone) — un colpo più lungo parte da più lontano — tocca solo l'equilibrio.
- (compito 3) "gli stessi segnali di oggi" senza frutti si prova confrontando forma, misure, danno dell'emissione coi dati, più le impronte e le prove vecchie — non un doppio registro.
- (compito 3) La portata provata è quella del colpo per la statistica del mostro (Scintillo 5,6, non 6).
- (compito 4) Chiodi e raggi sono due pezzi a parte (fruit_nails.gd, fruit_beams.gd) — FruitShots sarebbe stato troppo lungo — nessun costo.
- (compito 4) Il raggio della medusa gira e prende ognuno una volta a giro, col danno di tutto il giro (non a scatti) — a scatti la punta salterebbe i nemici e il danno sarebbe a caso — si sente come colpi più rari e più grossi.
- (compito 4) Col raggio una strada matura non rifà il giro: il raggio è 1,4 volte più grande (beam_ripe_road) — lo stesso nemico si prende una volta a scatto, quindi un giro in più non farebbe niente — numero segnaposto.
- (compito 4) Gli acini di un raggio fanno il danno del raggio in mezzo secondo — se no un raggio con Uvalanga farebbe molto più degli altri.
- (compito 4) Un colpo chiede all'orda una volta a passo e non a ogni fotogramma — misura: caso peggiore 2,96 ms con 230 colpi e 300 nemici (qui, macchina senza scheda grafica).
- (compito 5) I danni dei frutti si mostrano con `boss_state_damage` (nome del frutto e danno), `fruit_worked` solo per lo stato lasciato — riusa le scritte che ci sono — se sbagliato: scritte da rifare.
- (compito 5) La nota dei frutti va nei "boosts" della carta; sulle strisce non scelte si legge solo "frutti" — la frase intera copriva danno e costo — se sbagliato: solo testo.
- (compito 5) Il ritorno di Boomerancia porta una parte del danno già fatto, senza rifare debolezze — il piano non lo diceva — se sbagliato: un numero.
- (compito 5) Le spine di Orbitangerino pungono a ogni attacco che colpisce il mostro; i chiodi non usati restano se il boss salta il turno; gli acini scoppiano a ogni colpo di un compagno — lettura delle frasi della spec — se sbagliato: poche righe in DuelFruits.
- (compito 6) Nella partita il pannello sta in basso a destra su due colonne, non in alto al centro come nel piano — in alto copriva i mostri che attaccano — se sbagliato: due numeri.
- (compito 6) Il pannello si nasconde con `choosing_changed` (Focus e qualunque scelta), non solo nel Focus — se no 1-3 scelti nelle carte darebbero frutti — se sbagliato: un collegamento.
- (compito 6) Nel duello di prova i frutti mangiati restano ricominciando (R) e cambiando boss — se no andrebbero ridati ogni volta — se sbagliato: una riga.
- (compito 4) Il colpo prende il colore dello stato anche quando non vola (`Trace.tint`), e con uno stato solo sempre, non a turno col suo — la spec dice "guardandolo si capisce cosa ha mangiato" — se sbagliato: una riga in FruitRecipe.tint.
- (compito 7) Le sei partite non hanno lo "stesso codice": l'arena non ne ha uno, si confrontano due partite per caso — se sbagliato: numeri più ballerini.
- (compito 7) "campo vuoto" = meno di 8 nemici in campo — il piano non lo definiva — se sbagliato: un numero della prova.
- (compito 8) Foto e filmato stanno in una scena a parte (test_fruit_tour), nella brughiera e nell'arena, invece che in test_fruit_attacks — la prova dei conti spegne l'orda e lì non si vedrebbe niente — se sbagliato: nessun costo.
- (dopo la revisione) Con Chiusura corrono lungo i fili anche copie e acini, una volta per colpo; i chiodi no — le copie sul posto già lo facevano — se sbagliato: un campo.

## Piccolezze trovate dalla revisione, rimandate

- Ricominciando (R, C, F7) coi colpi ancora in aria, quelli restano in memoria: pochi per volta.
- Nel duello, col boss congelato da Fermo immagine, il ritorno di Boomerancia scrive un danno che non fa.
- Un nemico che entra ed esce dal raggio della medusa può essere preso due volte in meno di un giro.
- La parola "bruciatura" è fissa per ogni frutto che lascia uno stato: va presa dai dati prima del secondo frutto così (F3).
- Un nemico mutato e diventato il più grosso di tutti può essere sfiorato senza essere preso, sul bordo.
- Susinferno mangiato a metà di una raffica del colibrì blocca gli aghi che mancavano.
- `docs/DESIGN.md` dice ancora che dei frutti nel gioco non c'è niente: si aggiorna col sì di Davide.
