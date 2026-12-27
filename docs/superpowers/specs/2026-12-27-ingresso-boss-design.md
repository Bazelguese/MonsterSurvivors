# L'ingresso del boss e il passaggio al duello

*2026-12-27. Chiesto da Davide dopo aver giocato: "non può essere già presente in tana, quando ho giocato l'ho trovato lì ma deve spawnare in qualche modo", con una cutscene per l'ingresso nella tana e poi una per il passaggio da orda a duello. Come entra l'ha scelto lui: **"Sì, dalla terra"** (scartato: nasce dai corrotti che si sciolgono). Il resto l'ha approvato guardando le tavole, lo stesso giorno: **"BRAVISSIMO! Costruisci pure!"***

*Prima versione della scena 1 (esce, resta spento, si accende e urla) bocciata da lui lo stesso giorno: "la vedo molto debole, io volevo qualcosa di molto cinematografico alla dark souls e poi la maschera non si deve aprire altrimenti rovina la sorpresa". Questa è la seconda.*

Tavole: `docs/bozze/ingresso_boss/tavola_1_ingresso.jpg` e `tavola_2_duello.jpg`. Sono girate nella brughiera vera, coi modelli del gioco messi in posa a mano. **Fatto E1 (2026-12-27): la prima scena è nel gioco**, approvata da lui ("Bellissimo bravo"). **Fatto E2 (2026-12-27): anche la seconda**, e aspetta il suo giudizio.

## Com'era
La tana si apre e lui dentro dorme già (fase `ASLEEP` di `ZonesGiant`): si vede da lontano. Caduto, 0,6 secondi di nero (`entry_announce_seconds`) e comincia il duello.

## Come si racconta
Alla Dark Souls: tempi lenti, silenzio, controluce. Il boss si vede per ultimo e a pezzi, e si presenta con un gesto, non con un urlo. **Durante l'ingresso la maschera non si apre** (deciso da Davide).

Quello che la scena dice senza parole: è un domatore anche lui. La stessa sciarpa, lo stesso gesto con cui il domatore dà gli ordini, e i corrotti che gli obbediscono.

La luce è sua, solo per la scena: una luna enorme dietro, nebbia bassa, figure scure e solo i rossi accesi. Entra e se ne va in dissolvenza; i colori della brughiera non cambiano.

## Scena 1, regia nuova (BOZZA, in attesa del giudizio di Davide)
*Chiesta da Davide il 2026-12-27 dopo averla vista nel gioco: "va bene ma secondo me possiamo fare ancora meglio, rendila più cinematografica, usa cambi di camera, gestisci luci e dai un'atmosfera più inquietante, enfatizza il momento e rendi quel primo attacco quasi spaventoso, fai schivare l'attacco al protagonista".*

Cosa non andava: cinque inquadrature su otto erano lo stesso quadro frontale con la luna dietro, la luce non cambiava mai, nessun primo piano, e il colpo cadeva davanti al domatore senza minacciarlo.

L'idea: **la luce racconta la paura.** La sua mano spegne la luna; nel buio lo si sente arrivare e si accendono gli occhi; quando la luna torna è già lì, intero. Diciotto inquadrature, circa 38 secondi (prima otto e 26); INVIO salta sempre.

1. **Dall'alto.** Il domatore, piccolo, in mezzo a un cerchio di occhi rossi.
2. **Raso terra.** Dalla sciarpa: arriva lui, davanti a una luna enorme.
3. **La sciarpa.** Di profilo, controluce. La tocca, la terra se la mangia.
4. **La mano spegne la luna.** Dietro di lui sale la mano, davanti alla luna. La luce muore. Lui non la vede.
5. **Le mani (tre stacchi).** Buio, camera storta: si piantano una alla volta, la terra salta. Lui si volta.
6. **Gli occhi.** Nero. Poi, in alto, si accendono i rossi: è già enorme e nessuno l'ha visto uscire.
7. **Torna la luna**, di colpo: tutta la figura.
8. **Come lo vede lui.** Da dietro le sue costole, tutto rosso: il domatore, minuscolo.
9. **Faccia a faccia**, 10. **la maschera** (chiusa) in primo piano, 11. **il domatore**, illuminato di rosso, non abbassa gli occhi.
12. **L'ordine.** Alza la mano, i corrotti si voltano.
13. **Il silenzio.** Il domatore di fronte; un'ombra gli cala addosso.
14. **Addosso.** Dai suoi occhi: la mano aperta copre la luna e cade sull'obiettivo. Nero.
15. **La schivata.** Rallentato: gli artigli gli sono sopra, lui si butta di lato rasoterra col guantone alto; la mano si schianta dov'era.
16. **Il nome.** Si rialza in guardia, il boss sopra di lui.

La schivata è un movimento nuovo, `dodge` (`tools/tamer_moves.py`), nel suo carattere: aspetta fino all'ultimo, una mossa sola, gli occhi mai via da chi colpisce.

Attrezzi nuovi del regista (`ZonesShot`, tutti spenti di norma: la caduta e le 20:00 restano come sono): camera storta e in mano, rallentatore, buio che va e viene, luce di taglio, filo di luna sui bordi, i suoi occhi che illuminano, schermo nero.

