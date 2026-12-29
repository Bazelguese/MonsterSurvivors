# Gli élite con le ossa

**Chiesto da Davide il 2026-12-29:** "Prepara la proposta per gli élite". **Stato: approvato lo stesso giorno ("Approvo, fai EL1"). EL1 fatto e passato ("Procedi", 2026-12-29). EL2 fatto lo stesso giorno ("Mi convince"); EL3 fatto dopo i gruppi 9-12 degli scheletri, aspetta il suo giudizio.** Sulla reazione ai colpi non ha detto altro: vale il consiglio, trasale solo quando perde una tacca di Squilibrio.

**A cosa serve.** Un élite è il nemico che si guarda di più: è grande, ha un nome, carica i colpi e poi può diventare tuo. Oggi però si muove come la folla, cioè un'immagine intera che saltella e si inclina. Con le ossa si capisce cosa sta per fare, e quando cade si vede che è caduto.

![In ogni coppia: sopra oggi, sotto con le ossa](../../bozze/scheletri/elite_oggi_e_con_le_ossa.jpg)

Le immagini vengono da una prova usa e getta, girata nella partita vera (arena) e tenuta fuori dal progetto.

## Cosa si vedrà
| Momento | Oggi | Con le ossa |
|---|---|---|
| Cammina | saltella tutto intero | fa i suoi passi, alla velocità a cui va davvero |
| Carica il colpo (il segno rosso a terra) | sta fermo | si carica per tutto il tempo del segno e colpisce **nell'istante** in cui il segno scatta |
| Balzi e cariche | l'immagine scivola | salta e corre col suo movimento |
| Prende un colpo | lampo bianco e si schiaccia | lampo bianco; trasale solo quando perde una tacca di Squilibrio |
| Va a terra | il cartoncino ruota e resta dritto sul muso | crolla e resta svenuto, poi si rialza |
| Battuto | cade ruotando, poi si strizza | crolla, e si strizza partendo da lì |

**Non cambia nessuna regola:** vita, danni, tempi, aree, posti e velocità restano quelli. Restano anche il viola e gli occhi sempre rossi.

**Per chi vale:** tutti gli élite delle 16 linee nel gioco, compresi guardiani, élite vaganti, Colosso, creatura rara e le prime creature di "partire da soli". Le linee che entrano dopo ce l'hanno da sole, perché lo scheletro c'è già per tutte e 40. **Non vale per la folla**, che sono centinaia.

## Cosa ho misurato
- **I conti:** da 0,08 a 0,23 millesimi di secondo a élite per fotogramma, su circa 16 disponibili (il più caro è il lombrico, con 81 ossa). Misurato qui, senza schermo. **Il costo del disegno non è misurato**: lo dirà il PC di Davide.
- **Il passo:** gli élite vanno a 1,6 unità al secondo, un'andatura fra la camminata e la corsa. Per 11 linee la corsa che hanno, rallentata o accelerata un po', regge. **Furetto, coniglio e tasso** la farebbero a meno di metà velocità, come al rallentatore: vogliono un passo nuovo, lento e pesante. Medusa e colibrì non hanno piedi a terra, ma ora userebbero il volo veloce rallentato a un terzo: anche per loro va scelto un movimento più adatto.
- **I movimenti:** i 21 momenti ci sono per tutte le linee, e la carica del colpo si può già allungare quanto si vuole.

## Cosa manca nella prova, e va fatto
1. **I segni sul nemico.** Tondini degli elementi, rombo del segno, tessere degli stati, "!" del terrore, occhio del presagio e seme sono disegnati nello stesso riquadro del corpo: nella prova spariscono. Il riquadro deve restare, disegnando solo quelli.
2. **Quello che il nemico fa vedere addosso.** Lampo bianco, luce quando è nella mira, scuro quando è a terra, pietra (Gatekeeper), luce degli effetti vicini, trasparenza nella raffica quando copre la scena.
3. **Il passaggio alla scena in cui torna piccolo**, che oggi parte dal cartoncino steso.
4. **Le scene** (ingresso nella tana, caduta, evoluzione): dove l'orda si nasconde o si mette in posa, devono farlo anche questi corpi.
5. **Chi sta davanti a chi:** un corpo steso è lungo, e va guardato in mezzo alla folla e sui pendii.

## I modi considerati
- **Una controfigura con le ossa sopra l'orda (consigliato).** L'orda tiene regole, posti e tempi; un pezzo a parte disegna il corpo. È quello che fa già l'élite battuto, e riusa la stessa pelle corrotta. Se il disegno costa troppo si spegne con un interruttore e torna tutto com'è.
- **Dare le ossa a tutta l'orda.** Più coerente, ma con 300 nemici i soli conti costerebbero circa 35 millesimi a fotogramma, il doppio di quelli che ci sono: il gioco non reggerebbe.
- **Più pose disegnate per l'immagine intera** (carica, colpo, a terra). Costa meno al computer, ma sono 48 disegni nuovi da fare a mano o con l'AI, e fra una posa e l'altra si vedrebbe lo scatto.

