# Scena dell'evoluzione, EV2: Terra, Natura, Metallo

**Obiettivo:** talpa, lumaca e tartaruga hanno la loro scena, come il furetto. Progetto: `docs/superpowers/specs/2026-12-28-scena-evoluzione-design.md`. Regia, telecamera, salto e collegamenti sono quelli di EV1: qui si aggiungono solo dati, gesti, tre involucri e i loro suoni.

**Regole:** pezzi veri in 3D low-poly a tre toni (pietra, felce, piastre), niente luci di Godot; numeri nei `.tres`; un gesto per disegno, mai lo stesso; le sfornate non cambiano i movimenti che ci sono.

1. **I gesti** (`tools/rig_mole_evolve.py`, `rig_snail_evolve.py`, `rig_turtle_evolve.py`): "si raccoglie" per gli stadi 1 e 2, "esce" per 2 e 3. Prova: `test_rig -- --who=N --check` e i fogli guardati.
2. **I pezzi comuni** degli involucri solidi: lastre con spessore a tre toni, che arrivano una per una, si aprono in schegge e cadono (`evolution_solid.gd`, shader `evolve_solid`).
3. **Terra:** le lastre si alzano da terra e si chiudono in un sasso; stadio 2 si spacca, stadio 3 dalle crepe escono i cristalli.
4. **Natura:** una felce si arrotola attorno a spirale; stadio 2 si srotola a metà, stadio 3 si apre tutta.
5. **Metallo:** piastre che si chiudono coi bulloni; allo stadio 3 la cupola si apre a spicchi.
6. **Suoni:** si chiude e si rompe per ognuno.
7. **Prova:** gruppo `linee` di `test_evolution_scene` (tempi, vista, stato alla fine, per ogni linea con l'involucro), foto in brughiera, video, documenti, PR. Poi si aspetta il giudizio di Davide.

**Da guardare con attenzione:** mostro largo (tartaruga) che esce dallo schermo; pezzi che restano dopo il salto; il corpo nuovo che buca l'involucro prima della rottura; pendii; di notte la pietra scura si deve leggere.
