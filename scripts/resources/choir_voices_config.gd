class_name ChoirVoicesConfig
extends Resource
## Quello che il Coro manda addosso da lontano (ChoirVoices): l'eco delle sue facce, i fili degli sguardi, la
## ventata. Un file: data/config/choir_voices.tres. "Parte della strada" va da 0 (parte) a 1 (colpisce).

@export var echo_shader: Shader
@export var breath_shader: Shader

@export_group("L'eco delle facce (Canone, La tua voce)")
## Quante facce si staccano a ogni colpo di fila: dal corpo, e dalla bocca del volto grande.
@export var singers: PackedInt32Array = PackedInt32Array([4, 5, 6])
@export var singers_face: PackedInt32Array = PackedInt32Array([4, 6, 8])
## Quanto è grande un'eco quando parte e quando arriva, volte la maschera (dalla bocca grande parte più piccola).
@export var echo_size: Vector2 = Vector2(1.0, 1.5)
@export var echo_size_face: Vector2 = Vector2(0.5, 1.5)
## Di quanto si stacca in avanti dalla sua maschera prima di partire (volte la sua misura).
@export var echo_free: float = 0.45
## In volo una va dritta sul bersaglio e le altre le stanno in cerchio, senza toccarsi: quanto spazio fra una e l'altra (volte la loro misura).
@export var echo_room: float = 1.15
## Dietro a ognuna quante copie più deboli, e a che distanza (parte della strada nel tempo).
@export var trail: int = 2
@export var trail_gap: float = 0.09
@export var trail_fade: float = 0.5
## Quanto è fitta (il resto è retino), da quando a quando si stacca, e di quanto la pelle le resta indietro.
@export var echo_dense: float = 0.8
@export var echo_opens: Vector2 = Vector2(0.12, 0.45)
@export var smear: float = 1.15
## Quanto si volta verso chi guarda mentre vola: di profilo non si vedrebbe che è una faccia.
@export_range(0.0, 1.0, 0.05) var echo_shows: float = 0.3
## Di che colore è: tanto dell'elemento, il resto osso.
@export var echo_color: Color = Color(0.86, 0.84, 0.78)
@export_range(0.0, 1.0, 0.05) var echo_tint: float = 0.45
## Arrivata ti passa attraverso: per quanto, quanto lontano, e quanto cresce mentre svanisce. Se qualcosa la
## ferma si disfa lì.
@export var past_seconds: float = 0.24
@export var past_reach: float = 1.8
@export var past_grows: float = 1.5

@export_group("La tua voce")
## Una sola, quella in ritardo, con dietro le sue copie.
@export var own_size: Vector2 = Vector2(1.0, 4.2)
@export var own_trail: int = 5
## Quanto si stacca in avanti e quanto si volta verso chi guarda (come echo_free ed echo_shows).
@export var own_free: float = 0.95
@export_range(0.0, 1.0, 0.05) var own_shows: float = 0.45

@export_group("I fili dello sguardo")
## Nel volto grande: quante facce, oltre ai due occhi, guardano davvero.
@export var gazes_face: int = 22
## Quanto è grosso un filo mentre ti cerca, quando ti hanno tutti addosso, e quelli degli occhi grandi (volte tanto).
@export var thread: Vector2 = Vector2(0.011, 0.045)
@export var thread_big: float = 3.0
@export var thread_color: Color = Color(0.75, 0.03, 0.02)
@export var thread_hot: Color = Color(1.0, 0.22, 0.1)
## Si accendono uno alla volta fino a questa parte della strada; poi, da quest'altra, tutti insieme.
@export var thread_all: float = 0.72
@export var thread_strikes: float = 0.93
## Quanto sono sparsi sul bersaglio, e quanto restano dopo.
@export var thread_spread: float = 0.45
@export var thread_seconds: float = 0.3
## Chi è guardato da tutti diventa pietra: il colore, per quanto, quante schegge.
@export var stone: Color = Color(0.42, 0.37, 0.31)
@export var stone_seconds: float = 0.45
@export var stone_chips: int = 26

@export_group("La ventata (Voltata)")
@export var slivers: int = 190
## Lungo e sottile: le misure di una lama d'aria, e il suo colore; una su tre è polvere.
@export var sliver: Vector2 = Vector2(2.6, 0.075)
@export var air_color: Color = Color(0.75, 0.9, 0.95)
@export var dust_color: Color = Color(0.3, 0.23, 0.3)
## Quanto è larga e alta, e fin dove arriva oltre il bersaglio.
@export var gust_wide: float = 4.8
@export var gust_tall: float = 2.6
@export var gust_beyond: float = 6.0
## Risucchio: da quando a quando (secondi del movimento), e quanto ci mette una lama; poi la ventata.
@export var inhale: Vector2 = Vector2(0.4, 1.12)
@export var inhale_each: float = 0.38
@export var gust: Vector2 = Vector2(0.98, 1.9)
@export var gust_each: float = 0.42

@export_group("Lo speciale in arrivo e l'enigma")
## Finché si carica restano tutte a bocca aperta, senza un suono: quanto, e in quanto.
@export var hush: float = 0.85
@export var hush_seconds: float = 1.1
## La faccia dell'enigma muove le labbra: quanto e quante volte al secondo.
@export var whisper: float = 0.55
@export var whisper_speed: float = 1.7
