# I segni a terra dei colpi in arrivo

**Perché.** Davide, 2026-12-28: il riquadro che evidenzia le mosse sul terreno va "fatto meglio, soprattutto quello dei boss". Oggi sono strisce arancioni (boss, luoghi, temporale) e fucsia piatto (élite).

**Scelto da lui sulle foto e sui filmati di prova, 2026-12-28:** "mi piacciono molto crepe e ombra"; sì alla fusione, "ma per fulmini e trappole farei qualcosa di più sobrio"; il bordo "deve essere chiaro ma non per forza così marcato"; "C per i boss, B per il resto".

| Chi | Dentro | Bordo |
|---|---|---|
| Boss nella tana (colpi, terra che trema alle 20:00, mano piantata) | Ombra + Crepe: buio a puntini, una fila di brace corre nel verso del colpo, dietro si aprono le crepe | C, Crepa: linea sottile e spezzata |
| Élite, guardiani, Colosso | Ombra: buio a puntini e fila di brace | B, Alone: luce che sfuma in dentro |
| Cose dei luoghi e fulmini del temporale | Velo leggero che si tinge piano, niente brace | B, Alone, più tenue |

- Rosso = colpisce anche il domatore; verde = solo i nemici, o la mano piantata da colpire.
- La luce ai piedi del domatore resta accesa sopra il segno.
- Il "!" sopra il mostro preso di mira da un élite ha il colore delle aree: diventa rosso anche lui.

**Non cambiano:** misure, tempi, danni; la mira nel Focus (compreso il segno di dove riparte una tecnica fra le pietre) e il duello; l'ombra della madre in volo.

**Modi considerati.** Uno shader solo con tre aspetti nei dati, usato da élite e brughiera (scelto: una regola sola per tutti i segni). Uno shader per aspetto: tre copie della stessa forma da tenere uguali. Disegni sfornati a fotogrammi: non seguono aree di ogni misura né il pendio.

**Vincoli.** L'aspetto è un dato (`.tres`); il segno copre esattamente l'area che colpisce, né più né meno; va col tempo del gioco; segue il rilievo; shader nell'elenco di `shader_warmup.tres`.
