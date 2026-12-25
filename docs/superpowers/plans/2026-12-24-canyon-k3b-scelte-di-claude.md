# Canyon, passo K3b — le scelte fatte da Claude durante il lavoro

*2026-12-24. Il passo K3b (la telecamera sopra le rocce e le sagome) è stato costruito da più agenti, ognuno con il suo revisore, coordinati da Claude. Qui ci sono le decisioni prese al posto di Davide per non fermare il lavoro e i punti rimasti aperti. Per il piano vedi `docs/superpowers/plans/2026-12-24-canyon-k3b-telecamera-sagome.md`, per il racconto il diario (`docs/DIARIO.md`, voce "Canyon, K3b"). In fondo c'è come provarla.*

```text
Per ognuna: cosa ho deciso, e cosa costa se ho sbagliato.
Quelle segnate con [TUA] toccano come si gioca o cosa si vede: le decidi tu.
Le altre sono scelte tecniche interne.

DA TE SERVONO QUESTE COSE
- Gli fps con le sagome, sul tuo PC (punto 1). È la cosa più importante: qui non lo posso misurare.
- Se da vicino le sagome si capiscono, o danno fastidio (punti 2 e 3).
- Come si sente la telecamera quando si alza accanto a una roccia (punto 6).
- Se il mouse che si ferma ti sembra giusto (punto 8).
- Se la piccola attesa del Focus riaperto va bene (punto 9).
- Quello che mancava da K3a: il salto dei mostri, le distanze da rocce e acqua, gli fps con l'orda,
  e le tre domande (punto 17).


A. LE SAGOME

1. Quanto costano. Per sapere cosa sta davanti a chi, la scheda video fa ogni fotogramma una copia in più di
   quello che ha disegnato, e qualche conto in più sui pixel coperti. Su questa macchina, che non ha una
   scheda video, un fotogramma con circa 190 nemici passa in media da 315 a 321 millesimi di secondo: il 2% in
   più. Questo dice poco del tuo PC, che disegna in un altro modo.
   Se da te gli fps calano, c'è pronta una versione più semplice. Costa un difetto: un élite in piedi davanti
   a una roccia si tingerebbe di chiaro nel punto in cui dietro c'è un tuo mostro, fino al passo K4.
   Come misurarlo è in fondo, "Le tre misure".  [TUA]

2. Come si vedono alla tua risoluzione. Per non colorare chi sta DAVANTI a una pietra, la scheda deve
   distinguere una figura dalla roccia, e lo fa con misure molto fini. L'ho visto funzionare solo qui.
   Cosa guardare, nella vista normale:
   - puntini chiari su un nemico o un mostro che sta davanti a una roccia, con un tuo mostro dietro;
   - pezzi di sagoma che mancano su una faccia di roccia che ti guarda dritta.
   Costo se succede: si corregge, ma mi serve sapere dove (una foto basta).  [TUA]

3. Da vicino la sagoma è una macchia piatta. Nella raffica, con un mostro dietro la parete, la pietra riempie
   lo schermo e del mostro vedi solo la forma chiara. Se lì accanto è coperto anche un altro mostro, o tu, si
   vede forte uguale: chi sta lanciando lo dicono il cerchietto con la stella e il nome in basso a sinistra.
   DOMANDA PER TE: va bene così? L'alternativa già scritta nel progetto è la roccia che si dirada.  [TUA]

4. Piante e ossa. Se una pianta o un osso sta davanti a chi è coperto, lì la sagoma ha un buco: per le sagome
   contano solo terreno e rocce. Sono cose basse (0,4 al massimo).
   Costo: un buco a forma di cespuglio, raro.  [TUA]

5. Un trattino chiaro sull'élite. Se un élite è schiacciato contro una roccia tanto che il suo disegno ci entra, e
   dietro quella roccia è nascosto un tuo mostro, sull'élite può comparire una lineetta chiara di pochi pixel, nel
   punto in cui entra nella pietra. Va e viene col suo respiro. Si vede di più da vicino.
   Misure provvisorie: 38 pixel in tutto nel posto peggiore trovato, 72 con la telecamera alzata a mano.
   Sparisce con K4, quando i nemici si fermeranno alle rocce.
   Costo: un piccolo difetto in un caso preciso. Se lo vedi, dimmi se ti dà fastidio.  [TUA]

   Da sapere: nella vista normale poche rocce sono alte abbastanza da coprire una figura. Le sagome le vedrai
   soprattutto nel Focus e nella raffica, o stando proprio dietro la parete e i massi più alti.
   Le creature evocate e i nemici non hanno sagoma: le prime per tua scelta, i secondi arrivano con K4.


B. LA TELECAMERA NEL CANYON

6. Quando si alza, si inclina di più. Il punto che guarda resta fermo, come hai deciso. Nella raffica da vicino la
   vista passa da 30 a circa 45 gradi nei casi peggiori (col mouse il massimo è 50). I piedi del mostro si
   spostano sullo schermo di pochi pixel, al più 17 su 1080.
   Costo: accanto a una roccia il primo piano è un po' più dall'alto.  [TUA]

7. La mappa grande in verticale. La stessa regola regge anche una parete alta 8: l'ho provata con una parete finta. Ma lì
   la vista arriva a 66 gradi, quasi dall'alto. Nel canyon non succede.
   Costo: nessuno adesso. Si decide col progetto della mappa grande.  [TUA, più avanti]


C. LA TELECAMERA SU TUTTE LE MAPPE (anche colline e brughiera)

8. Il mouse mentre la telecamera torna da una raffica o dal Focus. Prima un colpo di mouse la portava per un attimo
   troppo in basso (fino a 23 gradi, tornando dal Focus) o troppo in alto (fino a 62, tornando dalla raffica).
   Ora si ferma alla vista a cui sta tornando, che va da 35 a 50. Il verso in basso l'avevi deciso subito; per quello
   in alto hai detto "Togli anche quello".
   A telecamera ferma il mouse risponde come prima.
   Costo: durante il ritorno, se muovi il mouse nel verso che lei ha già finito, per un attimo non fa niente.  [TUA]

9. Il Focus riaperto subito dopo una raffica ora va sul mostro scelto. Prima però la telecamera finisce di guardare
   l'ultimo colpo: aspetta al massimo poco meno di mezzo secondo (0,45).
   DOMANDA PER TE: va bene, o deve partire subito? È una riga da cambiare.  [TUA]


D. SCELTE TECNICHE INTERNE

10. La telecamera non misura le rocce una per una: legge una tabella nuova che esce dal forno della mappa, "il
    pavimento dell'occhio". È l'altezza di terreno e rocce, con uno scivolo dolce tutto attorno a ogni pietra: così
    sale e scende senza gradini. Costo: una tabella in più per ogni mappa, e il forno ora ci mette quattro minuti e mezzo.

11. Il contorno del canyon è identico: ogni immagine di prima è uscita uguale dal forno. Per tenerlo fermo il
    forno disegna ancora con la vista bassa del vecchio scatto del mouse, anche se il gioco non la fa più.
    Costo: le grandi pareti restano 3 unità più lontane del necessario.

12. Mirando e nella raffica la telecamera non guarda mai oltre il bordo del campo. Fanno eccezione i
    passaggi da una vista all'altra, soprattutto il ritorno dalla raffica: per un attimo il centro dello schermo può
    passare il bordo, perché taglia dritto una rientranza. Di solito è poco (al più 0,6); con un colpo caduto
    lontanissimo da te, nel posto peggiore, 5 unità. Il forno ha controllato che da lì non si vede la fine del mondo e
    che l'occhio non entra nella roccia. Non conta le carte che allungano la gittata: con tre carte resta un po'
    meno margine, ma sempre fuori dalla pietra.
    Costo: niente che si noti.

13. La metà di un mostro a terra che sta sotto il terreno non fa sagoma. Senza questa regola, da ogni mostro
    a terra usciva una macchia chiara. Costo: nessuno.

14. Sulle colline e nella brughiera la telecamera è quella di prima, a parte i punti 8 e 9. Un controllo la confronta
    con una copia della telecamera vecchia, fotogramma per fotogramma. Costo: chi la cambia apposta deve
    cambiare anche la copia.

15. I controlli automatici del canyon sono lunghi: circa 25-30 minuti, su un limite di 40. Quelli delle sagome vanno
    divisi in gruppi prima di K4. In alcuni di quei controlli la telecamera è alzata a mano, perché nel canyon non ho trovato un posto in
    cui si alza da sola mentre qualcuno sta davanti alla pietra.

16. Quanto costa la telecamera: niente che si senta. In una partita automatica, con tutto ciò che gira insieme a lei,
    0,14 millesimi di secondo a fotogramma invece di 0,13 (un fotogramma a 60 fps ne dura 16,7).


E. ANCORA APERTO DA K3a

17. Hai provato K3a e hai scelto di fare prima K3b, ma di queste cose non hai ancora detto:
    - il salto dei mostri che restano indietro: giusto o fastidioso? E sopra le rocce è bello?
    - le distanze da rocce e acqua;
    - gli fps con tanti nemici;
    - la talpa che salta un ostacolo: in aria, o ci passa sotto?
    - le creature evocate: devono imparare a girare attorno a una roccia?
    - il disegno della mira: deve partire da dove partirà davvero la mossa?
    Le spiegazioni sono in `docs/superpowers/plans/2026-12-23-canyon-k3a-scelte-di-claude.md`.  [TUA]
```

