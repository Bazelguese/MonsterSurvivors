class_name DuelHudConfig
extends Resource
## Dove stanno i pezzi della schermata del duello, quanto sono grandi e in
## quanto tempo si aprono (docs/PIANO_REGIA_DUELLO.md, sezione 4). Misure in
## pixel dello schermo di progetto (1920x1080).

@export_group("Boss")
## La targa: nome e vita. Sotto, tacche ed elementi.
@export var boss_plate: Rect2 = Rect2(800.0, 20.0, 1080.0, 50.0)
## La colonna dei foglietti (segno, stati, cose in attesa): spigolo in alto a
## destra, larghezza, e fin dove può scendere.
@export var chips_corner: Vector2 = Vector2(1884.0, 124.0)
@export var chips_width: float = 345.0
@export var chips_bottom: float = 500.0

@export_group("Reazione")
## La reazione che la voce scelta farebbe: dove, e quanto è larga.
@export var slip_at: Vector2 = Vector2(30.0, 104.0)
@export var slip_width: float = 660.0
## Lo stesso mentre si sceglie chi interviene: basso e largo, sotto le voci.
@export var help_slip: Rect2 = Rect2(1236.0, 912.0, 654.0, 86.0)

@export_group("Ventaglio")
## Lo spazio che può occupare: non va mai sopra (gli occhi del boss) né sotto (la squadra).
@export var fan_room: Rect2 = Rect2(1190.0, 520.0, 700.0, 404.0)
@export var row_size: Vector2 = Vector2(590.0, 38.0)
@export var row_gap: float = 5.0
@export var card_size: Vector2 = Vector2(650.0, 172.0)
## Quanto rientrano la prima e l'ultima striscia, e di quanti gradi gira ognuna.
@export var fan_curve: float = 34.0
@export var fan_turn: float = 0.7

@export_group("Chi agisce")
## I nomi nella vista generale: la lastra di chi è scelto, le strisce degli altri.
## Finiscono in fondo allo spazio del ventaglio.
@export var roster_card: Vector2 = Vector2(610.0, 138.0)
@export var roster_row: Vector2 = Vector2(560.0, 46.0)
@export var roster_gap: float = 11.0

@export_group("Schermata viva (docs/PIANO_INTERVENTI.md, sezione 6)")
## Un bordo per elemento; l'ultimo senza elemento è quello del domatore.
@export var edges: Array[DuelEdge] = []
## Quanto si muovono i bordi (0 = fermi del tutto): quando succede qualcosa vanno
## a piena forza, poi in stir_seconds calmano fino a edge_rest. A scatti,
## edge_fps volte al secondo, come un disegno animato.
@export_range(0.0, 2.0, 0.05) var edge_motion: float = 1.0
@export_range(0.0, 1.0, 0.05) var edge_rest: float = 0.3
@export var stir_seconds: float = 0.7
@export var edge_fps: float = 12.0
## La coda dai piedi del mostro alla carta: quanto è larga dove arriva, quanto va
## avanti mentre sale (parte della strada), e fin dove può partire in basso.
@export var tail_width: float = 74.0
@export_range(0.0, 1.0, 0.05) var tail_bend: float = 0.4
@export var tail_lowest: float = 1010.0
## Il ventaglio scatta fuori dai piedi: di quanto passa il segno prima di
## fermarsi (0 = niente), quando partono le voci e quanto dopo l'altra ognuna
## (parti dell'apertura). In quanto rientra quello di prima.
@export_range(0.0, 3.0, 0.1) var fan_snap: float = 1.2
@export_range(0.0, 0.9, 0.05) var fan_wait: float = 0.2
@export_range(0.0, 0.3, 0.01) var fan_stagger: float = 0.07
@export var fan_fold_seconds: float = 0.13
## Le caselle: quanto trema chi perde vita (pixel), per quanto, e quante volte al
## secondo; in quanto si alza quella di chi agisce, e di quanto passa il segno.
@export var shake_pixels: float = 13.0
@export var shake_seconds: float = 0.4
@export var shake_beat: float = 13.0
@export var lift_seconds: float = 0.24
@export_range(0.0, 3.0, 0.1) var lift_snap: float = 2.0
## Il colpo della barra del Focus quando si riempie: quanto cresce (pixel) e dura.
@export var focus_kick: float = 9.0
@export var focus_kick_seconds: float = 0.5
## L'All-Out pronto: quanti battiti al secondo, e di quanto si allarga (pixel).
@export var all_out_beat: float = 1.1
@export var all_out_swell: float = 9.0

@export_group("Nome da vicino")
@export var name_at: Vector2 = Vector2(56.0, 728.0)
@export var name_width: float = 400.0
@export var name_turn: float = -3.0

