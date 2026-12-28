# Lo smalto, passo S4: le carte e la mossa da imparare

*2026-12-28. "Va bene, fai S4" (Davide; S3 approvato con le stesse parole). Progetto: `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`; bozzetto delle carte: `docs/bozze/interfaccia/15_mentre_giochi/G4_carte.jpg`.*

**Cosa cambia:** solo chi disegna. Regole, segnali, frasi, numeri e tasti 1-4 / Esc restano. In più (scelta di Claude): W/S o le frecce guardano le carte, Invio prende quella guardata, perché i testi interi stanno sulla scelta guardata.

**Perché una scelta si apre:** oggi i testi di una mossa arrivano fino a 7 righe e scendono a 11 punti per starci. Sotto i 24 non si legge al volo: quindi la scelta guardata si apre e dice tutto a 26, le altre dicono nome, a chi va e il numero che cambia.

**Due composizioni diverse** (regola: mai due schermate uguali):
- Carte: scheggia di raggi a sinistra col mostro, lastre a destra, dietro si vede il gioco scurito.
- Mossa da imparare: i raggi riempiono lo schermo, il mostro è a destra, a sinistra un grande strappo nero con la mossa nuova come lama gigante che ne esce. Pagina 2: le mosse che ha sono lastre a sinistra.

**Pezzi:**
- `scripts/ui/choice_slab.gd` (`ChoiceSlab`): una scelta in smalto, corta o aperta. Tutte le scritte passano da `words()`, così le prove le leggono.
- `scripts/ui/choice_list.gd` (`ChoiceList`): le lastre in fila, mouse, W/S, Invio, uscita. La lastra aperta è alta uguale per tutte, così il mouse non le fa ballare.
- `scripts/ui/choice_hero.gd` (`ChoiceHero`): il mostro grande, l'emblema di una reazione o il volto del domatore, col nome.
- `scripts/ui/choice_key.gd` (`ChoiceKey`): un comando piccolo ("4 Rimescola", "Esc Indietro").
- `scripts/ui/learn_board.gd` (`LearnBoard`): lo sfondo e le scritte della mossa da imparare.
- `ChoiceFacts.element`: di che elemento è chi riceve la carta (lo sa la progressione). `Hud.tamer_pictured`: il volto del domatore vestito com'è.

I pezzi "Manifesto" (`ChoicePoster`, `ChoiceRibbon`…) restano per patto, evoluzione e premi fino a S5 e S6.

**Prove:** `test_card_facts`, `test_gem_cards`, `test_learn_screen`, `test_learn_moves`, `test_cards`, più ogni mossa e gemma del gioco sulle lastre: niente sotto i 24, niente fuori, niente sopra altro. Foto e filmato guardati. Partite automatiche.

**Giudizio di Davide, 2026-12-28:** "Va bene, fai S5".
