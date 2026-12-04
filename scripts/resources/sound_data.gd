class_name SoundData
extends Resource
## Un suono del gioco: quale file suonare e come. I file WAV li fa il forno
## dei suoni (tools/sfx_bake.py) in audio/sfx/; questi dati li legge il
## sistema Suoni (scripts/systems/sounds.gd). Un file per suono in data/sounds/.

## Il canale su cui suona. Mondo: si ovatta in Focus. Interfaccia: resta
## limpida. Musica: la musica di sottofondo.
enum Channel { WORLD, UI, MUSIC }

## Il nome per le persone (pulsanti della prova, scritte nei video).
@export var caption: String = ""
## Il file da suonare. Vuoto: il suono tace.
@export var stream: AudioStream
@export var channel: Channel = Channel.UI
## Volume in decibel (0 = com'è nel file, -6 = circa la metà).
@export_range(-40.0, 12.0, 0.5) var volume_db: float = 0.0
## Quanto può cambiare il tono a caso a ogni volta (0,05 = più o meno 5%),
## così un suono ripetuto non stanca.
@export_range(0.0, 0.5, 0.01) var pitch_random: float = 0.0
## Quante copie di questo suono possono suonare insieme; quelle in più si saltano.
@export_range(1, 32) var max_voices: int = 1
## Secondi veri minimi fra due partenze di questo suono (0 = nessun limite).
@export_range(0.0, 2.0, 0.01) var min_interval: float = 0.0
