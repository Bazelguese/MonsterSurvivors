class_name DuelSetup
extends Resource
## La "fotografia" della squadra che la partita consegna al duello col boss.
## Nel passo D1 è scritta a mano in data/duel/.

@export var fighters: Array[DuelFighter] = []
@export var tamer_hp: int = 0
@export var tamer_max_hp: int = 0
## Il Focus con cui si arriva.
@export var focus: float = 0.0
