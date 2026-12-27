# Interfaccia I5: i Cimeli

**Spec:** `docs/superpowers/specs/2026-12-26-interfaccia-brughiera-design.md` ("Squadra e Cimeli"), bozzetto `docs/bozze/interfaccia/7_cimeli.jpg`.
**Via libera di Davide:** 2026-12-27, "Va bene" (al menu Squadra e a passare ai Cimeli).

## Cosa fa

"Cimeli" nella pausa, solo nella brughiera: un ramo secco davanti alla luna, e ogni cimelio che hai pende da un filo e dondola. Quello guardato scende più grande, appeso alla stoffa ocra, e gira su sé stesso; di fianco le sue due frasi, partita e boss. I fili vuoti sono quelli che puoi ancora riempire. Un cimelio rubato è grigio, col filo tagliato. In basso si legge se un altare ti aspetta. A e D cambiano cimelio, il clic pure, Esc torna alla pausa.

## Pezzi

| File | Compito |
|---|---|
| `scripts/ui/menu_place.gd` (`MenuPlace`) | quello che le pagine della pausa in un nodo loro hanno uguale: comparire e sparire, mondo della partita fermo, tasti, mouse, comandi in fondo (nasce da `CampMenu`, che ora la estende) |
| `scripts/zones_spike/zones_branch.gd` (`ZonesBranch`), `scenes/zones_branch.tscn` | la pagina: segnali, cosa pende, quanti fili restano |
| `scripts/zones_spike/zones_branch_view.gd` (`ZonesBranchView`) | il ramo: posti, fili, dondolio, cimeli in 3D |
| `scripts/zones_spike/zones_branch_page.gd` (`ZonesBranchPage`) | la colonna a destra (estende `MenuPage`) |
| `scripts/zones_spike/zones_branch_config.gd`, `data/config/zones_branch.tres` | misure e tempi |
| `shaders/branch_night.gdshader` | cielo, luna, nuvole |
| `tools/relic_branch.py` | disegna il ramo in `art/relics/branch.png` e scrive dove passa nella configurazione |
| `scripts/zones_spike/zones_branch_checks.gd`, `scenes/tests/test_zones_branch.tscn` | la prova |

Cambiano `pause_menu.gd` (voce, `Page.RELICS`, `relics_wanted`, `has_relics`), `tools/moor_scene.py` (nodo e collegamenti), la mappa (via il terzo gruppo di Tab: era lì finché mancava questa pagina).

## Regole

- Quanti fili: uno per cimelio che si ha o che è stato rubato, uno per altare che aspetta, uno per roccaforte che deve ancora lasciare il suo altare. Scesi nella tana, i fili vuoti spariscono: non si riempiono più.
- Nessun posto fisso: da nessun cimelio a sei e più; quello guardato prende più posto e gli altri si stringono lungo il ramo.
- Il mouse accende il nome, il clic sceglie, come nella Squadra.

## Passi

- [x] `MenuPlace`, e `CampMenu` che la estende (la sua prova resta uguale)
- [x] Ramo e notte
- [x] Vista, colonna, nodo, voce nella pausa, collegamenti
- [x] Via i cimeli dalla mappa
- [x] Prova, foto, filmato
- [x] Prove di pausa, mappa, squadra, brughiera, riscaldamento degli shader
