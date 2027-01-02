class_name SeekerFighterConfig
extends Resource
## Come combatte il Cercatore (SeekerFighter): quello che ha solo lui, oltre ai numeri di BossModelConfig. I tempi dei
## colpi li sa già il suo corpo (data/config/seeker_model.tres). Un file: data/config/seeker_fighter_own.tres.
## Dove ci sono due numeri: con la testa dentro, con la testa fuori.

## Con che movimento fa ogni colpo di BossModel (slam, sweep, snap...).
@export var moves: Dictionary[String, StringName] = {}
## Chi è in agguato ha già il colpo carico: da che secondo di ogni movimento riparte.
@export var loaded_at: Dictionary[StringName, float] = {}
## Il punto che va sul bersaglio sta fra questi due ossi; con la testa, tanto più avanti del suo osso (a grandezza 1).
@export var palm_bones: PackedStringArray = PackedStringArray(["handL", "middleTipL"])
@export var face_ahead: float = 0.35
## Una testata dopo l'altra: se la prossima arriva entro tanto, la testa risale solo fin dov'era tanti secondi prima di toccare.
@export var again_within: float = 0.6
@export var again_seconds: float = 0.2
## Colpito di nuovo mentre barcolla: a che secondo di quel movimento torna, e in quanto.
@export var hit_again_at: float = 0.2
@export var hit_again_seconds: float = 0.16
## Con la testa fuori, il collo passa da un movimento all'altro in tanti secondi (da x a y), e la testa arriva dopo la base
## (in parte di quel tempo).
@export var neck_seconds: Vector2 = Vector2(0.26, 0.45)
@export var neck_lag: float = 0.3
## Va addosso al bersaglio a passi: in quanto al massimo, quanto prima del colpo è già piantato, e fin dove (unità).
@export var leap_seconds: float = 1.0
@export var plant_seconds: float = 0.12
@export var leap_most: float = 10.0
## Dopo il colpo torna al suo posto a passi: in quanto. E in quanto si gira e si rimette a posto quando non attacca.
@export var home_seconds: float = 1.3
@export var settle_seconds: float = 0.6
@export var turn_degrees: float = 50.0
## La spazzata che prende tutti: almeno a tanto da ognuno (unità), e da che secondo a che secondo può toccare qualcuno.
@export var row_room: float = 2.8
@export var row_span_inside: Vector2 = Vector2(1.1, 1.85)
@export var row_span_outside: Vector2 = Vector2(1.36, 1.86)
@export var steps: StepsConfig
## Chi prende e si mette dentro: quanto posto c'è nella pancia (unità: chi è più grande rimpicciolisce entrando), e a che
## distanza dalla pancia, in unità del modello, comincia e finisce di rimpicciolire.
@export var gut_room: float = 1.15
@export var gut_near: Vector2 = Vector2(0.45, 1.15)
## Dall'osso di chi è preso al suo mezzo, in unità del modello: in mano, nella pancia.
@export var prey_half: Vector2 = Vector2(0.4, 0.22)
## Per passare dalla bocca si strizza: larghezza e altezza quando è più piccolo.
@export var mouth_squeeze: Vector2 = Vector2(0.4, 0.7)
## Per quanto tiene gli occhi su chi ha appena scelto.
@export var point_seconds: float = 1.2
## Gli occhi nella pancia che contano per l'inquadratura: sinistro e destro.
@export var belly_eyes: PackedStringArray = PackedStringArray(["beast2", "beast1"])
## Quanto si accende la pancia mentre si carica.
@export var ember_glow: float = 0.7
## Tornato a cercare: tante volte più in fretta di quando aspetta.
@export var search_pace: float = 1.5
## Quanto si aspetta ancora, rimessa dentro la testa (secondi).
@export var search_wait: float = 0.4
## Vinto con la testa ancora dentro: prima la tira fuori, tante volte più in fretta.
@export var hasty: float = 1.7
