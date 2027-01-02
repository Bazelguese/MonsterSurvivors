class_name BossBodyData
extends Resource
## Il corpo in 3D di un boss, col suo nome e il suo ritratto: chi è, mentre BossData dice quanto è
## forte. Più boss possono avere lo stesso corpo. Un file .tres per corpo in data/bosses/bodies/.

@export var display_name: String = ""
## Il nome in mezzo a una frase ("Il boss è l'ultimo domatore").
@export var name_inside: String = ""
## La scena col suo BossModel, per il duello.
@export var duel_scene: PackedScene
## Quanto è alto, in unità: la misura per inquadrature, anelli e scritte.
@export var height: float = 6.4
## Intero, senza sfondo.
@export var portrait: Texture2D
## Dove sta la testa nel ritratto (in parti: 0-1): la conferma della tana fa vedere solo quella.
@export var portrait_head: Rect2 = Rect2(0.35, 0.0, 0.3, 0.3)
## Quanto si schiaccia, si piega e viene spinto rispetto a uno sprite (0 = mai).
@export_range(0.0, 1.0, 0.05) var give: float = 0.35
## Un colpo nuovo lo piega di nuovo solo se dall'ultimo sono passati tanti secondi.
@export var hit_rest_seconds: float = 0.4

@export_group("I suoi attacchi")
## Quelli che ha solo lui, dopo quelli della creatura che c'è nei numeri.
@export var attacks: Array[BossAttackData] = []
## Una spazzata prende tutti, domatore e mostri: che parte del danno fa a ognuno, con 1, 2, 3... mostri
## in campo all'inizio del duello (oltre l'ultimo vale l'ultimo; vuoto = va solo sul bersaglio).
@export var sweep_shares: PackedFloat32Array = PackedFloat32Array()
## In quanto la sua mano passa dal primo all'ultimo, e quanta strada (unità) la fa già il gesto.
@export var sweep_seconds: float = 0.17
@export var sweep_carry: float = 3.0
## Da dove si guarda mentre si mette come vuole la sua regola ("Torna a cercare"), una dopo l'altra (vuoto = da dove si era).
@export var pin_road: Array[DuelShot] = []
## Dopo metà vita: le inquadrature da cui si guarda la spazzata, contate dal domatore col boss davanti (DuelStage.framed),
## e a che secondo è su ognuna rispetto a quando tocca il primo (vuoto = come le altre).
@export var sweep_torn: Array[DuelShot] = []
@export var sweep_torn_times: PackedFloat32Array = PackedFloat32Array()
## Come incassa chi viene colpito, per ogni gesto (vuoto = come sempre).
@export var victims: Array[DuelReaction] = []
## Le schegge che saltano da terra: quante per un colpo, di che colore.
@export var rubble_count: int = 16
@export var rubble_color: Color = Color(0.3, 0.22, 0.45)
## La presa: quanto si stringe chi è in mano.
@export var squeeze: Vector2 = Vector2(0.8, 1.08)
## Come si guarda chi viene preso, per ogni movimento che ha un viaggio suo (vuoto = grab_times di duel_stage.tres).
@export var grab_views: Array[DuelGrabView] = []
## A che altezza arriva la mano, per ogni gesto (BossAttackData.Gesture).
@export var blow_heights: PackedFloat32Array = PackedFloat32Array()
## Quanto resta giù una mano prima che parta l'altra, in una raffica.
@export var blow_hold: float = 0.06
## Per chi colpisce buttandosi addosso con tutto il corpo: quanto più indietro sta la camera dei
## colpi (1 = come per gli altri), e di quanto guarda più in alto.
@export var blow_room: float = 1.0
@export var blow_up: float = 0.0
## Lo stesso dopo metà vita, per chi cambia corpo (larga, alta; zero = come prima).
@export var blow_torn: Vector2 = Vector2.ZERO
## E con un obiettivo più largo di tanti gradi: fa posto senza che la camera debba correre più lontano.
@export var blow_torn_lens: float = 0.0
## Prima di metà vita: larga e alta così, se la camera fa in tempo ad arrivarci senza correre (zero = no).
@export var blow_ample: Vector2 = Vector2.ZERO
## Lo stesso dopo metà vita.
@export var blow_torn_ample: Vector2 = Vector2.ZERO
## Lo stesso per l'attacco speciale, prima di metà vita, per chi lì si alza più del solito.
@export var blow_special: Vector2 = Vector2.ZERO
## Dove arriva la cima della testa, per ogni corpo che ha, se è così alta che la camera deve farle posto (guarda
## più in su e si allarga: numeri tall_* di duel_stage.tres): x = altezza, y = quanto sta verso chi guarda
## (unità). Zero o vuoto = non serve.
@export var crowns: PackedVector2Array = PackedVector2Array()
## Quanto è più larga la strada dei suoi colpi (unità): chi ci sta dentro si fa da parte.
@export var lane_more: float = 0.0
## Quanto più lontano dalla squadra si ferma nell'allarme (unità): chi si tende verso il bersaglio ci arriva col collo.
@export var alarm_room_more: float = 0.0
## Quanto sono grandi i suoi occhi rispetto a quelli de L'ultimo domatore: è lo spazio che barre e menu gli lasciano.
@export var eyes_size: float = 1.0
## Quanto più in alto arriva mentre colpisce e si ricompone.
@export var crown_striking: float = 0.0
## Nell'allarme, di quanti gradi in più la camera può guardare in su per lui (alarm_tilt_most di duel_stage.tres): così
## chi ha la testa alta si fa sotto lo stesso.
@export var alarm_tilt_more: float = 0.0
## E quando si guarda da vicino chi si carica, con lui dietro (face_tilt di DuelFlow).
@export var face_tilt_more: float = 0.0
## Da dove gli si guardano gli occhi quando comincia il duello (il punto guardato sono i suoi occhi; vuoto = come tutti).
@export var eyes_shot: DuelShot
## L'inquadratura di metà vita (vuoto = quella del ruggito).
@export var rage_shot: DuelShot
## Oppure un viaggio: le inquadrature da cui passa mentre si trasforma, e a quanti secondi è su ognuna.
@export var rage_road: Array[DuelShot] = []
@export var rage_times: PackedFloat32Array = PackedFloat32Array()
## Questo viaggio e quello della sua fine (end_road) sono già pensati per la sua altezza: la camera non gli fa altro posto.
@export var roads_as_they_are: bool = false
## A quale osso gli restano attaccati gli acini di Uvalanga, e quanto più in alto.
@export var pips_bone: String = "cage"
@export var pips_up: float = 0.0
## Per chi sta su dritto: di quanto guardano più in alto, e quanto stanno più indietro, le viste di tutta la squadra.
@export var view_up: float = 0.0
@export var view_room: float = 1.0
## Lo stesso, per la vista del domatore che dà un ordine.
@export var order_up: float = 0.0
@export var order_room: float = 1.0
## E di quanto guarda più in alto la camera che gli gira attorno dopo un colpo buono.
@export var impact_up: float = 0.0
## In quella vista le scritte su di lui stanno più a sinistra, di tanta parte dello schermo: se no gli coprono il volto.
@export var words_aside: float = 0.0
## Lo stesso dopo metà vita, e lì anche nella vista del colpo.
@export var words_aside_torn: float = 0.0
## Quanti gradi in più può guardare in su la camera mentre si sceglie chi interviene.
@export var alarm_tilt: float = 0.0
## E di quanti gradi guarda più in su mentre si sceglie una mossa, addosso a un mostro.
@export var choice_tilt: float = 0.0
## E di quanti gradi guarda più in giù quando ha cambiato corpo e sta basso: se no il menu gli copre gli occhi.
@export var choice_tilt_low: float = 0.0
## Lo stesso, quando il colpo prende tutti e la vista è quella larga.
@export var wide_room: float = 1.0
@export var wide_up: float = 0.0
## Da lontano, in che parte del volo (dalla fine) il colpo scatta via.
@export_range(0.0, 1.0, 0.05) var cast_share: float = 0.5