@export_group("Squadra")
@export var squad_corner: Vector2 = Vector2(44.0, 948.0)
@export var cell_size: Vector2 = Vector2(226.0, 76.0)
@export var cell_gap: float = 14.0
## La riserva, sotto le caselle: dove comincia, quanto è larga la scritta, un riquadro.
@export var bench_corner: Vector2 = Vector2(48.0, 1036.0)
@export var bench_title: float = 92.0
@export var bench_chip: Vector2 = Vector2(208.0, 33.0)
@export var bench_gap: float = 14.0
## Di quanto si alza la casella di chi agisce, o di chi è preso di mira.
@export var cell_lift: float = 12.0
## Quanto in fretta lampeggia la vita che si perderebbe (radianti al secondo).
@export var loss_blink: float = 7.0
## Il ritratto del domatore quando non si sa la sua classe (se no è quello di ClassData).
@export var tamer_face: Texture2D
## La parte del disegno del domatore che si vede nella sua casella.
@export var tamer_face_region: Rect2 = Rect2(0.0, 0.0, 256.0, 256.0)

@export_group("In basso a destra")
@export var focus_bar: Rect2 = Rect2(1286.0, 978.0, 290.0, 20.0)
@export var all_out_plate: Rect2 = Rect2(1620.0, 950.0, 258.0, 56.0)
## Il punto a destra della riga dei tasti, e quello dei tasti di parata e schivata.
@export var help_corner: Vector2 = Vector2(1886.0, 1058.0)
@export var guard_corner: Vector2 = Vector2(1880.0, 890.0)

@export_group("Nel mirino")
## L'occhio sopra chi il boss colpirà: largo tanti pixel, tanto sopra la testa,
## quanti battiti al secondo (e quando rischia grosso), sotto che vita rischia.
@export var eye_width: float = 74.0
## L'occhio nella sua casella, quando chi è nel mirino non si vede.
@export var eye_cell_width: float = 52.0
@export var eye_above: float = 34.0
@export var eye_beat: float = 0.7
@export var eye_beat_danger: float = 1.8
@export_range(0.0, 1.0, 0.05) var eye_danger_life: float = 0.35

@export_group("Turno")
@export var banner_at: Vector2 = Vector2(52.0, 66.0)

@export_group("Allarme (docs/PIANO_ALLARME.md)")
## Quanto trema e si agita tutto (0 = rosso ma fermo).
@export_range(0.0, 2.0, 0.05) var alarm_force: float = 1.0
## Quanto diventa rossa la scena.
@export_range(0.0, 1.0, 0.05) var alarm_veil: float = 0.65
## I colori della scena, dal buio alla luce: rosso scuro, e nero per l'attacco speciale.
@export var alarm_red: PackedColorArray = PackedColorArray([Color(0.07, 0.0, 0.03), Color(0.62, 0.06, 0.16), Color(1.0, 0.62, 0.6)])
@export var alarm_black: PackedColorArray = PackedColorArray([Color(0.004, 0.002, 0.012), Color(0.1, 0.085, 0.15), Color(0.8, 0.74, 0.86)])
@export_range(0.0, 1.0, 0.05) var alarm_black_veil: float = 0.9
## Lo stesso, quando si guarda da dentro la gola (attacco speciale con captures): di meno, se no i denti non si vedono.
@export_range(0.0, 1.0, 0.05) var alarm_throat_veil: float = 0.35
## In quanto entrano titolo, denti e colore.
@export var alarm_in_seconds: float = 0.14
## La scossa quando comincia; poi il cuore: ogni quanto batte, quanto dopo arriva
## il secondo colpo, quanto in fretta si spegne ognuno.
@export var alarm_jolt_seconds: float = 0.5
@export var alarm_beat_seconds: float = 1.15
@export var alarm_beat_gap: float = 0.24
@export var alarm_beat_fade: float = 9.0
@export var alarm_tremble_fps: float = 30.0
## Di quanti pixel si spostano al massimo il menu e i titoli.
@export var alarm_menu_shake: float = 3.0
@export var alarm_title_shake: float = 9.0
## Il titolo: dove comincia, di quanto pende, quanto sono grandi il nome del boss
## e "ATTACCA!", e tutt'e due sulla stessa riga dal secondo attacco del turno.
@export var alarm_at: Vector2 = Vector2(56.0, 86.0)
@export var alarm_turn: float = -4.0
@export var alarm_name_size: int = 64
@export var alarm_name_wide: float = 400.0
@export var alarm_title_size: int = 132
@export var alarm_short_size: int = 58
## Il nome dell'attacco speciale, su due righe: quanto è grande e quanto può essere largo.
@export var alarm_special_size: int = 108
@export var alarm_special_wide: float = 560.0
## "CHI LO FERMA?": quanto è grande e quanto sta sopra il menu.
@export var alarm_call_size: int = 50
@export var alarm_call_gap: float = 24.0
## Di quanto salgono i tasti in basso, per non finire sui denti.
@export var alarm_keys_lift: float = 34.0
## Il riquadro di chi è nel mirino: grandezza, quanto sta sotto al titolo, quanto
## pende, quanto è di sbieco il taglio a destra, quanto è grande il muso (in altezze
## del riquadro), i numeri, di quanti pixel trema, e il salto del numero che cambia.
@export var prey_size: Vector2 = Vector2(560.0, 236.0)
@export var prey_gap: float = 32.0
@export var prey_turn: float = -2.5
@export var prey_cut: float = 46.0
@export var prey_face: float = 2.0
@export var prey_number_size: int = 104
@export var prey_shiver: float = 6.0
@export var prey_pop_seconds: float = 0.2
## Dove ha la testa il domatore nel suo disegno (tamer_face, 0-1).
@export var prey_tamer_eyes: Vector2 = Vector2(0.56, 0.4)
## I denti: quanto sporgono, quanto sono larghi, il filo rosso; il morso con cui
## se ne vanno.
@export var teeth_height: float = 34.0
@export var teeth_width: float = 64.0
@export var teeth_line: float = 7.0
@export var teeth_bite: float = 130.0
@export var teeth_bite_seconds: float = 0.26

