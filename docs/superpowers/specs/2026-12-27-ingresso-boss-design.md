# L'ingresso del boss e il passaggio al duello

*2026-12-27. Chiesto da Davide dopo aver giocato: "non può essere già presente in tana, quando ho giocato l'ho trovato lì ma deve spawnare in qualche modo", con una cutscene per l'ingresso nella tana e poi una per il passaggio da orda a duello. Come entra l'ha scelto lui: **"Sì, dalla terra"** (scartato: nasce dai corrotti che si sciolgono). **Il resto è una proposta: aspetta il suo ok sulle tavole.***

Tavole: `docs/bozze/ingresso_boss/tavola_1_ingresso.jpg` e `tavola_2_duello.jpg`. Sono girate nella brughiera vera, coi modelli del gioco messi in posa a mano: niente di tutto questo è ancora nel gioco.

## Com'era
La tana si apre e lui dentro dorme già (fase `ASLEEP` di `ZonesGiant`): si vede da lontano. Caduto, 0,6 secondi di nero (`entry_announce_seconds`) e comincia il duello.

## Scena 1: l'ingresso nella tana (circa 9 secondi)
1. **La tana è vuota.** Aperta, si vede solo la sua orda: ferma, in cerchio attorno al nulla, girata verso il centro. Confermato e sceso il domatore, il varco si chiude.
2. **Dietro al domatore.** Bande nere, la telecamera scende. La terra trema, il centro si spacca (lastre di `ZonesGiantCrater`).
3. **La mano.** Esce, afferra un corrotto, lo trascina sotto. Mezzo secondo di niente.
4. **Si tira su**, dal basso.
5. **Spento**: in piedi, immobile, occhi neri e massa buia.
6. **Si accende**: occhi, massa, maschera aperta, urlo. Compare il nome, sulla stessa targa del duello (`DuelCut`).
7. **Si combatte.** La telecamera torna a chi gioca, l'orda si sveglia.

## Scena 2: dall'orda al duello (circa 5 secondi)
1. **Crolla**, e l'onda spazza via tutta l'orda.
2. **Silenzio.** I mostri si schierano, il domatore fa un passo avanti.
3. **Non è finita.** Era spento: gli occhi si riaccendono.
4. **Dentro gli occhi**, finché riempiono lo schermo.
5. **Il duello si riapre da quegli occhi**, col boss a terra nella stessa posa. Niente nero: mentre la scena del duello si carica resta fermo l'ultimo fotogramma.

## Regole
- Durante le scene nessuno prende danni, nessuno attacca, non si aprono altre schermate; l'orologio della partita è fermo.
- Invio le salta, e saltarle porta esattamente allo stesso punto.
- L'interfaccia sparisce, tranne "INVIO salta" e la targa.
- Spariscono anche i dischi sotto i mostri e i tondini degli elementi sui nemici.
- **I numeri della battaglia e del duello non cambiano.**
- *Vena del sonno spezzata:* esce lo stesso, ma dopo l'urlo resta intontito per i secondi di prima, colpibile. È già così quando sbuca alle 20:00.
- *Alle 20:00*, quando sbuca sotto il domatore: versione corta (terra che trema, mani, urlo, nome). L'avviso a terra per spostarsi resta com'è.
- *Mistero:* nella tana si entra dopo due roccaforti, quindi il nome si sa già. Alle 20:00 può non sapersi: lo svela la targa.
- *Arena e canyon* non hanno la tana: il passaggio al duello lì resta com'è.
- I testi che dicono "dorme" prima di entrare cambiano.

## Strade
1. **Una regia nella scena di gioco (proposta).** Un pezzo nuovo muove la telecamera e dà i tempi; boss, orda e squadra sono quelli veri. Nessuno stacco con la partita, e vale per qualunque squadra, classe, vestito e ora del giorno.
2. *Un video registrato.* Mostrerebbe sempre la stessa squadra, e pesa.
3. *Una scena a parte.* Uno stacco all'andata e uno al ritorno, e l'orda andrebbe rifatta.

## Passi
Uno alla volta, dopo ognuno un video e il giudizio di Davide.
- **E1, l'ingresso nella tana**: tana vuota, movimento nuovo della mano che afferra e trascina sotto, regia, targa, salto con Invio, suoni, vena del sonno.
- **E2, dall'orda al duello**: crollo, schieramento, occhi, attacco sull'apertura del duello.
- **E3, alle 20:00 e prova generale**: versione corta, partite automatiche intere, tutte le classi, i vestiti e le tre ore del giorno.

## Rischi
- *La telecamera bassa* mostra l'orizzonte e gli sprite quasi di fronte: provato nelle tavole, regge. Le rocce del varco possono finire in mezzo se si entra di sbieco: la regia parte sempre dalla direzione del varco.
- *Chi agisce mentre la scena comincia* (Focus aperto, raffica, sella): la scena aspetta la fine della raffica, come fa già il duello.
- *Gli fps*: nessun oggetto pesante in più; si conferma sul PC di Davide.