@export_subgroup("La voce")
## Da lontano colpisce con la voce invece che con una luce (DuelVoice): quanto ci mette dalla gola al
## bersaglio (0 = lancia una luce, come gli altri), quanto è larga quando esce e quando arriva.
@export var voice_seconds: float = 0.0
@export var voice_size: Vector2 = Vector2(0.5, 2.6)
## Di quanti gusci d'aria è fatta, e quanto stanno indietro uno dall'altro (parte della strada).
@export var voice_shells: int = 4
@export var voice_gap: float = 0.17
## Quanto è larga l'aria che trema (volte l'onda).
@export var voice_lens: float = 2.6
## Quante volte, strada facendo, fa saltare la terra, e quante schegge per volta.
@export var voice_kicks: int = 8
@export var voice_chips: int = 4
## Quanto corica erba e rami (unità).
@export var voice_force: float = 0.7
## Il suono di ogni latrato.
@export var voice_sound: SoundData

@export_subgroup("I suoi suoni")
## Al posto di quelli di tutti i boss (vuoto = quelli). Nel duello: quando ruggisce, ringhia, sbatte a terra.
@export var roar_sound: SoundData
@export var growl_sound: SoundData
@export var stomp_sound: SoundData
## Nella tana: i suoi tre colpi (ZonesGiant.Blow) quando arrivano, e quando lo si colpisce. La rabbia è roar_sound.
@export var lair_slams: Array[SoundData] = []
@export var lair_hit: SoundData

