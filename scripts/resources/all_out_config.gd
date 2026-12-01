class_name AllOutConfig
extends Resource
## Regole dell'All-Out Attack. I valori veri sono in data/config/all_out.tres.

## La carica va da 0 a questo valore.
@export var charge_max: float = 0.0
## Carica data da ogni tecnica lanciata. È una regola provvisoria: quando ci
## saranno le classi del domatore (passo 10 della fase 2) ognuna caricherà a
## modo suo.
@export var charge_per_technique: float = 0.0
## Secondi di gioco in cui la squadra si raccoglie al centro prima del colpo.
@export var gather_seconds: float = 0.0
## Il danno è la somma degli attacchi base dei mostri della squadra, per questo numero.
@export var damage_multiplier: float = 0.0
## Moltiplicatore del danno sui nemici a terra.
@export var downed_multiplier: float = 1.0
## Focus regalato quando la carica arriva al massimo.
@export var focus_on_ready: float = 0.0
## Focus regalato quando l'All-Out colpisce.
@export var focus_on_launch: float = 0.0
