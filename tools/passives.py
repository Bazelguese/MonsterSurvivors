#!/usr/bin/env python3
"""Le passive dei mostri (docs/PIANO_PASSIVE.md): tre per linea, due normali e una
nascosta, che porta solo la creatura rara. Un mostro ne ha una sola, per tutta la
partita. Per cambiare una frase o un numero si cambia qui e si rilancia

    python3 tools/passives.py            scrive i file
    python3 tools/passives.py --check    controlla e basta

Scrive data/passives/<nome>.tres e i campi passives e hidden_passive dei mostri.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data/passives"

# nome del file: (nome, effetto, frase della partita, frase del duello, numeri)
PASSIVES = {
    "lama_rovente": ("Lama rovente", "HOT_BLADE",
        "Con l'ardore pieno ogni suo colpo lascia la bruciatura, qualunque mossa usi.",
        "con l'ardore pieno ogni suo colpo lascia la bruciatura.", {}),
    "battistrada": ("Battistrada", "FORERUNNER",
        "Se la sua mossa lo sposta, chi lo segue in coda arriva con lui e lancia da lì.",
        "se attacca da vicino, per chi agisce subito dopo il boss è spiazzato.", {"opening": "spiazzato"}),
    "assolo": ("Assolo", "SOLO",
        "Se in coda ci sono solo mosse sue, i loro caratteri valgono in ogni posto.",
        "se nel giro agisce solo lui, può usare tutte le azioni.", {}),
    "angelo_custode": ("Angelo custode", "GUARDIAN_ANGEL",
        "Quando è pronta a salvare, nel Focus scegli tu chi protegge: te, o un compagno.",
        "scegli tu chi protegge, senza spendere azioni.", {"works_from_stage": 3}),
    "niente_sprechi": ("Niente sprechi", "NO_WASTE",
        "La vita che cura in più, a chi è già pieno, diventa uno scudo.",
        "la vita che cura in più diventa uno scudo, anche in difesa.", {"seconds": 10.0, "bonus": 0.3}),
    "doppia_traccia": ("Doppia traccia", "DOUBLE_MARK",
        "Il suo segno resta insieme a quello degli altri: una mossa può far reagire tutti e due.",
        "il suo segno resta insieme a quello degli altri: una mossa può far reagire tutti e due.", {}),
    "tana_comune": ("Tana comune", "SHARED_BURROW",
        "Quando va sottoterra porta con sé il compagno più vicino, e lì sotto nessuno li colpisce.",
        "quando scava porta con sé chi scegli: il boss non può puntarli, ma lui non agisce.", {"works_from_stage": 2, "radius": 6.0}),
    "atterraggio_pesante": ("Atterraggio pesante", "HEAVY_LANDING",
        "Quando entra in campo sbilancia i nemici vicini: la prossima mossa li stende.",
        "all'inizio, e ogni volta che entra, il boss resta sbilanciato.", {"radius": 5.0}),
    "imboscata": ("Imboscata", "AMBUSH",
        "Le sue mosse possono partire da un cespuglio, un muro o una pozza della squadra.",
        "se resta ferma e c'è qualcosa in campo si nasconde: poi trova il boss già preparato.", {"radius": 12.0}),
    "radici_profonde": ("Radici profonde", "DEEP_ROOTS",
        "I nemici spinti che stanno sui suoi rovi restano impigliati, chiunque li spinga.",
        "se un compagno spinge il boss e i rovi sono cresciuti, il prossimo attacco è più debole.",
        {"seconds": 1.5, "interval": 0.6, "duel_count": 3, "duel_amount": 0.3}),
    "custode": ("Custode", "KEEPER",
        "Le cose della squadra vicino a lei, quando stanno per finire, ricominciano: una volta sola.",
        "se resta ferma, le cose in campo non perdono turni: possono durare fino al doppio.", {"radius": 6.0, "multiplier": 2.0}),
    "terra_fertile": ("Terra fertile", "FERTILE_GROUND",
        "I suoi rovi prendono l'elemento di chi li colpisce, e lasciano il suo segno.",
        "i suoi rovi segnano il boss con l'elemento dell'ultimo compagno che ha agito.", {}),
    "in_formazione": ("In formazione", "FORMATION",
        "Quando un compagno scatta, scatta anche lui sullo stesso nemico e lo colpisce.",
        "quando un compagno attacca da vicino aggiunge un attacco base, una volta per giro.",
        {"interval": 5.0, "radius": 6.0, "speed": 40.0}),
    "fuori_tiro": ("Fuori tiro", "OUT_OF_SIGHT",
        "In riserva recupera vita.",
        "in riserva recupera vita a ogni giro.", {"heal_fraction": 0.02, "duel_amount": 0.15}),
    "puntiglio": ("Puntiglio", "STUBBORN",
        "Dieci colpi di fila sullo stesso nemico gli rompono l'armatura.",
        "sei colpi nello stesso giro lasciano il boss logorato.", {"count": 10, "duel_count": 6, "opening": "logorato"}),
    "occhio_della_tempesta": ("Occhio della tempesta", "STORM_EYE",
        "La batteria piena resta piena, e finché lo è i compagni attaccano più in fretta.",
        "la batteria piena resta piena, e a ogni giro la prima mossa di un compagno è gratis.", {"bonus": 0.5}),
    "valigia_pronta": ("Valigia pronta", "PACKED_BAG",
        "In riserva la batteria si carica e le mosse tornano pronte.",
        "in riserva guadagna una tacca di batteria a ogni giro.", {"interval": 3.0, "duel_count": 1}),
    "dormiglione": ("Dormiglione", "SLEEPER",
        "Dopo una mossa dorme per la raffica dopo; al risveglio la prima mossa parte due volte.",
        "agisce un giro sì e uno no, ma la sua mossa parte due volte. Se lo colpiscono si sveglia.", {"seconds": 12.0, "bonus": 0.5}),
    "pesca_a_strascico": ("Pesca a strascico", "TRAWL",
        "I nemici all'amo passano prima sulla trappola o sui rovi più vicini.",
        "col boss all'amo le trappole scattano tutte al suo primo attacco.", {"radius": 8.0}),
    "provocatore": ("Provocatore", "TAUNTER",
        "Dopo una sua mossa élite e guardiani attaccano lei per un po'.",
        "se è l'ultima ad agire, il primo attacco del boss è su di lei.", {"seconds": 8.0}),
    "ne_vado_ghiotto": ("Ne vado ghiotto", "GLUTTON",
        "L'attacco di un élite a cui resiste non le fa niente, e una sua mossa è subito pronta.",
        "un attacco a cui resiste non le fa niente e ti ridà Focus, anche se si mette in mezzo.", {"duel_amount": 15.0}),
    "mangia_tutto": ("Mangia tutto", "SCAVENGER",
        "Quando sbrana un nemico ne prende gli stati, e li passa al prossimo che graffia.",
        "se colpisce il boss a terra i suoi stati ripartono da capo, una volta per caduta.", {}),
    "rimbalzo": ("Rimbalzo", "REBOUND",
        "Se colpisce chi è a terra la mossa non va in ricarica, una volta per raffica.",
        "col boss a terra può agire due volte nello stesso giro.", {}),
    "debito_di_sangue": ("Debito di sangue", "BLOOD_DEBT",
        "Se il Focus non basta per una sua mossa, il resto lo paghi tu in vita. Mai fino a morire.",
        "se il Focus non basta, il resto lo paghi tu in vita. Mai fino a morire.", {"heal_fraction": 0.006, "duel_amount": 0.006}),
    "presagio_contagioso": ("Presagio contagioso", "OMEN_PASSES",
        "Se un nemico cade col presagio addosso, il presagio passa al più vicino che non ce l'ha.",
        "Doomlight lascia una tacca di presagio invece di spenderle tutte.", {"duel_count": 1}),
    "lesto": ("Lesto", "QUICK",
        "La sua prima mossa senza danno di ogni raffica non occupa un posto in coda.",
        "la sua prima mossa senza danno del giro non costa un'azione.", {}),
    "passaparola": ("Passaparola", "WORD_OF_MOUTH",
        "Quando fa reagire un nemico, i vicini prendono il segno appena consumato.",
        "dopo una sua reazione sul boss resta il segno della mossa che l'ha fatta.", {"radius": 4.0}),
    "corazza_rovente": ("Corazza rovente", "HOT_ARMOR",
        "Col calore oltre la metà, chi lo tocca prende fuoco.",
        "con almeno tre tacche di calore, se il boss colpisce lui prende uno strato di bruciatura.",
        {"radius": 0.6, "interval": 0.5, "duel_count": 3}),
    "ci_penso_io": ("Ci penso io", "COVERS",
        "Se un élite mira un compagno vicino con un elemento a cui lui resiste, il colpo va su di lui.",
        "se resiste al colpo il boss punta lui al posto del compagno, una volta per turno.", {"radius": 10.0}),
    "goloso": ("Goloso", "DEVOURER",
        "La sua mossa toglie uno stato a chi colpisce ed è di nuovo pronta. Una volta per raffica.",
        "la sua mossa toglie uno stato al boss e non costa Focus. Una volta per giro.", {}),
    "ultimo_colpo": ("Ultimo colpo", "LAST_RING",
        "Speso l'ultimo anello scatta in un posto nuovo, e da lì parte un Coil Shot gratis.",
        "speso l'ultimo anello parte un Coil Shot gratis. Una volta per giro.", {"speed": 30.0, "move": "signatures/coil_shot"}),
    "risparmiatore": ("Risparmiatore", "SAVER",
        "Dopo una raffica di due mosse, la prossima può averne quattro.",
        "un'azione avanzata si usa al giro dopo. Una sola.", {}),
    "idea_fissa": ("Idea fissa", "FIXATION",
        "La mossa che usa non va in ricarica. Per usarne un'altra deve uscire o saltare una raffica.",
        "la stessa mossa di fila non costa Focus. Per usarne un'altra deve saltare un giro.", {}),
    "domanda_doppia": ("Domanda doppia", "TWO_ANSWERS",
        "L'enigma ha due risposte: la facile dà un sigillo, la difficile due. Ne vale una sola.",
        "l'enigma ha due risposte: la facile dà un sigillo, la difficile due. Ne vale una sola.", {}),
    "braccio_destro": ("Braccio destro", "RIGHT_HAND",
        "Se colpiscono te, tira subito una scheggia a chi è stato e gli lascia il segno.",
        "se il boss colpisce te, a fine attacco gli tira una scheggia. Una volta per turno.",
        {"interval": 3.0, "duel_amount": 1.0}),
    "curioso": ("Curioso", "CURIOUS",
        "Se in una raffica scattano due reazioni diverse, la prossima coda ha un posto in più.",
        "la prima volta che una reazione scatta nel duello ti torna un'azione. Una per giro.", {}),
    "stesso_tubo": ("Stesso tubo", "SAME_PIPE",
        "Anche le mosse d'Acqua dei compagni gli danno una pressione.",
        "anche le mosse d'Acqua dei compagni gli danno una pressione.", {"count": 1, "duel_count": 1}),
    "testardo": ("Testardo", "HARD_HEADED",
        "La sua seconda mossa su un nemico gli toglie la resistenza a quell'elemento, per tutti.",
        "dalla sua seconda mossa il boss non resiste più al suo elemento, fino alla fine.", {}),
    "sull_incudine": ("Sull'incudine", "ANVIL",
        "A pressione piena il suo Metallo manda a terra chi è all'amo, inchiodato o stordito.",
        "a pressione piena il Metallo avvicina alla caduta il boss trattenuto. Una volta per giro.", {}),
    "sente_tremare": ("Sente tremare", "FEELS_TREMORS",
        "Si accende un anello anche quando un nemico va a terra vicino, o un compagno atterra da un salto.",
        "un anello a ogni tacca di Squilibrio del boss, e tutti quando il boss cade.", {"count": 3, "radius": 5.0}),
    "mal_comune": ("Mal comune", "SHARED_PAIN",
        "Se un compagno vicino sta per andare a terra, metà del colpo la prende lui. Ogni 20 secondi.",
        "se un compagno sta per andare a terra, metà del colpo la prende lui. Una volta per turno.",
        {"bonus": 0.5, "radius": 5.0, "interval": 20.0}),
    "straordinari": ("Straordinari", "OVERTIME",
        "Può usare una mossa ancora in ricarica. Dopo ricominciano tutte da capo.",
        "può intervenire due volte nello stesso turno del boss. Al giro dopo non agisce.", {}),
    "una_faccia_sola": ("Una faccia sola", "ONE_FACE",
        "Fino a 2 denti tutte le sue mosse sono di Natura, da 3 tutte di Corruzione. Le firme no.",
        "fino a 2 denti tutte le sue mosse sono di Natura, da 3 tutte di Corruzione. Le firme no.", {"duel_count": 3}),
    "contagioso": ("Contagioso", "CONTAGIOUS",
        "Se un nemico cade con uno stato messo da lui, lo prende il più vicino.",
        "quando un suo stato sul boss finisce, resta il segno.", {"radius": 4.5}),
    "anch_io": ("Anch'io", "ME_TOO",
        "Se un compagno usa una mossa comune che ha anche lui, la ripete gratis. Una volta per raffica.",
        "se un compagno usa una mossa comune che ha anche lui, la ripete gratis. Una volta per giro.", {}),
    "basta_un_soffio": ("Basta un soffio", "ONE_BREATH",
        "I fiori toccati da una mossa d'Aria di un compagno, o che sposta, soffiano subito e restano lì.",
        "se un compagno usa una mossa d'Aria o spinge il boss, i semi germogliano subito.", {}),
    "entrata_di_scena": ("Entrata di scena", "STAGE_ENTRY",
        "Appena entra dalla riserva lancia gratis la prima delle sue mosse, come a criniera piena.",
        "appena entra fa gratis la prima delle sue mosse, come con tutti i semi. Poi può agire.", {}),
    "collezionista": ("Collezionista", "COLLECTOR",
        "Un nemico con tre stati diversi addosso va a terra. Una volta sola per nemico.",
        "il terzo stato diverso avvicina il boss alla caduta. Una volta, finché non cade.", {"duel_count": 3}),
    "vede_le_stelle": ("Vede le stelle", "SEES_STARS",
        "Se carica con almeno 3 di rabbia, chi è vicino all'urto resta confuso.",
        "se carica con almeno 3 di rabbia, il boss resta confuso.", {"count": 3, "seconds": 3.0, "duel_count": 3, "move": "signatures/hothead"}),
    "adesso_basta": ("Adesso basta", "ENOUGH",
        "Se un compagno va a terra la rabbia si riempie, e le sue mosse sono di nuovo pronte.",
        "se un compagno va a terra, nel giro dopo può agire due volte. Una volta per compagno.", {}),
    "una_tira_laltra": ("Una tira l'altra", "ONE_AFTER_ANOTHER",
        "Hothead dà una testata per punto di rabbia, su nemici diversi. Ognuna fa meno male.",
        "Hothead dà una testata per tacca, più leggera. Lo Squilibrio sale una volta sola.", {"multiplier": 0.5, "duel_amount": 0.5, "move": "signatures/hothead"}),
    "attaccaticcio": ("Attaccaticcio", "STICKY",
        "Raccoglie fino a 3 trappole della squadra: scattano sul primo nemico che colpisce.",
        "la sua prima mossa del giro fa scattare subito una trappola che avete in campo.", {"count": 3, "radius": 0.5}),
    "duro_a_cadere": ("Duro a cadere", "TOUGH",
        "Con metà della zavorra non va a terra: perde tutti i pezzi, e resta con un filo di vita.",
        "con almeno 3 di zavorra non va a terra: la perde tutta, e resta con un filo di vita.", {"bonus": 0.5, "multiplier": 0.05, "duel_count": 3}),
    "attrazione": ("Attrazione", "ATTRACTION",
        "A zavorra piena, le mosse della squadra che spingono i nemici vicini li mandano verso di lui.",
        "con 5 di zavorra, se un compagno spinge il boss, il boss resta anche spiazzato.", {"radius": 7.0, "duel_count": 5, "opening": "spiazzato"}),
    "merce_avariata": ("Merce avariata", "SPOILED",
        "Le prede tengono i loro stati: con Talon Drop li passano a tutti quelli su cui cadono.",
        "ogni scheggia ricorda gli stati che il boss aveva: Talon Drop glieli rimette tutti.", {}),
    "salta_su": ("Salta su!", "HOP_ON",
        "Se un élite sta per colpire un compagno, lo afferra e lo porta fuori. Una volta ogni 20 s.",
        "finché non ha agito tiene in volo il compagno messo peggio: il boss non può puntarlo.", {"interval": 20.0}),
    "preda_grossa": ("Preda grossa", "BIG_GAME",
        "Afferra anche un élite, se è a terra. Vale come tre prede, e lo tiene la metà del tempo.",
        "col boss a terra, Talon Drop vale come con 5 schegge, e non le spende.", {"duel_count": 5}),
    "trapianto": ("Trapianto", "GRAFT",
        "Spare Gill si mira anche su un compagno: per 10 s quello che colpisce resta corrotto.",
        "Spare Gill va anche a un compagno: la sua prossima mossa che colpisce lascia il boss corrotto.", {"seconds": 10.0}),
    "compagnone": ("Compagnone", "GOOD_MATE",
        "Cure, scudi e potenziamenti che gli dà un compagno li riceve interi anche il mostro più vicino.",
        "cure, scudi e aiuti che gli dà un compagno li riceve anche il compagno messo peggio.", {}),
    "come_nuovo": ("Come nuovo", "LIKE_NEW",
        "Dallo stadio 2: Gill Tide rimette pronta a ogni compagno la mossa che gli manca di più.",
        "dopo Gill Tide nessun compagno deve più riposare.", {"works_from_stage": 2}),
    "occhio_di_guardia": ("Un occhio di guardia", "GUARD_EYE",
        "Se un élite sta per colpire, uno schizzo gli va in faccia: il colpo parte un secondo dopo.",
        "può agire e poi difendere ancora a forza piena.", {"seconds": 1.0}),
    "rincaro": ("Rincaro", "RAISE_STAKES",
        "I Due schizzi rallentano anche i nemici che hanno già uno stato.",
        "se il boss ha già uno stato, il suo attacco base lo rallenta anche.", {}),
    "occhi_ubbidienti": ("Occhi ubbidienti", "OBEDIENT_EYES",
        "Delle sue firme scegli tu anche il secondo bersaglio, con un secondo clic.",
        "scegli il secondo occhio delle firme: sul boss lo ferisce, su un compagno lo protegge.", {"bonus": 7.0, "duel_amount": 0.33}),
    "corna_in_regalo": ("Corna in regalo", "GIFT_ANTLERS",
        "Shedding Bolt lascia le corna a terra: la mossa del compagno che lancia da lì fa anche fulmini.",
        "dopo Shedding Bolt il compagno dopo che ferisce aggiunge un fulmine ogni due tacche spese.", {"works_from_stage": 2, "seconds": 8.0, "radius": 3.0, "count": 2, "bonus": 7.0}),
    "capobanda": ("Capobanda", "RINGLEADER",
        "L'All-Out diventa di Natura: vale di più su chi è debole, e lascia tutti indeboliti.",
        "l'All-Out diventa di Natura: può sbilanciare il boss, e lo lascia indebolito.", {}),
    "fischio_d_inizio": ("Fischio d'inizio", "KICKOFF",
        "Quando stende un nemico, ogni compagno gli dà subito un attacco base. Una volta per raffica.",
        "quando è lui a mandare a terra il boss, ogni compagno gli dà un attacco base.", {}),
    "strofina_tutto": ("Strofina tutto", "RUBS_ALL",
        "Si carica anche su rovi, pozze e muri della squadra, e per 5 s chi li tocca resta carico.",
        "se avete qualcosa in campo prende una tacca in più, e quella cosa lascia il boss carico.", {"count": 5, "seconds": 5.0, "radius": 0.8}),
    "grilletto_facile": ("Grilletto facile", "EASY_TRIGGER",
        "Ogni 4 secondi il suo attacco base può fare una reazione, come una mossa.",
        "il suo attacco base può fare una reazione, e ti ridà lo stesso Focus.", {"interval": 4.0}),
    "secondo_tempo": ("Secondo tempo", "SECOND_HALF",
        "Dopo l'All-Out le sue mosse sono tutte pronte.",
        "dopo l'All-Out può agire un'altra volta, se restano azioni.", {}),
    "porta_in_giro": ("Porta in giro", "CARRIES_AROUND",
        "A collare aperto, chi viene spinto passa i suoi stati a quelli dietro, per metà del tempo.",
        "a collare aperto, quando ferisce il boss i suoi stati ricominciano: una volta l'uno.", {"multiplier": 0.5}),
    "risveglio_brusco": ("Risveglio brusco", "RUDE_AWAKENING",
        "Finita la paura o lo stordimento, il nemico resta sbilanciato: la prossima mossa lo stende.",
        "se il boss ha saltato un attacco, comincia il giro dopo sbilanciato.", {"seconds": 4.0}),
    "camaleonte": ("Camaleonte", "CHAMELEON",
        "Nella raffica la sua mossa prende l'elemento di quella subito prima.",
        "la sua mossa prende l'elemento di chi ha agito subito prima.", {}),
    "non_dimentica": ("Non dimentica", "REMEMBERS",
        "Anche l'attacco di un élite che lo colpisce gli lascia un'impronta, dell'elemento dell'élite.",
        "se il boss lo colpisce, o lui lo ferma, prende un'impronta di quell'elemento.", {}),
    "terracotta": ("Terracotta", "BAKED",
        "Una mossa di Fuoco di un compagno lo cuoce: niente impronte, e un colpo d'élite a vuoto.",
        "una mossa di Fuoco di un compagno lo cuoce: niente impronte, e un attacco su di lui fa metà.", {"multiplier": 0.0, "duel_amount": 0.5}),
    "due_manate": ("Due manate", "TWO_HANDFULS",
        "Clay Cast lascia insieme gli stati delle ultime due impronte, e poi le cancella.",
        "Clay Cast lascia al boss gli stati delle ultime due mosse dei compagni, e lui perde due tacche.", {}),
    "permaloso": ("Permaloso", "TOUCHY",
        "Chi colpisce uno scudo dato da lui resta rallentato, anche se lo scudo è sul domatore.",
        "se una sua protezione prende un attacco, il boss resta rallentato.", {"radius": 1.6, "element": "water"}),
    "boccone_indigesto": ("Boccone indigesto", "INDIGESTIBLE",
        "Se un élite lo colpisce da 3 gradi in su resta stordito, e lui si sgonfia.",
        "da 3 tacche, se il boss lo colpisce perde l'attacco dopo, e lui le tacche. Mai due turni di fila.", {"count": 3, "seconds": 2.5, "duel_count": 3}),
    "fino_a_scoppiare": ("Fino a scoppiare", "BURSTING",
        "Dallo stadio 2: se è già al massimo e si spaventa, parte da solo un Hot Air gratis.",
        "a 5 tacche, se il boss ferisce qualcuno parte un Hot Air gratis. Una volta per turno.", {"works_from_stage": 2, "move": "signatures/hot_air"}),
    "cenere_negli_occhi": ("Cenere negli occhi", "ASH_IN_EYES",
        "Il primo nemico che passa su un mucchietto di cenere resta confuso. La cenere resta.",
        "se finite il giro con 3 tacche, il boss comincia confuso e se ne va una.", {"radius": 0.55, "seconds": 3.0, "duel_count": 3}),
    "sangue_caldo": ("Sangue caldo", "WARM_BLOOD",
        "Finché l'All-Out è carico, la sua prima mossa di ogni raffica è gratis.",
        "finché l'All-Out è carico, la sua mossa non costa Focus.", {}),
    "tutto_fa_cenere": ("Tutto fa cenere", "ALL_ASH",
        "Lascia cenere chi cade con qualunque stato, e Rekindle rimette quello stato.",
        "a ogni giro prende una tacca per ogni stato diverso che ha il boss.", {}),
    "breccia": ("Breccia", "BREACH",
        "Se colpisce una debolezza, lì anche la prossima mossa di un compagno vale come debole.",
        "se colpisce una debolezza, anche la mossa dopo vale come debole. Una volta a giro.", {}),
    "nessuno_resta_indietro": ("Nessuno resta indietro", "NO_ONE_LEFT",
        "Trascina dal domatore il compagno a terra. Ogni 30 s; un ordine la ferma.",
        "se resta ferma un giro rialza un compagno a un quarto di vita. Una volta.", {"interval": 30.0, "speed": 7.0, "duel_amount": 0.25}),
    "uno_di_noi": ("Uno di noi", "ONE_OF_US",
        "Quando l'odore arriva a 5, i nemici vicini alla preda la mordono.",
        "con 5 tacche il primo attacco del boss finisce su di lui, e le tacche tornano a zero.", {"count": 5, "radius": 2.2, "interval": 0.8, "bonus": 2.0, "duel_count": 5}),
    "genitori_premurosi": ("Genitori premurosi", "DOTING_PARENTS",
        "Con 3 ingannati, il colpo di un élite su di lui lo prendono loro. Poi si svegliano.",
        "per 3 tacche il boss che lo colpisce fa metà danno, e poi parte spiazzato.", {"count": 3, "duel_amount": 0.5, "duel_count": 3, "opening": "spiazzato"}),
    "uovo_nel_nido": ("L’uovo nel nido", "EGG_IN_NEST",
        "In riserva lascia un uovo, che i nemici covano per 8 s. Se rientra prima esce lì, e li inganna.",
        "se esce, il prossimo attacco del boss va sull'uovo e si perde. Mai due turni di fila.", {"radius": 4.0, "seconds": 8.0}),
    "rapace_per_finta": ("Rapace per finta", "FAKE_RAPTOR",
        "Quando un inganno finisce, il nemico vede il rapace e scappa terrorizzato per 3 s.",
        "se nel giro ha usato una sua firma, il primo attacco del boss fa metà danno.", {"seconds": 3.0, "duel_amount": 0.5}),
    "acqua_vera": ("Acqua vera", "REAL_WATER",
        "Se metà del banco ha il segno d'Acqua, Deep Dive torna pronto. Una volta per raffica.",
        "se il boss ha il segno d'Acqua, Deep Dive tiene metà delle tacche.", {"bonus": 0.5, "duel_amount": 0.5}),
    "contro_il_ramo": ("Contro il ramo", "AGAINST_BRANCH",
        "Chi colpisce accanto a un muro o a una cosa della squadra cade. Un élite perde una tacca.",
        "con una cosa vostra in campo, un suo colpo a giro dà un passo di Squilibrio.", {"radius": 1.2}),
    "specchietto": ("Specchietto per le allodole", "LARK_MIRROR",
        "Ogni sua mossa lascia una piuma lucida, per 5 s: i nemici vicini ci vanno.",
        "ogni sua mossa lascia il boss anche distratto.", {"radius": 4.0, "seconds": 5.0, "opening": "distratto"}),
    "contropiede": ("Contropiede", "COUNTERFOOT",
        "Chi colpisce uno scudo dato da lui, o sbatte su Hedgehog, resta sbilanciato. Una volta per nemico.",
        "se il suo intervento ferma un colpo, il boss parte spiazzato il giro dopo. Anche se ha già agito.", {"radius": 1.6, "seconds": 6.0, "opening": "spiazzato"}),
    "infilzati": ("Infilzati", "SKEWERED",
        "Un nemico con gli aculei spinto o tirato addosso a un altro: restano fermi tutti e due per 2 s.",
        "ogni mossa di un compagno che sposta il boss dà una tacca in più. Una volta per giro.", {"seconds": 2.0, "radius": 0.35}),
    "attira_fulmini": ("Attira fulmini", "LIGHTNING_ROD",
        "Una mossa di Fulmine di un compagno colpisce a metà anche chi ha più aculei. Consuma un aculeo.",
        "ogni mossa di Fulmine di un compagno consuma una tacca e fa cadere una saetta in più.", {"multiplier": 0.5, "duel_amount": 6.0}),
    "interruttore": ("Interruttore", "SWITCH",
        "Ogni sua mossa rovescia la luce: accesa si spegne, spenta si accende. Il ritmo riparte da lì.",
        "se agisce, il giro dopo la luce resta com'era.", {}),
    "luce_amara": ("Luce amara", "BITTER_LIGHT",
        "Un élite che la colpisce mentre è accesa per 10 s non mira più lei, né chi le sta accanto.",
        "se il boss la colpisce in un giro in cui è accesa, per due turni non sceglie più lei.", {"seconds": 10.0, "radius": 2.5, "duel_count": 2}),
    "falsa_luce": ("Falsa luce", "FALSE_LIGHT",
        "Quando si spegne lascia lì una luce finta, finché non si riaccende: i nemici vicini ci vanno.",
        "da spenta, il primo attacco del boss va sulla luce finta e si perde. Il giro dopo resta spenta.", {"radius": 4.5}),
    "sgambetto": ("Sgambetto", "TRIP_UP",
        "Chi si rialza vicino a lui torna subito giù. Una volta per nemico, e solo finché ha fiato.",
        "quando il boss si rialza ha già una tacca di Squilibrio. A lui costa una tacca di fiato.", {"radius": 3.0, "duel_count": 1}),
    "testimone": ("Testimone", "HANDOVER",
        "Uscendo passa a chi entra potenziamenti e scudo. E chi entra attacca più in fretta, quanto il fiato.",
        "chi entra tiene potenziamenti e scudo. Se aveva almeno 3 tacche, il cambio non costa un'azione.", {"multiplier": 1.5, "duel_count": 3}),
    "gli_rubano_il_pranzo": ("Gli rubano il pranzo", "STOLEN_LUNCH",
        "Se una preda di Hot Pursuit cade, il compagno più vicino si cura, e una sua mossa torna pronta.",
        "dopo Hot Pursuit la prossima mossa di un compagno, in quel giro, non costa Focus.", {"heal_fraction": 0.1}),
    "ninna_nanna": ("Ninna nanna", "LULLABY",
        "Con la calma da 3 in su, chi è rallentato vicino a lei si addormenta. Una volta per nemico.",
        "se il boss è rallentato e lei ha 5 tacche, si appisola e perde un attacco. Costa 3 tacche.", {"count": 3, "radius": 4.0, "interval": 3.0, "seconds": 4.0, "duel_count": 3}),
    "acqua_cheta": ("Acqua cheta", "STILL_WATER",
        "Con la calma al massimo le reazioni non consumano il segno d'Acqua. Una volta per nemico a raffica.",
        "con 5 tacche, la prima reazione del giro col segno d'Acqua non lo consuma.", {}),
    "lascia_correre": ("Lascia correre", "LET_IT_PASS",
        "Con la calma al massimo, il primo colpo che ti ferirebbe non fa niente. Poi la calma va a zero.",
        "con 5 tacche, il primo colpo su di te non fa niente, e vanno a zero. Lo speciale è dimezzato.", {"duel_amount": 0.5}),
    "panchinaro": ("Panchinaro", "SUBSTITUTE",
        "Se un compagno va a terra e lui è in riserva, entra subito al suo posto. Una volta al minuto.",
        "se un compagno va a terra entra al suo posto, senza spendere un'azione. Una volta per duello.", {"interval": 60.0}),
    "ultimo_a_tavola": ("Ultimo a tavola", "LAST_AT_TABLE",
        "Se la sua mossa è l'ultima della raffica, un osso cade anche su chi è a terra, ovunque. Al più 12.",
        "se è l'ultimo ad agire nel giro, a Bone to Pick va bene qualunque preparazione.", {"count": 12}),
    "souvenir": ("Souvenir", "SOUVENIR",
        "Ogni osso ha l'elemento del suo élite. Bone to Pick usa quello che fa più male al bersaglio.",
        "Bone to Pick usa, fra gli elementi degli élite battuti, quello che fa più male al boss.", {}),
    "inciampo": ("Inciampo", "STUMBLE",
        "Chi sbatte contro un bozzolo resta sbilanciato, anche se è il bozzolo che rotola. Una volta a testa.",
        "se il boss attacca con almeno 2 fili alle zampe prende una tacca di Squilibrio. Una volta per turno.", {"seconds": 6.0, "radius": 0.35, "duel_count": 2}),
    "a_doppio_filo": ("A doppio filo", "DOUBLE_THREAD",
        "Se un bozzolo prende uno stato, lo prendono anche i bozzoli accanto. Una volta per stato.",
        "uno stato messo da un compagno consuma un filo, e dura un giro in più.", {"radius": 2.2}),
    "esce_diverso": ("Esce diverso", "CAME_OUT_DIFFERENT",
        "Chi entra dalla riserva ha la prima mossa che non sente le resistenze, e rompe l'armatura.",
        "chi entra ha la prima mossa che non sente le resistenze, e rompe l'armatura del boss.", {"seconds": 5.0, "bonus": 0.4}),
}

# mostro: normale, normale, nascosta
WHO = {
    "furetto_mascherato": ("lama_rovente", "battistrada", "assolo"),
    "medusa_ciclope": ("angelo_custode", "niente_sprechi", "doppia_traccia"),
    "talpa_geode": ("tana_comune", "atterraggio_pesante", "imboscata"),
    "lumaca_felce": ("radici_profonde", "custode", "terra_fertile"),
    "colibri_vortice": ("in_formazione", "fuori_tiro", "puntiglio"),
    "lemure": ("occhio_della_tempesta", "valigia_pronta", "dormiglione"),
    "tartaruga_cyborg": ("pesca_a_strascico", "provocatore", "ne_vado_ghiotto"),
    "tasso_occhi": ("mangia_tutto", "rimbalzo", "debito_di_sangue"),
    "falena": ("presagio_contagioso", "lesto", "passaparola"),
    "scarabeo": ("corazza_rovente", "ci_penso_io", "goloso"),
    "barracuda": ("ultimo_colpo", "risparmiatore", "idea_fissa"),
    "sfinge": ("domanda_doppia", "braccio_destro", "curioso"),
    "squalo": ("stesso_tubo", "testardo", "sull_incudine"),
    "lombrico": ("sente_tremare", "mal_comune", "straordinari"),
    "coniglio": ("una_faccia_sola", "contagioso", "anch_io"),
    "leone": ("basta_un_soffio", "entrata_di_scena", "collezionista"),
    "agnello": ("vede_le_stelle", "adesso_basta", "una_tira_laltra"),
    "scorpione": ("attaccaticcio", "duro_a_cadere", "attrazione"),
    "pipistrello": ("merce_avariata", "salta_su", "preda_grossa"),
    "axolotl": ("trapianto", "compagnone", "come_nuovo"),
    "cavalluccio": ("occhio_di_guardia", "rincaro", "occhi_ubbidienti"),
    "cervo": ("corna_in_regalo", "capobanda", "fischio_d_inizio"),
    "scoiattolo": ("strofina_tutto", "grilletto_facile", "secondo_tempo"),
    "clamidosauro": ("porta_in_giro", "risveglio_brusco", "camaleonte"),
    "elefante": ("non_dimentica", "terracotta", "due_manate"),
    "pescepalla": ("permaloso", "boccone_indigesto", "fino_a_scoppiare"),
    "upupa": ("cenere_negli_occhi", "sangue_caldo", "tutto_fa_cenere"),
    "formica": ("breccia", "nessuno_resta_indietro", "uno_di_noi"),
    "cuculo": ("genitori_premurosi", "uovo_nel_nido", "rapace_per_finta"),
    "martin": ("acqua_vera", "contro_il_ramo", "specchietto"),
    "istrice": ("contropiede", "infilzati", "attira_fulmini"),
    "lucciola": ("interruttore", "luce_amara", "falsa_luce"),
    "ghepardo": ("sgambetto", "testimone", "gli_rubano_il_pranzo"),
    "rana": ("ninna_nanna", "acqua_cheta", "lascia_correre"),
    "gipeto": ("panchinaro", "ultimo_a_tavola", "souvenir"),
    "bruco": ("inciampo", "a_doppio_filo", "esce_diverso"),
}


def effects() -> dict:
    """Il numero di ogni effetto, dall'enum di PassiveData."""
    text = (ROOT / "scripts/resources/passive_data.gd").read_text()
    names = re.search(r"enum Effect \{(.*?)\}", text, re.S).group(1)
    return {name.strip(): k for k, name in enumerate(n for n in names.split(",") if n.strip())}


