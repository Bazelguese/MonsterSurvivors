class_name BossAttackData
extends Resource
## Un attacco del boss nel duello: una serie di colpi sul domatore, ognuno da
## schivare o parare a tempo. Un file .tres per attacco in data/bosses/attacks/.

@export var display_name: String = ""
## Solo per colore e suono: il domatore non ha debolezze.
@export var type: TypeData
## Danno di ogni colpo che va a segno.
@export var damage_per_hit: float = 0.0
## Il ritmo: per ogni colpo, i secondi (veri) dall'inizio dell'attacco (il
## primo) o dal colpo prima (gli altri) al momento in cui colpisce.
@export var hit_delays: PackedFloat32Array = PackedFloat32Array()
## Quanto ci mette l'anello a stringersi sul domatore: compare così tanti
## secondi prima del colpo.
@export var ring_seconds: float = 0.0
