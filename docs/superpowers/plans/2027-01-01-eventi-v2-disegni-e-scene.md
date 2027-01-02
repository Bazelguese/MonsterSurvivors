# Eventi della brughiera, passo V2: ritocchi con disegni e scene corte

Piano del passo V2 di `docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md` (sezione 5 e "Scene corte"). "Unisci la PR 259 e fai il V2", Davide, 2027-01-01.

1. **Raduno che dorme.** L'orda tiene una banda a riposo (`band_rested`): ferma, non mirata, senza danno, con le zeta. La sveglia il primo colpo (una mossa fa il doppio, in quel fotogramma) o chi arriva in sella (`band_roused`); `host_woken`.
2. **Viandante.** Un segreto al posto dello scambio (`ZonesReveal.on_secret_wanted`): chi è e a cosa è debole, poi regola e attacchi. Senza cimeli: cura e segreto. Ladri scappati: dopo `trader_returns` secondi torna lui col cimelio.
3. **Creatura rara.** Freccia e colonna dicono dov'è passata, poi le sue impronte (`ZonesTrailView`); `Show.spot()` è dove portano i segni.
4. **Ladri.** Uno ha il cimelio in bocca (`ZonesLootView`); cade lui, lo prende un altro; al terzo torna.
5. **Assalto.** I primi 20 con gli scudi (`ZonesShieldView`): da davanti un quarto del danno, finché non sono spinti o a terra. Chi viene da un raduno lasciato andare è l'esercito che assale.
6. **Scene corte.** `ZonesEventScene`: un'inquadratura per Colosso, Guerra, Schieramento, Carica, Luna rossa; Invio la salta; opzione "Scene degli eventi".
7. Prove (`test_zones_checks`, gruppi degli eventi e `events_scenes`), foto, partita automatica, documenti.
