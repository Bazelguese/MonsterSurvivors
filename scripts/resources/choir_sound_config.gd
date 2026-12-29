class_name ChoirSoundConfig
extends Resource
## Le voci del Coro (ChoirSound): che suono parte in ogni movimento, quanto borbottano, chi canta il Canone.
## Le tabelle le scrive tools/choir_bake.py: si cambiano lì.

@export var cues: Array[ChoirCue] = []
## Quelli che si ripetono: borbottano a bocca chiusa; una faccia sola sussurra l'enigma; strisciano.
@export var murmur: SoundData
@export var whisper: SoundData
@export var drag: SoundData
## Quanto borbottano in ogni movimento (0-1; dove non è detto, 1).
@export var murmurs: Dictionary[StringName, float] = {}
## Le voci del Canone, una per colpo.
@export var songs: Array[SoundData] = []
## Quanto è più grave il volto grande (volte il tono).
@export_range(0.5, 1.0, 0.01) var face_pitch: float = 0.84
## In quanti secondi il borbottio torna, e in quanti tace: tacere è più svelto, perché si senta.
@export var murmur_in: float = 1.4
@export var murmur_out: float = 0.18
@export var whisper_seconds: float = 0.5
## A che velocità strisciando si sente tutto (unità al secondo), e in quanto si adegua.
@export var drag_speed: float = 7.0
@export var drag_seconds: float = 0.25
## Se un movimento comincia da metà (uno stacco), i suoni di più di tanto prima non partono.
@export var stale: float = 0.3