@export_group("Tempi")
@export var open_seconds: float = 0.18
@export var fan_open_seconds: float = 0.3
@export var cursor_seconds: float = 0.09
@export var band_height: float = 84.0
@export var band_seconds: float = 0.22
## Effetti che partono da soli: per quanti secondi i loro numeri nascono in
## fila, e quanto passa fra uno e l'altro (come lone_step della scena).
@export var lone_window: float = 0.3
@export var lone_step: float = 0.08
## Le scritte volanti: quanto in fretta vanno dietro a chi le ha fatte nascere
## quando la camera si sposta, e quanto si scostano dagli occhi del boss vicino.
@export var popup_follow: float = 14.0
@export var popup_beside: float = 1.3
## Quanto può arrivare a destra una scritta larga, da dove nasce (parte dello schermo).
@export var popup_reach: float = 0.045
## Una scritta con tante cose insieme (i frutti) si rimpicciolisce per stare in questa parte dello schermo.
@export var popup_wide: float = 0.33
## In quanti secondi la vita persa dal boss, rimasta chiara, raggiunge la barra.
@export var life_trail_seconds: float = 0.7

## "PARATA!" sull'ultimo colpo di un attacco: quanto è grande.
@export var last_parry_size: int = 104

@export_group("Via durante gli attacchi")
## Mentre un attacco si gioca la schermata se ne va (spento = resta com'era prima): morbida
## quando attacca la squadra, a lame che scattano, con le bande nere, quando ci si difende
## (scelto da Davide il 2026-12-28).
@export var goes_away: bool = true
## In quanti secondi esce un pezzo, in quanti rientra, e quanto aspetta il pezzo dopo.
@export var soft_times: Vector3 = Vector3(0.45, 0.55, 0.0)
@export var blade_times: Vector3 = Vector3(0.17, 0.3, 0.035)
## Prima di rientrare aspetta un attimo: se riparte subito un'altra scena resta via.
@export var back_wait: float = 0.12
## Le lame, rientrando, passano un po' oltre il loro posto.
@export var back_snap: float = 1.6
## Fin dove scivolano i pezzi: quelli ai lati e quelli in basso (pixel).
@export var away_side: float = 1080.0
@export var away_down: float = 230.0

@export_group("A tutto schermo (DuelCut)")
## Il lampo: quanto dura e quanto copre.
@export var flash_seconds: float = 0.16
@export_range(0.0, 1.0, 0.05) var flash_alpha: float = 0.55
## Il titolo grande: dove comincia e quanto è largo (parti dello schermo),
## quanto è alto e quanto sono grandi le lettere (pixel), in quanto entra, e
## quanti pixel al secondo scivola mentre resta.
@export var title_at: Vector2 = Vector2(0.04, 0.6)
@export var title_width: float = 0.54
@export var title_height: float = 190.0
@export var title_size: int = 118
@export var title_in_seconds: float = 0.2
@export var title_drift: float = 26.0
## Il taglio coi musi dei mostri: quanto scurisce il resto, quanto è alto, dov'è
## il suo centro e quanto pende (parti dell'altezza dello schermo); in quanto si
## apre, si chiude, e quanto aspetta uno spicchio dopo l'altro.
@export_range(0.0, 1.0, 0.05) var cut_dark: float = 0.6
@export var cut_height: float = 0.5
@export var cut_at: float = 0.46
@export var cut_slope: float = 0.16
@export var cut_in_seconds: float = 0.16
@export var cut_out_seconds: float = 0.12
@export var cut_stagger: float = 0.06
## Il muso: quanto è grande il disegno (volte l'altezza della fascia), dove
## stanno gli occhi (parte della larghezza), quanti pixel al secondo scivola.
@export var cut_face: float = 2.1
@export var cut_face_at: float = 0.66
@export var cut_drift: float = 60.0
## Le righe di velocità e la grandezza del titolo.
@export var cut_lines: int = 26
@export var cut_title_size: int = 150


## Il bordo di un elemento (null = il domatore, o chi non ne ha uno suo).
func edge_of(type: TypeData) -> DuelEdge:
	var plain: DuelEdge = null
	for edge: DuelEdge in edges:
		if edge.type == type:
			return edge
		if edge.type == null:
			plain = edge
	return plain
