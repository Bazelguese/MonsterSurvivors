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

@export_group("Ventaglio")
## Dove sta il centro della sua costa sinistra, rispetto ai piedi di chi ha la parola.
@export var fan_offset: Vector2 = Vector2(190.0, 60.0)
## Lo spazio che può occupare: non va mai sopra (gli occhi del boss) né sotto (la squadra).
@export var fan_room: Rect2 = Rect2(1190.0, 520.0, 700.0, 404.0)
@export var row_size: Vector2 = Vector2(590.0, 38.0)
@export var row_gap: float = 5.0
@export var card_size: Vector2 = Vector2(650.0, 172.0)
## Quanto rientrano la prima e l'ultima striscia, e di quanti gradi gira ognuna.
@export var fan_curve: float = 34.0
@export var fan_turn: float = 0.7
## Dove si crede che stia chi ha la parola se nessuna scena lo dice (0-1 sullo schermo).
@export var front_default: Vector2 = Vector2(0.55, 0.64)

@export_group("Nome ai piedi")
@export var name_offset: Vector2 = Vector2(-300.0, 92.0)
## Quanto resta staccato dal domatore, per non coprirgli le gambe, e dal bordo.
@export var name_from_tamer: float = 90.0
@export var name_margin: float = 44.0
@export var name_width: float = 400.0
@export var name_turn: float = -3.0

@export_group("Squadra")
@export var squad_corner: Vector2 = Vector2(44.0, 948.0)
@export var cell_size: Vector2 = Vector2(226.0, 76.0)
@export var cell_gap: float = 14.0
## Di quanto si alza la casella di chi agisce, o di chi è preso di mira.
@export var cell_lift: float = 12.0
## Quanto in fretta lampeggia la vita che si perderebbe (radianti al secondo).
@export var loss_blink: float = 7.0
@export var tamer_face: Texture2D
## La parte del disegno del domatore che si vede nella sua casella.
@export var tamer_face_region: Rect2 = Rect2(20.0, 0.0, 180.0, 180.0)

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
@export var eye_above: float = 34.0
@export var eye_beat: float = 0.7
@export var eye_beat_danger: float = 1.8
@export_range(0.0, 1.0, 0.05) var eye_danger_life: float = 0.35

@export_group("Turno")
@export var banner_at: Vector2 = Vector2(52.0, 66.0)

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
## In quanti secondi la vita persa dal boss, rimasta chiara, raggiunge la barra.
@export var life_trail_seconds: float = 0.7

## "PARATA!" sull'ultimo colpo di un attacco: quanto è grande.
@export var last_parry_size: int = 104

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
