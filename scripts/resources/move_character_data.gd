class_name MoveCharacterData
extends Resource
## Il carattere di una mossa nei colpi legati (progetto del 2026-12-22, parte
## 2): cosa fa quando la mossa è nel posto giusto della coda. Un file per
## carattere in data/characters/; ogni mossa ha il suo (TechniqueData.character).

## Le chiavi: il codice riconosce il carattere da qui, non dal nome.
enum Id { NONE, OPENER, ANCHOR, HELPER, PIVOT, SNOWBALL, SAP, FUSE, CLOSER, BLASTER, HARVEST, HOOK, DOMINO }
## Quando vale, nella coda. NOT_LAST: se ne ha una dopo. MIDDLE: né prima né ultima.
enum When { ALWAYS, FIRST, NOT_LAST, MIDDLE, NOT_FIRST, LAST }

@export var id: Id = Id.NONE
@export var when: When = When.ALWAYS
@export var display_name: String = ""
## Quando vale, a parole ("se è la prima").
@export var when_text: String = ""
## Cosa fa, a parole.
@export var text: String = ""
