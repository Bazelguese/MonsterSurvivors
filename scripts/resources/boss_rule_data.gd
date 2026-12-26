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
}

@export var kind: Kind = Kind.CHARGE
@export var display_name: String = ""
## Cosa fa, in una frase: si legge sulla mappa della brughiera.
@export_multiline var text: String = ""
@export var count: int = 0
@export var amount: float = 0.0