## I passi (uno alla volta, dopo ognuno un video e il giudizio di Davide)
- **EL1 — Un élite intero.** Il furetto, dalla nascita alla fine: passo nuovo, carica, balzo, tacche, a terra, si rialza, battuto. Con tutti i segni e gli effetti dei punti 1, 2 e 3. Interruttore F6, come per la squadra.
- **EL2 — Tutte e 16 le linee.** I passi lenti che mancano, le due mosse che ogni élite usa davvero, arena, brughiera, canyon e Bosco.
- **EL3 — I casi speciali e la prova generale.** Colosso, creatura rara, guerra fra corrotti, le scene; partite automatiche intere; quanti élite insieme al massimo, e quanto costano. Poi gli fps sul PC di Davide.

**Come si controlla:** le impronte dell'orda (`tools/horde_fingerprint.gd`) devono restare identiche, cioè nessuna regola toccata; una prova nuova guarda che il corpo stia dove dice l'orda, che il colpo arrivi col segno, che ogni segno si legga e che nessun élite resti senza corpo o doppio.

## Cosa decide Davide
1. **Si fa?** E se sì, si parte da EL1.
2. **Quanto reagisce ai colpi.** Consiglio: trasale solo quando perde una tacca di Squilibrio. Viene colpito di continuo, e se trasalisse ogni volta tremerebbe sempre; così invece il gesto dice una cosa utile.

## Cosa è venuto fuori con EL1
- **Le palpebre.** Un mostro svenuto chiude gli occhi, un corrotto no: gli occhi restano rossi. Le tiene aperte `keep_open` di `RigBody`, anche in "torna piccolo", dove prima si spegnevano a pezzi.
- **I segni restano dritti sopra di lui** anche quando è a terra; prima ruotavano col cartoncino.
- **A terra è basso**, quindi in mezzo a una folla fitta si vede meno di prima, quando restava in piedi sul muso. Da guardare giocando.
- **Durante le scene della tana** torna per ora il disegno intero (è lavoro di EL3).

## Cosa è venuto fuori con EL2
- **Le zampe di EL1 andavano troppo in fretta.** Il conto del passo teneva conto due volte dell'altezza: i piedi del furetto pattinavano di circa il 40%. Il controllo rifaceva lo stesso conto e quindi non lo vedeva. Ora la prova misura i piedi veri sul terreno, per ogni linea: fermi quando poggiano (al più 0,22 unità al secondo; quasi tutti sotto 0,1).
- **I passi nuovi sono dieci, non tre:** coniglio, leone, sfinge, falena, scarabeo, squalo, barracuda, colibrì, medusa e tasso. Le altre cinque linee usano la corsa che avevano, che a quella velocità regge.
- **Quale movimento per quale mossa** lo dice il gesto della mossa. Chi chiama qualcosa dall'alto resta in quella posa finché il colpo non parte; chi scuote la terra ci si pianta.
- **Due ricette degli scheletri erano rotte**, senza effetti nel gioco: quella del terzo tasso era tornata a una versione vecchia, quella del primo girino (rana) aveva perso un file. Recuperate: rifacendole tutte e 120 escono i file che il gioco già usa.
- **La battaglia di prova** fa passare gli élite di tutte le linee, uno alla volta.

## Cosa è venuto fuori con EL3
- **Colosso, creatura rara, prime creature, chi dà la caccia, guardiani in guerra:** tutti col corpo, uno solo, dove dice l'orda, provati per tutte e 20 le linee.
- **I passi.** Chi vola, nuota o striscia sceglie il passo che va stirato di meno e non scende mai al rallentatore; chi è piccolo può andare a passettini più svelti; piuttosto che un passo al rallentatore si prende quello prima, un po' di fretta. Movimenti nuovi: pipistrello e axolotl (allo stadio 3), furetto e talpa (allo stadio 1, per chi parte da solo).
- **Le quattro linee arrivate col terzo gruppo** (montone, scorpione, pipistrello, axolotl) ce l'hanno anche loro. Lo scorpione con la coda cala la palla.
- **L'ombra parte da ogni zampa**, come già nel duello: su un Colosso quella delle zampe lontane si vedeva staccata.
- **Nel canyon** anche questi corpi, dietro le rocce, sono una sagoma viola con gli occhi rossi.
- **Chi è negli artigli del pipistrello** resta svenuto finché non lo lascia.
- **Le scene della tana:** lì élite non se ne vedono (l'orda mostra solo la folla della tana), quindi non c'era niente da fare.
- **Partite automatiche intere** (arena, canyon, brughiera, Bosco, da soli) col sorvegliante `EliteWatch`: nessun élite doppio, mancante o fuori posto. Insieme se ne sono visti al massimo tre, e ogni corpo costa 0,1-0,2 millesimi di conti a fotogramma. **Il disegno resta da misurare sul PC di Davide.**

Le altre scelte (i momenti, il passo pesante, l'ordine dei passi) sono proposte di Claude, da correggere se non convincono.