## Come provarla

1. Apri il progetto in Godot e premi **F5**.
2. Nella schermata della squadra premi **N** ("Prova la partita nel canyon"). Si riapre una schermata uguale: è quella del canyon.
3. Scegli la classe e i mostri e premi **Invio**.
4. Dove andare: il masso più comodo è in basso, a circa 6 secondi dalla partenza (**S** e un po' di **D**). La parete bassa è oltre il torrente, in alto a destra: si passa dal guado seguendo la riva verso il basso.

| Cosa fare | Cosa dovresti vedere |
|---|---|
| Senza girare la telecamera, cammina verso il masso in basso finché ti fermi contro la pietra | Il pezzo di te coperto dalla roccia si vede come una sagoma chiara, il resto è normale |
| Gira attorno al masso, o gira la telecamera col mouse | La sagoma segue il bordo della pietra; quando niente ti copre sparisce |
| Fai passare i mostri dietro la parete bassa | Lo stesso per loro |
| Guarda i nemici davanti alla roccia mentre un tuo mostro è dietro | Sui nemici non deve comparire niente di chiaro |
| Con un mostro dietro la roccia apri il Focus (**Spazio**) e scegli lui | Da vicino la sua forma chiara si vede sulla pietra |
| Dagli una mossa, conferma col clic, chiudi con **Spazio** | Nel primo piano la telecamera non entra nella pietra: se serve si alza e guarda più dall'alto, col mostro al centro |
| Fai lo stesso con la telecamera dalla parte della roccia e il mostro libero davanti | La pietra non copre lo schermo |
| Appena finita la raffica dai un colpo di mouse in su, e un'altra volta in giù | La telecamera non scende e non sale più del solito |
| Appena finita la raffica riapri subito il Focus | Dopo un attimo la telecamera va sul mostro scelto |

**Le tre misure (punto 1).** Ti chiedo gli fps, che si leggono con **F1**.

1. In Godot apri **Progetto > Impostazioni del progetto**, cerca **V-Sync Mode** e mettilo su **Disabled**. Se no il gioco si ferma agli fps del monitor e un calo piccolo non si vede. Alla fine rimettilo com'era.
2. Nella partita del canyon premi **F2** tre volte: ogni volta arrivano 100 nemici.
3. Scrivimi tre numeri:
   - **a)** in mezzo al campo, senza rocce davanti a nessuno;
   - **b)** fermo dietro il masso o la parete, con te o un mostro coperto, vista normale;
   - **c)** nel Focus, scelto un mostro che sta dietro la roccia.

Se b e c sono vicini ad a, le sagome vanno bene così.

I nemici attraversano ancora torrente, parete e massi, e dietro la roccia non hanno la sagoma viola: arriva tutto col passo K4. Il radar non disegna torrente e rocce. **C** torna alla schermata della squadra del canyon; per tornare alle colline: C, poi M, poi Esc.
