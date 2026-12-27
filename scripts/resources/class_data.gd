class_name ClassData
extends Resource
## Una classe del domatore: decide come si carica l'All-Out, dà un bonus
## durante la run e può cambiare l'All-Out. Un file .tres per classe in data/classes/.
## Ogni classe usa solo i numeri del suo gruppo.

## Quale insieme di regole segue.
enum Kind { SPECIALIST, STRATEGIST, HUNTER }

@export var display_name: String = ""
@export var kind: Kind = Kind.SPECIALIST
## Le righe che si leggono nella schermata di scelta (con duel_text).
@export var charge_text: String = ""
@export var bonus_text: String = ""
@export var all_out_text: String = ""

@export_group("Il domatore in 3D")
## La testa del domatore di questa classe (art/tamer/, da tools/tamer_model.py):
## stesso corpo e stessi movimenti per tutte.
@export var tamer_model: PackedScene
@export var tamer_cloth: Texture2D
## Il suo ritratto, nella schermata del duello.
@export var tamer_face: Texture2D
## Gli stessi abiti divisi in pezzi, da mescolare con quelli del guardaroba (TamerLook), e il colore della
## sciarpa quando la testa non è più quella della classe.
@export var tamer_set: TamerSetData
@export var tamer_scarf: Texture2D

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
## Cosa sa fare nel duello, per la schermata di scelta (docs/PIANO_CLASSI.md, 3).
@export var duel_text: String = ""
## Danno in più di mosse e attacchi base col boss a terra (0.5 = +50%).
@export var duel_downed_bonus: float = 0.0
## Danno in più di chi nel round prima è rimasto fermo. Uno solo per round.
@export var duel_return_bonus: float = 0.0
## Danno in più di una chiusura aperta, per ogni altro compagno che ha preparato.
@export var duel_partner_bonus: float = 0.0

@export_group("Specialista")
## Danno in più della prima mossa di chi ha saltato la raffica prima, o entra
## dalla riserva (0.4 = +40%). Uno solo per raffica.
@export var return_damage_bonus: float = 0.0
## Quante mosse deve avere una raffica perché chi ne resta fuori l'abbia "saltata".
@export var return_min_moves: int = 2

@export_group("Stratega")
## Danno in più dell'ultima mossa della raffica per ogni altro mostro che ha
## lanciato prima (0.15 = +15% ciascuno).
@export var burst_partner_bonus: float = 0.0
## Carica per ogni tecnica di un mostro diverso da quello della precedente.
@export var charge_per_different_monster: float = 0.0
## Carica in più quando tanti mostri diversi (different_monsters_count) lanciano
## una tecnica entro tanti secondi di gioco.
@export var different_monsters_charge: float = 0.0
@export var different_monsters_count: int = 3
@export var different_monsters_window_seconds: float = 0.0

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


## Come si legge un danno in più: "+40%".
static func percent(bonus: float) -> String:
	return "+%d%%" % roundi(bonus * 100.0)


## L'avviso di chi rientra, uguale dappertutto.
static func return_text(bonus: float) -> String:
	return "RIENTRA " + percent(bonus)
