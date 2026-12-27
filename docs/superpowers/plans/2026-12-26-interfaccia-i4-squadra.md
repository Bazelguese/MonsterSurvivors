# Interfaccia I4: la Squadra

**Spec:** `docs/superpowers/specs/2026-12-26-interfaccia-brughiera-design.md` ("Squadra e Cimeli"), bozzetto `docs/bozze/interfaccia/6_squadra.jpg`.
**Via libera di Davide:** 2026-12-26, "Va bene, fai I4".

## Cosa fa

"Squadra" nella pausa apre il bivacco: di notte, nella radura, i mostri in campo stanno attorno al fuoco e quelli in riserva fuori dalla luce, col domatore in piedi a sinistra. Chi si guarda viene davanti con un balzo e a destra si legge tutto di lui: elemento, livello, vita, mosse coi numeri veri di adesso, carattere, gemme e carte prese, passiva, prossima mossa ed evoluzione. A e D cambiano mostro, il clic pure, Esc torna alla pausa. Vale in brughiera, arena e canyon.

## Pezzi

| File | Compito |
|---|---|
| `scripts/ui/camp_monster.gd` (`CampMonster`) | quello che si sa di un mostro, e le frasi da leggerne |
| `scripts/resources/camp_config.gd`, `data/config/camp.tres` | posti, camera, misure, luci, fuoco, colonna |
| `scripts/ui/camp_fire.gd` (`CampFire`), `shaders/camp_fire.gdshader` | il falò: tronchi, lingue di fuoco dal forno, faville, luce che trema |
| `scripts/ui/camp_stage.gd` (`CampStage`) | la scena 3D a parte: radura, fuoco, figure, domatore, camera |
| `scripts/ui/menu_page.gd` (`MenuPage`) | quello che le colonne dei menu hanno uguale: nome gotico, stoffa, frasi che vanno a capo (nasce da `ZonesMapPage`, che ora la usa) |
| `scripts/ui/camp_page.gd` (`CampPage`) | la colonna a destra |
| `scripts/ui/camp_menu.gd` (`CampMenu`), `scenes/camp_menu.tscn` | il nodo: segnali, apertura, tasti, mouse, nomi sulle teste |
| `scripts/ui/camp_menu_checks.gd`, `scenes/tests/test_camp_menu.tscn` | la prova |

Cambiano `pause_menu.gd` (voce "Squadra", `Page.SQUAD`, segnale `squad_wanted`), `scenes/main.tscn` (nodo e collegamenti), `shaders/duel_ground.gdshader` (la corruzione si può spegnere).

## Regole

- La scena disegna e si muove solo mentre è aperta, e intanto il mondo della partita non si disegna.
- I numeri delle mosse sono quelli veri di adesso, con statistiche, livello e carte: le mosse in campo, come arrivano dalla squadra.
- Niente numeri di posti fissi: da un mostro a sei, chi è in campo e chi no lo dice `field_changed`; chi non è né qua né là è via per un passaggio.
- Un'informazione nuova di un mostro è una riga di `CampMonster`, mai una scritta disegnata a parte.
- Il mouse non sceglie passando: chi si guarda si sposta davvero, quindi serve il clic; sotto il mouse il nome si accende.

## Attenzioni

- Un mostro solo; sei mostri; uno a terra; uno via; un posto vuoto: la scena resta leggibile e i nomi non si coprono.
- Medusa che torna polipo, patto che cambia un mostro: nome, disegno e mosse sono quelli di adesso.
- Il mostro con più testo (quattro mosse lunghe, carte e gemme) sta nella colonna senza scendere sotto i 18 punti.
- Esc mentre uno sta ancora saltando; aprire e chiudere di fretta.

## Passi

- [x] 1. `CampMonster` e `MenuPage`, con la prova delle frasi
- [x] 2. La scena: radura, fuoco, posti, balzo
- [x] 3. Colonna, nomi, tasti e mouse
- [x] 4. Pausa e collegamenti; prove esistenti adattate
- [x] 5. Foto e filmato contro il bozzetto
- [x] 6. Tutte le prove toccate, revisione
- [x] 7. CLAUDE.md, diario, commit, PR

## Scelte di Claude, da confermare giocando

- La radura è quella del duello, senza la corruzione, e il domatore sta come quando si ferma in partita, non in guardia.
- Quattro posti ad arco dietro al fuoco, cinque fuori dalla luce (tre di riserva e due per chi è via in un passaggio).
- Il mouse accende il nome ma non sceglie: ci vuole il clic.
- Di ogni mossa si legge anche cosa fa il carattere, con le gemme e le carte prese. Se il testo è troppo si stringe, e per ultimo le notizie di una mossa vanno tutte di fila.
- Meccanica (ardore, batteria...) e ruolo non ci sono: restano nella scheda che si vede con Tab.
