# Lo smalto, passo S5: il patto e l'evoluzione

*2026-12-28. "Va bene, fai S5" (Davide; S4 approvato con le stesse parole). Progetto: `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`; bozzetti: `docs/bozze/interfaccia/15_mentre_giochi/H1_patto.jpg` e `H2_evoluzione.jpg`.*

**Cosa cambia:** solo chi disegna. Regole, segnali, frasi, numeri e tasti restano; in più si guarda con A/D, W/S o le frecce e Invio prende (nella pagina delle mosse del patto Invio stringe il patto, come prima).

**Le composizioni, tutte diverse da carte e mossa da imparare:**
- *Patto, il prezzo:* una fascia larga in alto, strappata in mezzo alla creatura: a sinistra è ancora corrotta (viola, occhi rossi), a destra è già del suo colore. Sotto, i tre prezzi in riga. "Il patto" a lettere ritagliate.
- *Patto, dopo il prezzo:* lo strappo se ne va a sinistra, il viola sparisce. Mosse d'inizio in due colonne, passive (creatura rara) in tre.
- *Patto, chi lasci:* i mostri in fila, ognuno nel suo riquadro storto; quello guardato si allarga e sotto si legge cosa perdi.
- *Evoluzione:* i raggi a sinistra col mostro nuovo, quello di prima piccolo, il nome a lettere ritagliate in basso; a destra di quanto cresce, le strade e la firma nuova.
- *Evoluzione, la firma:* mostro a sinistra, strappo nero a destra con le quattro mosse.

**Pezzi nuovi:** `ChoiceBlock` (una scelta che dice tutto senza aprirsi: titolo, frase, striscia dei numeri), `ChoiceVeil` (il velo), `PactBoard`, `PactRow`, `EvolutionBoard`, `MoveSlab` (la lastra di una mossa da lasciare, comune con la mossa da imparare), shader `enamel_corrupted`. `ChoiceList` impara le colonne.

**Prove:** `test_pact_screen`, `test_evolution_screen`, `test_pact`, `test_pact_recruit`, `test_reserve_pact`, `test_evolution`, `test_learn_moves`, `test_learn_screen`, `test_choice_tour`; più ogni creatura, prezzo, passiva e mossa d'inizio del gioco. Foto, filmato, partite automatiche.

**Scelte di Claude, da giudicare:** la creatura sta sempre con la faccia dalla parte ancora corrotta, così si vede l'occhio rosso; l'evoluzione copre tutto lo schermo e la squadra lì non si vede (prima restava accesa in basso); i nomi delle passive e delle mosse non hanno più il rombo delle firme, lo dice la parola "Firma"; la frase della strada è più corta ("due statistiche in più, per sempre").
