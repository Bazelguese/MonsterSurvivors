class_name MusicTrackData
extends Resource
## Una musica della partita, a strati (deciso da Davide il 2026-12-04): gli
## strati suonano tutti insieme a tempo e il sistema Suoni li accende uno alla
## volta mentre la partita va avanti. La scrive tools/music_run.py.

## Il nome, per le prove e il video.
@export var caption: String = ""
## Gli strati in ordine di crescita (pulsazione, batteria, accordi,
## controcanto, melodia). Tutti lunghi uguali e che si ripetono.
@export var layers: Array[AudioStream] = []
## Lo strato dell'élite: si sente solo con un élite in campo.
@export var elite_layer: AudioStream
## Quale strato tace mentre suona quello dell'élite (la melodia: il tema
## dell'élite prende il suo posto). -1 = nessuno.
@export var elite_replaces: int = -1
## Battiti al minuto e battiti per battuta: gli strati entrano ed escono
## sempre all'inizio di una battuta.
@export var bpm: float = 120.0
@export var beats_per_bar: int = 4
## Volume di tutta la musica (dB).
@export_range(-40.0, 12.0, 0.5) var volume_db: float = 0.0
## Il colpo quando un élite viene annunciato e quello quando è sconfitto.
@export var elite_announce: SoundData
@export var elite_victory: SoundData
