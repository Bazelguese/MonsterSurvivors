class_name BossRuleData
extends Resource
## La regola di un boss nel duello, una sola a testa (docs/PIANO_BOSS_SORTEGGIO.md, sezione
## 2). Un file .tres per regola in data/bosses/rules/; i conti li fa DuelBossRule.

enum Kind {
	## Prende una carica a ogni giro; a count, il suo attacco colpisce tutti i mostri: chi non
	## è il bersaglio ne prende amount parti. A terra si scarica.
	CHARGE,
	## Dopo l'attacco speciale resta piantato: il giro dopo fa count attacchi in meno.
	STUCK,
	## A inizio giro chiede un elemento della squadra: se la prima mossa è di quello, count
	## colpi di Squilibrio.
	RIDDLE,
	## Un giro ogni count (tutti, sotto metà vita) il suo primo attacco normale arriva al buio: non si sa
	## chi punta, e si sceglie anche chi coprire.
	DARK,
}

@export var kind: Kind = Kind.CHARGE
@export var display_name: String = ""
## Cosa fa, in una frase: si legge sulla mappa della brughiera.
@export_multiline var text: String = ""
## Resta piantato: la scritta quando comincia.
@export var notice: String = "RESTA PIANTATO!"
## Resta piantato, nei foglietti del boss: cosa farà dopo lo speciale, e cosa sta facendo.
@export var stays: String = "resta piantato"
@export var staying: String = "PIANTATO"
@export var count: int = 0
@export var amount: float = 0.0

@export_group("Il buio")
## Per quanti secondi guarda ognuno prima che si spenga la luna, e per quanti chi sta puntando. low = sotto metà vita.
@export var glances: Vector2 = Vector2(0.5, 0.9)
@export var glances_low: Vector2 = Vector2(0.38, 0.64)
