class_name PrizeGlow
extends RefCounted
## La luce del premio in questo fotogramma: la riempie il regista (PrizeFilm) e la disegna PrizeLight.

var at: Vector2 = Vector2.ZERO
var tint: Color = Color.WHITE
## La colonna: raggio e forza (0-1).
var wide: float = 0.5
var power: float = 0.0
## Chi si vede fatto di luce (null = nessuno), a che stadio; dove sta, quanto è grande, quanto è già comparso, da che
## parte guarda, e di quanto sta davanti al suo posto.
var line: MonsterData
var stage: int = 0
var figure_at: Vector2 = Vector2.ZERO
var figure_size: float = 1.0
var figure_shown: float = 0.0
var looks_right: bool = true
var ahead: float = 0.0
## Le mosse che fa, una dopo l'altra.
var gestures: Array[TechniqueData] = []
## Il posto in più: un cerchio a terra (INF = niente), e quanto è acceso.
var ring: Vector2 = Vector2.INF
var ring_power: float = 0.0