@export_subgroup("")
## Per quanto resta con la mano a terra, finito l'attacco, prima di tornare al suo posto.
## Con alarm_back di duel_stage.tres deve stare in prepare_seconds: il duello non lo aspetta.
@export var recover_seconds: float = 0.22
## In quanto torna al suo posto, se ci torna a passi (0 = di corsa, in alarm_back): allora il duello lo aspetta.
@export var back_seconds: float = 0.0
## Quanto resta accesa la massa mentre si carica (0-1).
@export_range(0.0, 1.0, 0.05) var charged_glow: float = 0.7

@export_group("Nella tana")
## La parte che resta piantata, con l'articolo (al femminile, come le frasi), e come si chiama il
## colpo col cerchio.
@export var lair_part: String = "la mano"
@export var lair_blow: String = "Manata"
## Il colpo della sua linea: con che gesto lo fa.
@export var lair_line_gesture: BossAttackData.Gesture = BossAttackData.Gesture.POUND
## A che distanza dal punto colpito gli sta comodo il corpo (unità, da - a) e di quanti gradi il punto
## sta dalla parte della mano.
@export var lair_stand: Vector2 = Vector2(7.6, 10.2)
@export var lair_side_degrees: float = 9.0
## Per arrivarci: a che velocità corre al massimo, e che parte dell'avviso può usare.
@export var lair_run: float = 24.0
@export_range(0.1, 0.9, 0.05) var lair_run_share: float = 0.4
## Da che velocità in su corre invece di camminare, e quanti gradi gira al secondo.
@export var lair_run_from: float = 6.0
@export var lair_turn: float = 150.0
## Quanto prima del colpo la mano comincia a calare: prima resta alzata, accesa.
@export var lair_swing_seconds: float = 0.85
## La spazzata: quanto dura da quando la mano tocca terra a quando si ferma, e di quanto si gira il corpo.
@export var lair_sweep_seconds: float = 0.1667
@export var lair_sweep_degrees: float = 55.0
## Quanto resta accesa la massa dopo che si è arrabbiato (0-1).
@export_range(0.0, 1.0, 0.05) var lair_rage_glow: float = 0.55
## La mano che colpisce cresce tanto, e quando è piantata prende questo colore: è da colpire.
@export var lair_hand_grow: float = 2.1
## Se è tanto grosso da coprire il domatore: quanto è larga la finestra che gli si apre attorno (unità; 0 = nessuna).
@export var lair_window: float = 0.0
@export var lair_open_color: Color = Color(0.1, 0.3, 0.13)
## La terra che si spacca: schegge, lastre attorno alla mano (quante, a che distanza e quanto alte in
## unità), di che colore.
@export var lair_rubble_count: int = 26
@export var lair_slabs: int = 13
@export var lair_crater: Vector2 = Vector2(2.9, 1.3)
@export var lair_ground_color: Color = Color(0.17, 0.155, 0.135)

