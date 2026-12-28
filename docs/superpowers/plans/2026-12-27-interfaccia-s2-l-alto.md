# Lo smalto, S2: l'alto

**Spec:** `docs/superpowers/specs/2026-12-27-interfaccia-smalto-design.md`, bozzetti G1 e G2 in `docs/bozze/interfaccia/15_mentre_giochi/`.
**Via libera di Davide:** 2026-12-27, "Va bene, fai S2".

## Pezzi

| File | Compito |
|---|---|
| `scripts/ui/hud_piece.gd` (`HudPiece`) | la base di ogni zona: un foglio, le scritte sopra, si riscolpisce solo se cambia la firma |
| `scripts/ui/hud_center.gd` | il luogo, l'evento, l'élite o il boss: tessera d'osso, nome, numero grande, lama che si riempie |
| `scripts/ui/hud_notices.gd`, `hud_notice_card.gd` | gli avvisi, schegge nere sotto il radar, col muso se parla un mostro |
| `scripts/ui/hud_alert.gd` (`HudAlert`) | il pericolo: lastra gialla a sinistra, sotto il domatore |
| `scripts/ui/hud_prompt.gd` | un tasto alla volta, su una gemma |
| `scripts/ui/hud_conditions.gd` | quello che dura, a righe sotto l'orologio |
| `scripts/ui/minimap.gd` | il radar: un disco di pietra con le gemme dei luoghi |
| `elite_bars.gd`, `monster_bars.gd`, `target_marks.gd` | barre e segni sopra le creature |
| `zones_hud.gd`, `zones_errand_hud.gd`, `zones_obstacle_hud.gd`, `zones_giant_hud.gd` | le scritte sul mondo e il gigante |

## Scelte di Claude

- **I pericoli vanno a sinistra**, mai sopra il punto da cui scappare, e non prendono più il posto di un avviso.
- **Nel Focus contro il gigante** le tacche si leggono in alto sulla sua barra, la stessa di quando si gioca.
- **La durata della partita** (accanto all'orologio) si legge con Tab.
- **La lama** di un evento segue il numero grande che ha accanto; il tempo che resta è scritto nella riga.
- Costo dei pezzi in alto, da fermi: circa 0,14 millesimi di secondo a fotogramma.

## Passi

- [x] Pezzi dell'alto, radar, scritte sul mondo
- [x] Prove aggiornate e rilanciate
- [x] Partite automatiche intere coi menu (arena, canyon, brughiera) e passaggio al duello
- [x] Foto
- [x] Filmato
- [x] Giudizio di Davide (2026-12-27): bello, ma troppo invadente. Ripreso il 2026-12-28 ("Vai continua") con tre proposte per pulire lo schermo, in fondo alla spec dello smalto (prima era in pausa)
