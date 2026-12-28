# Lo schermo pulito: "Respira" (passo S2b dello smalto)

**Scelto da Davide il 2026-12-28:** "costruisci 'Respira' ma aumenta la minimappa". Spec: `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`, ultima sezione. Bozzetti: `docs/bozze/interfaccia/16_schermo_pulito/2_respira_*.jpg`.

**Regola:** a riposo quasi niente; un pezzo cresce quando gli succede qualcosa, poi si ritira. Tab apre tutto. Nessuna informazione si perde. Veste, sistemi, segnali e testi restano quelli.

- [x] Attrezzi: il filo (`EnamelSheet.thread`), la novità di una frase (`HudNews`: aperta all'arrivo, poi si ritira; una riga coi numeri che cambiano resta), tempi in `hud_zones.tres`
- [x] Squadra: muso su rombo, filo della vita; cresce se è ferito grave o a terra; gemme solo per le mosse in ricarica; la meccanica è quanto è acceso il rombo
- [x] Domatore: volto piccolo, due fili; la vita cresce sotto il 30%; livello e massimi con Tab; riserva solo se c'è qualcuno
- [x] All-Out: gemma che si riempie, lastra d'oro quando è pronto
- [x] Centro: nome e numero, filo; righe all'arrivo
- [x] Avvisi, pericolo, tasto, cose che durano
- [x] Radar largo 190 (nel bozzetto 132, prima 216), senza nero attorno; conto dei nemici con Tab
- [x] Prove aggiornate e nuove, foto, misura di quanto copre, video, partita automatica
- [x] Ritocchi di Davide dopo averlo visto: radar 232; domatore e squadra più grandi di un quarto; All-Out come barra gialla sotto il Focus (`AllOutBar` al posto di `AllOutBadge`); pronto, la barra brilla e i musi si caricano di luce (`hud_charge.gdshader`)
- [x] Notifiche laterali (`HudNotices`): linguette, cassetto con N, tenuto premuto toglie, opzione "Avvisi"
