# Eventi della brughiera, passo V3: il boss si fa vivo

Piano del passo V3 di `docs/superpowers/specs/2027-01-01-eventi-brughiera-design.md` (sezione 4, "Il boss si fa vivo"). "Unisci la PR 260 e fai il V3", Davide, 2027-01-02.

1. **Dati.** `BossVisitData` (`data/bosses/visits/`, scritti da `tools/boss_visits.py`), campo `visit` di `BossBodyData`; vuoto = quel boss non si fa vivo. Evento `Kind.VISIT`, atto 3 (in più), che `ZonesDraw` veste con la visita del boss uscito. Orario: `visit_window`, ad almeno `visit_apart` da un altro evento. Fuori dal Bosco (`wood_data.py`).
2. **Regole.** `ZonesVisit` (`zones_visit.gd`, solo segnali): chi si avvicina al buio, le sette maschere, le tre mani.
3. **Chi è preso.** Un mostro tenuto fermo sta dove dice la visita: Squadra (`on_monster_seized`), lista del Focus ("preso"), sella. Andando in riserva si libera.
4. **Disegno.** `ZonesVisitView`; la mano sola è `BossHand`, ricavata dal corpo de L'ultimo domatore. L'inquadratura d'inizio sta nei dati della visita (`ZonesEventScene`).
5. **Riuscito:** `ZonesReveal.on_visit_won` (chi è, e due o tre colpi di Squilibrio).
6. Prove (`events_visit`, per ogni boss), foto, partita automatica, documenti.

Casi da guardare: un mostro solo in campo (non esce); Focus aperto mentre tocca a lui muoversi (aspetta); il mostro preso va in riserva, a terra o evolve; si entra in una roccaforte o nella tana a metà; pausa.