def file_of(name: str, numbers: dict) -> str:
    title, effect, text, duel, values = PASSIVES[name]
    head = ['[gd_resource type="Resource" script_class="PassiveData" format=3]', "",
            '[ext_resource type="Script" path="res://scripts/resources/passive_data.gd" id="1"]']
    body = ["", "[resource]", 'script = ExtResource("1")', f'display_name = "{title}"', f'description = "{text}"', f'duel_text = "{duel}"']
    if "opening" in values:
        head.append(f'[ext_resource type="Resource" path="res://data/duel_openings/{values["opening"]}.tres" id="2"]')
    if "move" in values:
        head.append(f'[ext_resource type="Resource" path="res://data/moves/{values["move"]}.tres" id="move"]')
    if "element" in values:
        head.append(f'[ext_resource type="Resource" path="res://data/types/{values["element"]}.tres" id="element"]')
    body.append(f"effect = {numbers[effect]}")
    for key, value in values.items():
        body.append('duel_opening = ExtResource("2")' if key == "opening" else f'{key} = ExtResource("{key}")' if key in ("move", "element") else f"{key} = {value}")
    return "\n".join(head + body) + "\n"


def monster_with(text: str, names: tuple) -> str:
    """Il file del mostro coi suoi tre collegamenti (toglie quelli di prima)."""
    text = re.sub(r'\[ext_resource [^\n]*path="res://data/passives/[^\n]*\n', "", text)
    text = re.sub(r"\n(?:passives|hidden_passive) = [^\n]*(?=\n(?:.*\n)*\Z)", lambda m: m.group(0), text)
    head, tail = text.rsplit("[resource]", 1)
    tail = re.sub(r"\n(?:passives|hidden_passive) = [^\n]*", "", tail)
    links = "".join(f'[ext_resource type="Resource" path="res://data/passives/{n}.tres" id="passive_{k}"]\n' for k, n in enumerate(names, 1))
    last = head.rindex("[ext_resource ")
    end = head.index("\n", last) + 1
    head = head[:end] + links + head[end:]
    script = re.search(r'\[ext_resource type="Script" path="res://scripts/resources/passive_data.gd" id="([^"]+)"\]', head)
    if script is None:
        raise SystemExit("manca lo script delle passive in un mostro")
    tail = tail.rstrip("\n") + f'\npassives = Array[ExtResource("{script.group(1)}")]([ExtResource("passive_1"), ExtResource("passive_2")])\nhidden_passive = ExtResource("passive_3")\n'
    return head + "[resource]" + tail


def main() -> None:
    numbers = effects()
    used = [name for three in WHO.values() for name in three]
    wrong = [f"{n}: usata {used.count(n)} volte" for n in PASSIVES if used.count(n) != 1]
    wrong += [f"{n}: effetto sconosciuto" for n, p in PASSIVES.items() if p[1] not in numbers]
    wrong += [f"{n}: frase troppo lunga" for n, p in PASSIVES.items() if max(len(p[2]), len(p[3])) > 100]
    if wrong:
        raise SystemExit("\n".join(wrong))
    files = {OUT / f"{name}.tres": file_of(name, numbers) for name in PASSIVES}
    for monster, names in WHO.items():
        path = ROOT / f"data/monsters/{monster}.tres"
        if not path.exists():
            continue  # lo scrive tools/line_data.py
        files[path] = monster_with(path.read_text(), names)
    late = [path for path, text in files.items() if not path.exists() or path.read_text() != text]
    if "--check" in sys.argv:
        raise SystemExit("da riscrivere: " + ", ".join(p.name for p in late) if late else 0)
    OUT.mkdir(exist_ok=True)
    for path in late:
        path.write_text(files[path])
    print(f"{len(PASSIVES)} passive, {len(late)} file scritti")


if __name__ == "__main__":
    main()