## Scena 1: l'ingresso nella tana (circa 24 secondi), prima versione
Prima, la tana aperta è vuota: si vede solo la sua orda, ferma, e al centro un lembo di stoffa che spunta dalla terra.
1. **Controluce (0 s).** Bande nere. Il domatore cammina verso il centro, i corrotti si aprono e lo lasciano passare. I suoi mostri restano indietro.
2. **La sciarpa (4 s).** Quel lembo è una sciarpa ocra come la sua. Si avvicina; uno strappo, e la terra se la mangia.
3. **Alle sue spalle (7 s).** Silenzio. Lui guarda ancora lì; dietro, la mano enorme sale piano. Non se ne accorge.
4. **Si volta (9 s).** Le altre mani si piantano attorno e tirano fuori il resto, lento e pesante.
5. **L'ultimo domatore (12 s).** Tutta la figura davanti alla luna, quasi nera: si vedono gli occhi.
6. **Faccia a faccia (14 s).** Abbassa il volto fino al suo, inclina la testa, lo guarda.
7. **L'ordine (17 s).** Alza una mano. Tutti i corrotti si voltano verso il domatore.
8. **Il colpo (19 s).** La mano cala, la terra salta, compare il nome. La telecamera sale, la luce torna quella della brughiera, si combatte.

Suono: vento e passi, poi niente fino alla mano; la musica della tana parte col colpo.

## Scena 2: dall'orda al duello (circa 6 secondi)
Stessa luce della prima.
1. **Crolla**, e l'onda spazza via tutta l'orda.
2. **Silenzio.** Restano la squadra e lui, spento.
3. **Non è finita.** Gli occhi si riaccendono.
4. **Dentro gli occhi**: la telecamera ci finisce contro.
5. **Il duello si riapre da quegli occhi**, col boss a terra nella stessa posa. Niente nero: mentre la scena del duello si carica resta fermo l'ultimo fotogramma.

## La maschera
- Nella scena 1 e nella 2 resta chiusa.
- **Chiusa per tutta la battaglia nella tana**, anche quando si arrabbia a metà barra (proposta di Claude, approvata con le tavole). Così la prima volta che si apre è nel duello, con la presa o a metà vita.

## Regole
- Durante le scene nessuno prende danni, nessuno attacca, non si aprono altre schermate; l'orologio della partita è fermo.
- Invio le salta, e saltarle porta esattamente allo stesso punto.
- L'interfaccia sparisce, tranne "INVIO salta" e il nome.
- Spariscono anche i dischi sotto i mostri e i tondini degli elementi sui nemici.
- **I numeri della battaglia e del duello non cambiano.**
- *Vena del sonno spezzata:* esce lo stesso, ma dopo il colpo resta intontito per i secondi di prima, colpibile. È già così quando sbuca alle 20:00.
- *Alle 20:00*, quando sbuca sotto il domatore: versione corta (terra che trema, mani, il corpo davanti alla luna, nome). L'avviso a terra per spostarsi resta com'è.
- *Mistero:* nella tana si entra dopo due roccaforti, quindi il nome si sa già. Alle 20:00 può non sapersi: lo svela la scena.
- *Arena e canyon* non hanno la tana: il passaggio al duello lì resta com'è.
- I testi che dicono "dorme" prima di entrare cambiano.
- *Scelta di Claude in E1:* appena confermato si è già nella scena, non serve più camminare fino a lui.

## Strade
1. **Una regia nella scena di gioco (proposta).** Un pezzo nuovo muove la telecamera e dà i tempi; boss, orda e squadra sono quelli veri. Nessuno stacco con la partita, e vale per qualunque squadra, classe, vestito e ora del giorno.
2. *Un video registrato.* Mostrerebbe sempre la stessa squadra, e pesa.
3. *Una scena a parte.* Uno stacco all'andata e uno al ritorno, e l'orda andrebbe rifatta.

## Passi
Uno alla volta, dopo ognuno un video e il giudizio di Davide.
- **E1, l'ingresso nella tana**: tana vuota col lembo di sciarpa, movimenti nuovi a maschera chiusa (la mano che sale, il corpo che esce, il volto che si abbassa, l'ordine), luce della scena, regia, nome, salto con Invio, suoni, vena del sonno. *Fatto il 2026-12-27.*
- **E2, dall'orda al duello**: crollo, schieramento, occhi, attacco sull'apertura del duello. *Fatto il 2026-12-27.*
- **E3, alle 20:00 e prova generale**: versione corta, partite automatiche intere, tutte le classi, i vestiti e le tre ore del giorno. *Fatto il 2026-12-27.* Scelte di Claude: alle 20:00 può capitare dovunque, quindi la scena si gira da sola dalla parte più libera, e le costruzioni dentro l'anello sprofondano mentre la terra trema.

## Rischi
- *La telecamera bassa* mostra l'orizzonte e gli sprite quasi di fronte: provato nelle tavole, regge. Le rocce del varco possono finire in mezzo se si entra di sbieco: la regia parte sempre dalla direzione del varco.
- *Chi agisce mentre la scena comincia* (Focus aperto, raffica, sella): la scena aspetta la fine della raffica, come fa già il duello.
- *Gli fps*: luna e nebbia sono un velo su tutto lo schermo, acceso solo durante la scena; si conferma sul PC di Davide.
- *Nelle tavole* la sciarpa nella terra è una bozza: quella vera si modella e si muove col vento.
