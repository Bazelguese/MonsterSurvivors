class_name ElectricUiStyle
extends Resource
## La veste "Elettrico" dell'interfaccia (scelta da Davide il 2026-12-19):
## riquadri inclinati del colore dell'elemento con la luce attorno ai bordi,
## foglietti bianchi per le descrizioni, scritte in corsivo veloce con l'alone,
## stelle a quattro punte. I valori veri sono in data/config/electric_ui.tres;
## li usa ElectricUi (scripts/ui/electric_ui.gd).

@export_group("Caratteri")
## Titoli e nomi grandi (in corsivo finto, col peso sotto).
@export_file("*.ttf") var title_font: String = ""
@export_range(100, 900, 50) var title_weight: int = 700
## Nomi nei riquadri (stesso carattere, peso più leggero).
@export_range(100, 900, 50) var body_weight: int = 600
## Scritte piccole (descrizioni, stati, numeri): dritte e leggibili.
@export_file("*.ttf") var small_font: String = ""
## Quanto si inclinano in avanti le lettere dei titoli (0 = dritte).
@export_range(0.0, 0.5, 0.01) var italic_slant: float = 0.0

@export_group("Colori")
## Bianco delle scritte e dei foglietti.
@export var white: Color = Color.WHITE
## Nero delle scritte sopra i colori chiari.
@export var black: Color = Color.BLACK
## Colore usato al posto di un elemento senza colore (il metallo, grigio).
@export var steel: Color = Color.WHITE
## Saturazione minima dei colori degli elementi (più alta = più accesi).
@export_range(0.0, 1.0, 0.01) var min_saturation: float = 0.0
## Sopra questa luminosità del fondo le scritte diventano nere.
@export_range(0.0, 1.0, 0.01) var dark_ink_above: float = 0.62
## I riquadri non scelti: quanta saturazione tengono e quanto sono luminosi.
@export_range(0.0, 1.0, 0.01) var dim_saturation: float = 0.0
@export_range(0.0, 1.0, 0.01) var dim_value: float = 0.0

@export_group("Riquadri")
## Inclinazione dei riquadri: quota dell'altezza, fino a un massimo in pixel.
@export_range(0.0, 1.0, 0.01) var skew_share: float = 0.0
@export var skew_max: float = 0.0
## La luce attorno ai bordi: due aloni (larghezza in pixel e opacità).
@export var glow_wide: float = 0.0
@export_range(0.0, 1.0, 0.01) var glow_wide_alpha: float = 0.0
@export var glow_near: float = 0.0
@export_range(0.0, 1.0, 0.01) var glow_near_alpha: float = 0.0
## Quanto schiarisce la parte alta di un riquadro e scurisce la bassa.
@export_range(0.0, 1.0, 0.01) var top_light: float = 0.0
@export_range(0.0, 1.0, 0.01) var bottom_shade: float = 0.0
## Il filo colorato a sinistra dei foglietti (pixel).
@export var note_edge: float = 0.0

@export_group("Linee e stelle")
## Le linee che brillano: quanto sono larghi i due aloni rispetto alla linea.
@export var line_glow_wide: float = 0.0
@export var line_glow_near: float = 0.0
## Quanto schiarisce il filo centrale di una linea.
@export_range(0.0, 1.0, 0.01) var line_core_light: float = 0.0
## Stella: lunghezza delle punte e larghezza della vita, rispetto al raggio.
@export var star_point: float = 0.0
@export var star_waist: float = 0.0
## Le scritte grandi: alone largo e alone vicino (quota della grandezza).
@export_range(0.0, 1.0, 0.01) var text_glow_wide: float = 0.0
@export_range(0.0, 1.0, 0.01) var text_glow_near: float = 0.0
