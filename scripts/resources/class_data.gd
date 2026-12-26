class_name ClassData
extends Resource
## Una classe del domatore: decide come si carica l'All-Out, dà un bonus
## durante la run e cambia l'All-Out. Un file .tres per classe in data/classes/.
## Ogni classe usa solo i numeri del suo gruppo.

## Quale insieme di regole segue.
enum Kind { SPECIALIST, STRATEGIST, HUNTER }

@export var display_name: String = ""
@export var kind: Kind = Kind.SPECIALIST
## Le tre righe che si leggono nella schermata di scelta.
@export var charge_text: String = ""
@export var bonus_text: String = ""
@export var all_out_text: String = ""

@export_group("Squadra")
## Quanti mostri porta in campo (docs/PIANO_RISERVA.md). 0 = quanti ne dice il
## roster (squad_size).
@export var field_monsters: int = 0
## Per quanto si moltiplica il danno di ogni suo mostro, attacchi base e mosse
## (1 = come sempre): pochi mostri fanno più danno l'uno, tanti meno.
@export var monster_damage_multiplier: float = 1.0
## Quanti mostri può tenere in riserva, oltre a quelli in campo.
@export var reserve_monsters: int = 0

@export_group("Duello col boss")
## L'ordine che solo questa classe può dare (docs/PIANO_ORDINI_DOMATORE.md).
@export var duel_order: DuelOrderData

@export_group("Specialista")
## Danno in più della prima mossa di chi ha saltato la raffica prima, o entra
## dalla riserva (0.4 = +40%). Uno solo per raffica.
@export var return_damage_bonus: float = 0.0
## Quante mosse deve avere una raffica perché chi ne resta fuori l'abbia "saltata".
@export var return_min_moves: int = 2
## Carica data dalle tecniche dello stesso elemento in fila: la prima vale il
## primo numero, la seconda il secondo, e così via; oltre l'ultimo resta
## l'ultimo. Un elemento diverso fa ripartire la serie dal primo.
@export var series_charge: PackedFloat32Array = PackedFloat32Array()
## Danno in più delle tecniche per ogni passo della serie (0.05 = +5%).
@export var series_damage_bonus_per_step: float = 0.0

@export_group("Stratega")
## Danno in più dell'ultima mossa della raffica per ogni altro mostro che ha
## lanciato prima (0.15 = +15% ciascuno).
@export var burst_partner_bonus: float = 0.0
## Carica per ogni tecnica di un mostro diverso da quello della precedente.
@export var charge_per_different_monster: float = 0.0
## Carica in più quando tutti i mostri della squadra lanciano una tecnica
## entro tanti secondi di gioco.
@export var all_monsters_bonus_charge: float = 0.0
@export var all_monsters_window_seconds: float = 0.0
## Danno in più dell'ultima tecnica di una raffica in cui lanciano tutti i mostri.
@export var burst_last_damage_bonus: float = 0.0

@export_group("Cacciatore")
## Danno in più dei colpi dei mostri su chi è a terra (0.5 = +50%); l'All-Out no.
@export var downed_damage_bonus: float = 0.0
## Carica per ogni nemico mandato a terra.
@export var charge_per_knockdown: float = 0.0
## Carica per ogni élite mandato a terra (invece di quella sopra).
@export var charge_per_elite_knockdown: float = 0.0
## Per quanti secondi di gioco i nemici restano a terra (0 = la regola normale).
@export var knockdown_seconds: float = 0.0
## L'All-Out elimina i nemici a terra con meno di questa quota di HP (0.3 = 30%).
@export var execute_hp_fraction: float = 0.0