## La scena in cui entra (vuota = quella di ZonesEntrance).
@export var entrance_scene: ZonesEntranceConfig
## Quella in cui cade e si passa al duello (vuota = come sopra).
@export var fall_scene: ZonesEntranceConfig

## Come si fa vivo nella brughiera, prima (vuoto = non lo fa).
@export var visit: BossVisitData

@export_group("Alle 20:00")
## La scena in cui arriva, dovunque sia il domatore (vuota = quella di ZonesEntrance).
@export var rise_scene: ZonesEntranceConfig
## Cosa dice l'avviso mentre sta per arrivare: prima dei due punti cosa succede, dopo cosa fare.
@export var rise_warning: String = "La terra trema: esci dal cerchio!"
## Che aspetto ha il cerchio (vuoto = quello di ogni suo colpo), e che suono fa (vuoto = la terra che si spacca).
@export var rise_look: MarkLook
@export var rise_sound: SoundData
## Arriva col buio invece che dalla terra: niente tremito. All'inizio la luna si spegne (in quanti secondi, quanto
## resta spenta, in quanti torna), e intanto costruzioni e massi cambiano di colpo; zero = trema la terra.
@export var rise_blink: Vector3 = Vector3.ZERO
## Poi quanto resta buio, dall'inizio alla fine (0-1), e in quanti secondi alla fine si spegne tutto.
@export var rise_dim: Vector2 = Vector2.ZERO
@export var rise_blackout: float = 0.2

@export_group("La sua fine")
## Quanto dura, da quando comincia a cadere a quando si spengono gli occhi del volto.
@export var end_seconds: float = 5.9
## E quanto può durare in più, per chi prima deve finire di cambiare corpo.
@export var end_more: float = 0.0
## Quando ogni braccio cede e batte a terra.
@export var end_beats: PackedFloat32Array = PackedFloat32Array()
## Il viaggio della camera mentre finisce: le inquadrature, e a che secondo della sua fine è su ognuna (vuoto = come per tutti).
@export var end_road: Array[DuelShot] = []
@export var end_times: PackedFloat32Array = PackedFloat32Array()


## Arriva col buio, non dalla terra.
func comes_in_dark() -> bool:
	return rise_blink != Vector3.ZERO


## Quanto è buio (0-1) mentre sta per arrivare: at secondi dall'inizio, left alla fine (INF = non si sa ancora).
func rise_darkness(at: float, left: float, length: float) -> float:
	if not comes_in_dark():
		return 0.0
	var back: float = rise_blink.x + rise_blink.y
	var blink: float = clampf(at / maxf(rise_blink.x, 0.001), 0.0, 1.0) * (1.0 - smoothstep(back, back + rise_blink.z, at))
	var dusk: float = lerpf(rise_dim.x, rise_dim.y, clampf(at / length, 0.0, 1.0)) * smoothstep(0.0, back, at)
	return maxf(maxf(blink, dusk), 1.0 - clampf(left / rise_blackout, 0.0, 1.0))


## Che parte del danno fa una spazzata a ognuno, con tanti mostri.
func sweep_share(monsters: int) -> float:
	return sweep_shares[clampi(monsters, 1, sweep_shares.size()) - 1] if not sweep_shares.is_empty() else 0.0
