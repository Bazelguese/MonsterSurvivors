class_name LakeShot
extends Resource
## Un'inquadratura del lago delle domande: come ci arriva la camera da quella prima (senza mai staccare,
## LakeCamera), da dove a dove si sposta piano mentre aspetta chi risponde, cosa fa il lago intanto, e dove
## stanno le scritte perché non coprano chi si vede.

@export var eye_from: Vector3 = Vector3(0.0, 1.0, 6.0)
@export var eye_to: Vector3 = Vector3(0.0, 1.0, 5.0)
@export var look_from: Vector3 = Vector3(0.0, 1.0, 0.0)
@export var look_to: Vector3 = Vector3(0.0, 1.0, 0.0)
@export_range(10.0, 90.0, 0.5, "degrees") var fov_from: float = 40.0
@export_range(10.0, 90.0, 0.5, "degrees") var fov_to: float = 40.0
## In quanto tempo fa quasi due terzi della strada.
@export var seconds: float = 6.0
## Inclinata di quanto (180 = sottosopra: il riflesso sembra dritto).
@export var roll: float = 0.0
## Quanto si guarda e basta, prima che arrivino le parole: conta da quando si parte per arrivarci.
@export var words_after: float = 0.6
@export_group("Il viaggio")
## Quanto aspetta prima di partire, e quanto ci mette.
@export var wait: float = 0.0
@export var travel: float = 4.0
## Da che parte gira attorno al domatore: 0 = la più corta, 1 = in senso antiorario visto dall'alto, -1 = l'altro.
@export_range(-1, 1) var side: int = 0
## A metà strada: quanto più in alto (o in basso), quante volte più lontano, quante volte più larga, quanti
## gradi inclinata, e cosa guarda (e quanto, 0-1).
@export var rise: float = 0.0
@export_range(0.3, 3.0) var apart: float = 1.0
@export_range(0.5, 2.0) var widen: float = 1.0
@export var lean: float = 0.0
@export var watch: Vector3 = Vector3.ZERO
@export_range(0.0, 1.0) var watch_share: float = 0.0
@export_group("Il lago")
@export var wind: float = 1.0
@export var light: float = 1.0
## Il temporale lontano, la paura (luna rossa e occhi sull'altra riva), le luci che salgono dall'acqua.
@export_range(0.0, 1.0) var storm: float = 0.0
@export_range(0.0, 1.0) var fear: float = 0.0
@export_range(0.0, 1.0) var lights: float = 0.0
## Quanto l'acqua è uno specchio pulito, e se nel riflesso c'è chi non dovrebbe esserci.
@export_range(0.0, 1.0) var clear: float = 0.0
@export var shows_lost: bool = false
@export_group("Il suono")
## La musica che c'è sotto (vuoto = solo il lago) e quanto più piano (dB).
@export var bed: SoundData
@export var bed_db: float = 0.0
## Le note d'arpa che arrivano con la domanda, e quelle della risposta (MIDI, 62 = Re).
@export var notes: PackedInt32Array = PackedInt32Array()
@export var reply_notes: PackedInt32Array = PackedInt32Array()
@export_group("Scritte")
## Il centro della frase (la prima riga) e quanto può essere larga.
@export var text_at: Vector2 = Vector2(960.0, 800.0)
@export var text_width: float = 900.0
## Il centro della riga delle risposte, e quanto stanno larghe al più.
@export var answers_at: Vector2 = Vector2(960.0, 1032.0)
@export var answers_width: float = 1780.0
