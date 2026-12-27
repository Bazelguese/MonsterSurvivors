# Set del domatore, passo V1: il camerino e i primi tre set

Dal progetto `docs/superpowers/specs/2026-12-26-set-domatore-design.md`. Le scelte qui sotto sono di Claude.

1. **Il forno a pezzi.** `tools/tamer_wardrobe.py` usa le forme di `tamer_model.py` (che continua a fare i tre modelli della partita, identici) e scrive in `art/tamer/wardrobe/` un file per pezzo. Corpo = collo, sciarpa, ossa e movimenti; testa; mani; vestito = dal collo agli stivali. Così un vestito può cambiare anche calzoni e stivali.
2. **Confini fra i pezzi**, controllati dal forno: maniche strette dopo il gomito, mani che coprono da lì in giù, testa che non scende sul vestito, suole sempre quelle (i movimenti sono misurati lì).
3. **Una figura sola nel gioco.** `TamerOutfit` unisce i quattro pezzi in un modello con un foglio di tessuto solo: ombra, sagoma nel canyon, stoffa e prove non sanno che è fatto a pezzi, e si disegna in un colpo come prima.
4. **I set di oggi diventano tre set** (cappuccio, cappello, capo scoperto) nello stesso guardaroba.
5. **Il camerino**, `scenes/tests/test_tamer_wardrobe.tscn`, che estende la vetrina del domatore.
6. La partita e il duello non cambiano: i pezzi ci entrano al passo V5, col ritratto fatto dai pezzi e il colore della sciarpa per classe.
