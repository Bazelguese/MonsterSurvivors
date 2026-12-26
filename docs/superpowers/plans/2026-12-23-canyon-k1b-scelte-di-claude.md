# Canyon, passo K1b — le scelte fatte da Claude durante il lavoro

*2026-12-23. Il passo K1b (contorno, sagome nella vetrina, controlli tutto attorno) è stato costruito da più agenti, ognuno con il suo revisore, coordinati da Claude. Qui ci sono tutte le decisioni prese al posto di Davide per non fermare il lavoro, nell'ordine in cui sono state prese, e le cose piccole rimandate. Per il piano vedi `docs/superpowers/plans/2026-12-22-canyon-k1b-contorno.md`, per il racconto e per "cosa non convince ancora" il diario (`docs/DIARIO.md`, voci "Canyon, K1b").*

```text
Sono in ordine di tempo. Per ognuna: cosa ho deciso, perché, e cosa costa se ho sbagliato.
Quelle segnate con [TUA] toccano come appare o come si comporta il gioco: se non ti vanno, si cambiano.
Le altre sono scelte tecniche interne.

1. Un commit con tre controlli del forno ancora rossi.
   La regola della camera è stata scritta in un compito e il contorno che la rispetta nel compito dopo,
   per poterli rivedere uno alla volta. Costo se sbagliato: nessuno, il compito dopo li ha messi a posto.

2. Se il controllo "quanto è scuro" fosse fallito guardando in altre direzioni, non avrei ritoccato i toni.
   I toni sono una scelta tua. Non è servito: passa in tutte e otto le direzioni. Resta però un posto,
   fuori dai punti che il controllo guarda, appena sopra il limite (0,181 contro 0,18): foglio 16.  [TUA]

3. La regola "l'occhio della camera non entra nella roccia" ha due famiglie.
   Le viste alte (28 su 30) devono riuscirci da sole. Le due più basse (la rincorsa) ci riescono solo se
   la camera si alza sopra la roccia, come avevi approvato nel progetto ("la camera ravvicinata si alza
   un po' vicino a una roccia"). Per queste ho chiesto che al bordo la roccia non superi 2,5.
   Costo: le pietre del bordo sono alte al più 2,5 (prima arrivavano a 2,9). Potresti preferire roccia
   più alta e una camera che si alza di più.  [TUA]

4. Il controllo sulle grandi pareti guarda tutti i lati, non solo il nord.
   Un revisore ha mostrato che sugli altri lati niente le controllava. Costo: un vincolo in più sulla
   forma del contorno.

5. Un limite di altezza del contorno calcolato punto per punto dalle viste vere della camera.
   Così il forno abbassa la roccia solo dove serve. Il controllo resta indipendente (provato guastandolo).

6. (Sostituita dalla 8.) La sabbia del campo calcolata senza guardare il contorno.

7. Due controlli della vetrina sono stati ristretti a dove il domatore può stare.
   Prima guardavano anche gli angoli del riquadro attorno al campo, dove non si arriva mai, e obbligavano
   il contorno a forme senza motivo. Le forme già fatte restano, finché non giudichi il contorno.

8. La sabbia del campo guarda un rilievo suo, fisso, invece del contorno vero.
   Con la decisione 6 presa alla lettera cambiava un quarto delle celle del campo, e la promessa era
   "dentro il campo non cambia niente". Così non ne cambia nessuna. Costo: una dozzina di numeri nella
   ricetta che descrivono un rilievo che nessuno vede; si tolgono quando si rimette mano alla sabbia.

9. Il controllo sulle grandi pareti misura allontanandosi dal centro del campo, entro 52 unità.
   Misurando verso il bordo più vicino dava 12 falsi allarmi sugli speroni. Costo: una distanza larga
   (la peggiore vera è 48).

10. Lo scatto del mouse al ritorno dal Focus o dalla mira non è contato nella regola della camera.
    Per un attimo la camera può trovarsi in una vista che il forno non prova (circa 23° a distanza 11).
    Si sistema al passo K3: o la camera frena quello scatto (e allora le grandi pareti possono venire
    circa 3 unità più vicine), o si alza anche lì. Come si comporta la camera lo decidi tu.  [TUA]

11. Un terzo giro di correzioni sul contorno, e non un quarto.
    Quello che dopo tre giri non convince ancora non l'ho più ritoccato: è nel foglio 14, lo giudichi tu.  [TUA]

12. Margine delle sagome a 0,6.
    Una pietra bassa o un ciuffo (sotto un'unità circa) proprio davanti a una figura la copre senza far
    comparire la sagoma. Serve a non avere sagome che lampeggiano ai piedi. Per ora solo nella vetrina.  [TUA]

13. Nei controlli dell'immagine: aggiunta la vista classica a 35°, e i punti di prova spostati sulla linea
    su cui ci si ferma. Sono controlli più severi di quanto chiedeva il piano, non meno.

14. Il numero delle grandi pareti nei documenti l'ho rimisurato io.
    Erano state misurate di sbieco (mediana 33). Dritte verso fuori: mai prima di 27 unità, in mediana a 30.

Scelte fatte senza un "ruling", da confermare da te (erano già scritte in CLAUDE.md):
- Il controllo "risalto" (quanto le creature sono più chiare del terreno): il metro, la tolleranza e i
  terreni scuriti sono scelte mie.  [TUA]

Piccole cose lasciate per dopo (nessuna cambia ciò che vedi; si riprendono coi prossimi passi)
- Un numero di misura dei guadi sta nel forno e non nella ricetta.
- Nessun controllo si accorge se il bordo dell'acqua tornasse a seguire un gradino dentro il campo.
- Il controllo "dati" non scrive nel suo messaggio il limite di chiarezza che pretende.
- Un numero della camera della vetrina andrà spostato se servirà alla camera del gioco (K3).
- Due ripetizioni di codice nel forno (la linea su cui ci si ferma, la profondità dentro un poligono).
- "Mondo chiuso" dà per fatto che la camera del gioco si alzi sopra la roccia (arriva con K3).
- Il controllo "confine" non dice quanti punti salta alle bocche del torrente, e "scivola in almeno metà
  delle camminate" è largo (misurato: 36 su 40).
- Nei controlli delle sagome i buchi si cercano solo per colonne; i posti delle figure dietro la roccia
  sono messi a mano.
- Il controllo dell'orlo sud guarda tutto il bordo, non solo il sud: nome da cambiare.
- Limiti di triangoli scritti nei controlli e non nel file dei limiti della mappa.
- Il file della vetrina è lungo 1.149 righe: andrà diviso.
- Una voce vecchia del diario dice ancora "dalle 25 in poi le grandi pareti": lasciata come storia, la voce
  dopo dice il numero giusto.
```
