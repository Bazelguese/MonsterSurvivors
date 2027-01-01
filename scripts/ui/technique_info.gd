class_name TechniqueInfo
extends RefCounted
## Le parole che descrivono una tecnica, dai suoi dati (danno, effetto,
## ricarica): le usano il riquadro della mira e la lista del Focus.

## Come si dice lo stato che lascia una mossa, uno per elemento.
const DUEL_CONFIG: DuelConfig = preload("res://data/config/duel.tres")
## Il sistema nuovo di statistiche e crescita (acceso da wide_scale).
const STATS_CONFIG: MonsterStatsConfig = preload("res://data/config/monster_stats_wide.tres")
## I massimi degli stati nell'orda, per scriverli sulle carte.
const STATES_CONFIG: EnemyStatesConfig = preload("res://data/config/enemy_states.tres")
const STATE_WORDS: Dictionary = {
	TypeData.ElementState.BURN: "brucia",
	TypeData.ElementState.SLOW: "rallenta",
	TypeData.ElementState.UNBALANCED: "sbilancia",
	TypeData.ElementState.WEAKENED: "indebolisce",
	TypeData.ElementState.CONFUSED: "confonde",
	TypeData.ElementState.CHARGED: "carica",
	TypeData.ElementState.ARMOR_BROKEN: "rompe l'armatura",
	TypeData.ElementState.CORRUPTED: "corrompe",
}
## A chi una mossa fa più male (TechniqueData.strong_against).
const STRONG_WORDS: Dictionary = {
	TechniqueData.Strong.HELD: "rallentato, stordito o fermo in una trappola",
	TechniqueData.Strong.CONFUSED: "confuso",
	TechniqueData.Strong.ARMOR_BROKEN: "con l'armatura rotta",
	TechniqueData.Strong.CORRUPTED: "corrotto",
}


## Senza quello che vale solo per la linea che ha quella meccanica: la batteria, il battito, la fame.
static func without_foreign(text: String, monster: MonsterData) -> String:
	if monster.battery_sparks <= 0:
		text = text.replace(" · ogni nemico preso carica la batteria", "")
	if monster.heartbeat_max <= 0.0:
		text = text.replace(" · ogni ago a segno fa salire il battito", "")
	if monster.hunger_max <= 0.0:
		text = text.replace(" · ogni morso cala la fame", "").replace("ogni morso cala la fame · ", "").replace(" · fa salire la fame", "")
	return text


# Il decimo gruppo: fori, legami, pezzi, stati rubati, campana.
static func _thieves_and_bells(technique: TechniqueData) -> PackedStringArray:
	var parts: PackedStringArray = PackedStringArray()
	if technique.lead_seconds > 0.0:
		parts.append("lo fora, e per %s s va dove scegli (fino a %s) senza attaccare, mentre gli altri gli fanno posto; un élite resta fermo %s s" % [_number(technique.lead_seconds), _number(technique.lead_range), _number(technique.lead_elite)])
	elif technique.opens_holes:
		parts.append("fora tutti; chi era già forato prende x%s e va a terra%s" % [_number(technique.holed_damage), ". Se fra loro c'è un élite rifà la strada, una volta" if technique.holed_returns else ""])
	if technique.ties > 0:
		parts.append("lega %d nemici per %s s: il %d%% del danno di uno arriva anche agli altri, e gli stati passano a tutti (élite: la metà del tempo)" % [technique.ties, _number(technique.tie_seconds), roundi(technique.tie_share * 100.0)])
	if technique.life_price > 0.0:
		parts.append("costa il %d%% della sua vita, e si stacca un pezzo" % roundi(technique.life_price * 100.0))
	if technique.life_paid > 0.0:
		parts.append("paga il %d%% della vita che ha: da sana, danno x%s. Dove cade ogni testa nasce un pezzo" % [roundi(technique.life_paid * 100.0), _number(1.0 + technique.life_bonus * technique.life_paid)])
	if technique.steals_states:
		parts.append("copia gli stati di chi tocca e se li mette in gola")
	if technique.robs_every > 0.0:
		parts.append("a un élite che sta caricando ruba il colpo (una volta ogni %s s)" % _number(technique.robs_every))
	if technique.carries_loot:
		parts.append("porta al domatore gli oggetti a terra che trova")
	if technique.spits_states:
		parts.append("lascia anche tutti gli stati che ha in gola, uno per uno")
	if technique.effect == TechniqueData.Effect.BELL:
		parts.append("la campana si sposta lì con chi ha dentro, e chiude chi ci sta: fermi e bagnati, il tempo ricomincia. Gli élite restano fuori, lenti")
	if technique.seeks_bell:
		parts.append("si tuffa nella campana, che poi si rompe e spinge via chi le sta attorno. Senza campana vale il %d%%" % roundi(technique.bell_missing * 100.0))
	return parts



# L'undicesimo gruppo: marea, castello, rimbalzi, perla.
static func _tides_and_castles(technique: TechniqueData) -> PackedStringArray:
	var parts: PackedStringArray = PackedStringArray()
	if technique.effect == TechniqueData.Effect.TIDE:
		parts.append("la marea si gira subito: se scendeva spinge via tutti, se saliva li raccoglie attorno a lei. Un élite rallenta per %s s" % _number(technique.slow_seconds))
	if technique.swallow_seconds > 0.0:
		parts.append("un anello di bolle si stringe e raccoglie chi c'è dentro, poi morde da sotto. Se la marea scende l'anello è %s volte più largo; se sale, dopo il morso cura il %d%% a te e ai mostri" % [_number(technique.tide_wide), roundi(technique.tide_heal * 100.0)])
	if technique.effect == TechniqueData.Effect.SAND_LINE:
		parts.append("una riga lunga %s per %s s: chi la passa perde l'equilibrio, chi ci viene spinto va a terra. Un élite che la passa rallenta" % [_number(technique.radius * 2.0), _number(technique.duration)])
	if technique.throws_castle:
		parts.append("chi è sotto perde l'equilibrio, e dove cade resta in piedi il primo piano. Senza castello vale il %d%%" % roundi(technique.sand_missing * 100.0))
	if technique.dazzle_elite_every > 0.0:
		parts.append("un élite sbaglia il prossimo attacco, una volta ogni %s s" % _number(technique.dazzle_elite_every))
	if technique.restarts_row:
		parts.append("dove cade la fila di rimbalzi riparte, e quelli che aveva non si perdono")
	elif technique.keeps_row:
		parts.append("per aria non lo fa atterrare: la fila va avanti di altre %d teste" % technique.row_more)
	if technique.hangs > 0:
		parts.append("fino a %d nemici restano per aria %s s, in tondo; ogni %d presi la perla si carica" % [technique.hangs, _number(technique.duration), technique.hangs_each])
	if technique.effect == TechniqueData.Effect.CIRCUIT:
		parts.append("la perla passa da ogni mostro e torna: un giro, più uno per carica; poi chi sta dentro la figura va su e sbatte giù (danno x%s)" % _number(technique.slam_share))
	return parts


## Una riga con quello che fa la tecnica, con i pezzi separati da " · ".
## element: l'elemento della mossa in mano a chi la usa (element_in), per le
## mosse del corpo che non sono ancora in campo (proposte, carte, scelte): lo
## stato detto è il suo, non quello del file (null = quello del file).
## gem: la gemma sulla mossa, che cambia danno e ricarica (null = nessuna).
static func describe(technique: TechniqueData, element: TypeData = null, gem: MoveGemData = null) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if technique.damage > 0.0:
		parts.append("Danno %s" % _number(technique.damage * LinkRules.gem_factor(gem, "damage")))
	if technique.damage_per_second > 0.0:
		parts.append(("%s a ogni passo" if technique.hurts_walkers else "%s al secondo") % _number(technique.damage_per_second * LinkRules.gem_factor(gem, "damage_per_second")))
	if technique.no_launch_hit:
		parts.append("resta %s s" % _number(technique.duration))
	if technique.by_zone:
		parts.append("solo il nemico più vicino: da vicino gli corre addosso, da lontano tira")
	elif technique.owner_element and technique.damage <= 0.0:
		parts.append("niente danno, a tutti lo stato del suo elemento" if element == null else "niente danno, a tutti")
	match technique.effect:
		TechniqueData.Effect.STUN:
			parts.append("stordisce %s s" % _number(technique.stun_seconds))
		TechniqueData.Effect.KNOCKBACK:
			# Una mossa che tira lo dice da sola (pull_in).
			if technique.hurl_range > 0.0:
				parts.append("solleva il più grosso e lo lancia dove scegli, fino a %s: gli élite volano la metà, e un élite barcolla per %d" % [_number(technique.hurl_range), technique.hurl_falls])
			elif not technique.pull_in:
				parts.append("li porta tutti nello stesso punto" if technique.gathers else "respinge")
		TechniqueData.Effect.PULL:
			if technique.grab_count > 0:
				if technique.grab_count == 1:
					parts.append("afferra il nemico più vicino e lo trascina a sé")
				else:
					parts.append("afferra %d nemici e li trascina a sé" % technique.grab_count)
			else:
				parts.append("attira")
		TechniqueData.Effect.DECOY:
			parts.append("esca per %s s" % _number(technique.duration))
		TechniqueData.Effect.MEND:
			parts.append("cura %s della vita a chi scegli%s" % [_share(technique.heal_fraction), ", o lo rialza" if technique.takes_charge <= 0.0 else ""])
			if technique.mend_haste > 0.0:
				parts.append("chi è curato corre il %d%% più in fretta per %s s" % [roundi(technique.mend_haste * 100.0), _number(technique.mend_haste_seconds)])
		TechniqueData.Effect.SHIELD when technique.guards_in_person:
			parts.append("per %s s sta addosso al domatore, che prende il %d%% di danno in meno; intanto non attacca" % [_number(technique.duration), roundi(technique.guard_share * 100.0)])
			if technique.answers_push > 0.0:
				parts.append("chi colpisce il domatore viene spinto via")
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.AROUND_FLOWERS:
			parts.append("i denti di leone sul campo mordono chi è entro %s (al più %d morsi a testa) e spariscono" % [_number(technique.hit_radius), technique.pick_count])
		TechniqueData.Effect.SCATTER when technique.plants_seeds:
			parts.append("tutti i semi, uno a testa, sui nemici più lontani: poi germogliano")
			if technique.full_heal > 0.0:
				parts.append("a criniera piena cura il domatore: %d%%" % roundi(technique.full_heal * 100.0))
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.AROUND_PRINTS:
			parts.append("un getto su ogni impronta, dove colpì il compagno: chi sta in due prende la metà in più")
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.AROUND_ASH and technique.bloom_seconds > 0.0:
			parts.append("la cenere fiorisce per %s s: chi coglie un fiore si cura (domatore %d%%, mostro %d%%)" % [_number(technique.bloom_seconds), roundi(technique.bloom_tamer * 100.0), roundi(technique.bloom_monster * 100.0)])
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.AROUND_ASH:
			parts.append("la cenere divampa dovunque sia: un colpo a testa, entro %s" % _number(technique.hit_radius))
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.QUILLED:
			parts.append("cade su tutti quelli con almeno un aculeo, ovunque: +%d%% per aculeo, x%s su chi ne ha di più; poi gli aculei spariscono" % [roundi(technique.quill_bonus * 100.0), _number(technique.quill_first)])
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.DAZZLED:
			parts.append("prima gli abbagliati, poi i più vicini: %d a luce spenta, %d a luce accesa" % [technique.dark_picks, technique.pick_count])
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.BUBBLED:
			parts.append("scoppiano tutte le bolle in campo, dovunque siano, ognuna col suo colore, su chi è entro %s; sullo stesso nemico dalla seconda in poi vale il %d%%" % [_number(technique.hit_radius), roundi(technique.again_share * 100.0)])
		TechniqueData.Effect.STONES:
			parts.append("tutti i suoi sassi corrono dove scegli e feriscono chi trovano; sullo stesso nemico dal secondo in poi vale il %d%%. Poi restano lì" % roundi(technique.again_share * 100.0))
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.BEARING:
			parts.append("scoppiano lui e i figli, ovunque: spine entro %s, chi è ripreso prende il %d%%. Poi tornano" % [_number(technique.hit_radius), roundi(technique.again_share * 100.0)])
		TechniqueData.Effect.CALL_HOME:
			parts.append("i figli tornano, ognuno col suo nemico, in un mucchio davanti a lui. Dalla coda prima li lancia. Un élite rallenta")
		TechniqueData.Effect.STORM:
			parts.append("ogni scia ferisce chi ha dentro, ogni incrocio diventa un vortice per %s s; chi è ripreso prende il %d%%" % [_number(technique.duration), roundi(technique.again_share * 100.0)])
		TechniqueData.Effect.ROLL:
			parts.append("rotola, poi stende i nudi vicini: un rimbalzo, più uno per piastra coperta (al più 9), i ripresi al %d%%" % roundi(technique.again_share * 100.0))
		TechniqueData.Effect.BALLOON:
			parts.append("rimbalza da un nemico all'altro, entro %s: %d rimbalz%s" % [_number(technique.bounce_reach), technique.bounces, "o" if technique.bounces == 1 else "i"])
		TechniqueData.Effect.CHASE:
			parts.append("insegue e morde sempre più in fretta; se la preda cade passa al più grosso vicino. Poi ansima")
		TechniqueData.Effect.BONES:
			parts.append("per %s s ogni osso ferma un colpo intero: %d al domatore, poi uno a testa ai mostri più feriti; intanto lui non ne ha" % [_number(technique.duration), technique.bones_tamer])
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.COCOONED:
			parts.append("apre ogni bozzolo: da chi cade esce una farfalla che taglia i vicini per %s s (%d%% del danno)" % [_number(technique.butterfly_seconds), roundi(technique.butterfly_share * 100.0)])
		TechniqueData.Effect.RALLY:
			parts.append("scegli tu la preda: per %s s tutti le corrono addosso, attaccano il %d%% più in fretta e l'odore vale x%s" % [_number(technique.duration), roundi(technique.rally_haste * 100.0), _number(technique.rally_worth)])
		TechniqueData.Effect.EMBRACE:
			parts.append("una rete larga per %s s: chi ci entra resta preso, fermo e corrotto (fino a %d). Poi si chiude, e ogni bocca gli dà un morso. Gli élite rallentano" % [_number(technique.duration), technique.net_holds])
		TechniqueData.Effect.MOUTHFUL:
			parts.append("le bocche lasciano tutti e gli danno un morso l'una, ognuno più forte del %d%%. Se cade, tutti i regali x%s; se no per %s s restano piene e la fame corre" % [roundi(technique.bite_growth * 100.0), _number(technique.gift_times), _number(technique.full_seconds)])
		TechniqueData.Effect.HIGH_FIVE:
			parts.append("la sua prossima mossa lascia metà più e metà meno, e poi si scontrano a due a due. Il geco cambia mano")
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.POLED:
			parts.append("ogni nemico segnato, ovunque, vola sul più vicino di segno opposto: lo scontro fa %s. Chi resta solo è respinto di %s. Un élite segnato li prende tutti" % [_number(technique.damage * technique.clash_share), _number(technique.knockback_distance)])
		TechniqueData.Effect.SCATTER when technique.picks == TechniqueData.Picks.NEAR_CASTER:
			parts.append("un colpo a testa sui nemici più vicini a lui, entro %s" % _number(technique.radius))
		TechniqueData.Effect.SCATTER:
			parts.append("un colpo a testa sui nemici più %s, entro %s" % ["vicini al domatore" if technique.picks == TechniqueData.Picks.NEAR_TAMER else "lontani dal domatore", _number(technique.radius)])
		TechniqueData.Effect.SHIELD when technique.answers_state:
			var who: String = "tutti i mostri" if technique.guards_squad else "chi scegli"
			if technique.heal_fraction > 0.0:
				parts.append("cura %s della vita a %s" % [_share(technique.heal_fraction), who])
			var hits: String = "il primo colpo" if technique.shield_hits == 1 else "i primi %d colpi" % technique.shield_hits
			parts.append("per %s s %s a %s %s" % [_number(technique.duration), hits, who, ("non fa niente" if technique.shield_hits == 1 else "non fanno niente") if technique.guard_share >= 1.0 else "fa il %d%% in meno" % roundi(technique.guard_share * 100.0)])
			parts.append("%s chi l'ha dato%s" % [STATE_WORDS.get(technique.type.element_state, "colpisce"), " e i nemici vicini" if technique.answer_radius > 0.0 else ""])
		TechniqueData.Effect.SHIELD when technique.helps_ally():
			if technique.shield_share > 0.0:
				parts.append("scudo a chi scegli: ferma il %d%% della sua vita, %s s" % [roundi(technique.shield_share * 100.0), _number(technique.duration)])
			else:
				parts.append("%s chi scegli per %s s" % ["niente può ferire" if technique.guard_share >= 1.0 else "toglie il %d%% del danno a" % roundi(technique.guard_share * 100.0), _number(technique.duration)])
			if technique.shield_hits > 0:
				parts.append("para %d colp%s" % [technique.shield_hits, "o" if technique.shield_hits == 1 else "i"])
			if technique.break_push > 0.0:
				parts.append("rotto, spinge via chi è vicino")
			if technique.pays_back:
				parts.append("poi lo ridà a chi è entro %s, fino a %s danni" % [_number(technique.payback_radius), _number(technique.damage)])
		TechniqueData.Effect.SHIELD:
			parts.append("scudo per %s s" % _number(technique.duration))
			if technique.guard_share < 1.0:
				parts.append("para il %d%% del danno" % roundi(technique.guard_share * 100.0))
			if technique.shield_hits > 0:
				parts.append("para %d colp%s" % [technique.shield_hits, "o" if technique.shield_hits == 1 else "i"])
		TechniqueData.Effect.HEAL_AND_SCALD:
			if technique.duration > 0.0:
				parts.append("pozza sotto il domatore per %s s: cura lui e i mostri dentro del %s%% al secondo" % [_number(technique.duration), _number(technique.heal_fraction * technique.guard_share * 100.0)])
			else:
				parts.append("cura il %d%%" % roundi(technique.heal_fraction * 100.0))
			if technique.heal_per_missing > 0.0:
				parts.append("+%d%% per ogni branchia che manca" % roundi(technique.heal_fraction * technique.heal_per_missing * 100.0))
		TechniqueData.Effect.WARD:
			if technique.petrifies:
				parts.append("per %s s chi arriva vicino al domatore diventa di pietra: resta fermo %s s" % [_number(technique.duration), _number(technique.stun_seconds)])
			elif technique.whirl_speed > 0.0:
				parts.append("per %s s un vento attorno al domatore trascina e ferisce ogni %s s (élite: solo lenti)" % [_number(technique.duration), _number(technique.stings_every)])
			elif technique.graft_seconds > 0.0:
				parts.append("per %s s un ciuffo morde chi è più vicino al domatore, ogni %s s" % [_number(technique.duration), _number(technique.stings_every)])
				if technique.helps_ally():
					parts.append("dato a un compagno: per %s s quello che colpisce resta corrotto" % _number(technique.graft_seconds))
			elif technique.stings_every > 0.0:
				parts.append("per %s s un pungiglione colpisce chi è più vicino al domatore, ogni %s s" % [_number(technique.duration), _number(technique.stings_every)])
			elif technique.laps_tamer:
				parts.append("per %s s corre attorno al domatore: ferisce solo l'anello" % _number(technique.duration))
			elif technique.duration <= 0.0:
				parts.append("prende tutti quelli attorno al domatore")
			else:
				parts.append("per %s s un vento attorno al domatore spinge via chi si avvicina" % _number(technique.duration))
		TechniqueData.Effect.REWIND:
			parts.append("a domatore e mostri torna %s la vita persa negli ultimi %s s" % ["tutta" if technique.guard_share >= 1.0 else "il %d%% del" % roundi(technique.guard_share * 100.0), _number(technique.duration)])
		TechniqueData.Effect.DASH when technique.glide_height > 0.0:
			parts.append("plana sopra ai nemici, e ognuno gli carica il pelo")
		TechniqueData.Effect.DASH, TechniqueData.Effect.DASH_AND_BURN, TechniqueData.Effect.DASH_TO_TAMER:
			parts.append("scatto")
		TechniqueData.Effect.LEAP_AND_BURN:
			# Hit and Run lo dice tutto insieme più sotto (_two_parts).
			if technique.charges:
				parts.append("corre, e si ferma sul primo nemico che incontra")
			elif not technique.swaps_out:
				parts.append("balzo")
		TechniqueData.Effect.BURROW:
			parts.append("sotto terra")
		TechniqueData.Effect.CHAIN:
			parts.append("salta una volta per punta, e finiti i nemici torna indietro a metà" if technique.gauge_jumps else "salta %d volte" % technique.chain_jumps)
		TechniqueData.Effect.TRAP:
			# Passo M27: Tripwire è un filo teso, non una tagliola.
			if technique.shape == TechniqueData.Shape.LINE:
				parts.append("filo teso per %s s: chi lo tocca fa scattare tutte le sue lame" % _number(technique.duration))
			else:
				parts.append("ferma chi ci cade e i vicini per %s s" % _number(technique.stun_seconds) if technique.damage <= 0.0 and technique.burst_radius > 0.0 else "tagliola")
			if technique.trap_springs > 1:
				parts.append("scatta %d volte" % technique.trap_springs)
			if technique.reopen_seconds > 0.0:
				parts.append("si riapre dopo %s s" % _number(technique.reopen_seconds))
		TechniqueData.Effect.STAT_BOOST:
			parts.append("potenzia per %s s" % _number(technique.duration))
		TechniqueData.Effect.NEEDLE_STORM:
			parts.append("aghi per %s s su un nemico; se cade passano al più vicino" % _number(technique.duration))
		TechniqueData.Effect.HEARTBEAT_RUSH:
			parts.append("porta il battito al massimo" + (", e per %s s non cala né si spende" % _number(technique.duration) if technique.duration > 0.0 else ""))
		TechniqueData.Effect.SQUAD_BOOST:
			if technique.mend_haste > 0.0:
				parts.append("il domatore corre il %d%% più in fretta" % roundi(technique.mend_haste * 100.0))
			var boosts: PackedStringArray = PackedStringArray()
			if not is_equal_approx(technique.boost_multiplier, 1.0):
				boosts.append("x%s %s" % [_number(technique.boost_multiplier), MonsterData.STAT_NAMES[technique.boost_stat].to_lower()])
			if not is_equal_approx(technique.second_boost_multiplier, 1.0):
				boosts.append("x%s %s" % [_number(technique.second_boost_multiplier), MonsterData.STAT_NAMES[technique.second_boost_stat].to_lower()])
			if technique.recharge_speed > 1.0:
				boosts.append("ricariche +%d%% (tranne %s)" % [roundi((technique.recharge_speed - 1.0) * 100.0), "le sue" if technique.boost_others_only else "la sua"])
			# Passo M26: Overclock non potenzia statistiche; Quick Charge con la
			# sua Forma vale solo per chi la lancia.
			if technique.overclock_count > 0:
				if technique.overclock_count == 1:
					parts.append("la prossima mossa della squadra parte due volte, entro %s s: la seconda è gratis e vale il %d%% (se protegge o potenzia, dura di più)" % [_number(technique.duration), roundi(technique.overclock_share * 100.0)])
				else:
					parts.append("le prossime %d mosse della squadra partono due volte, entro %s s: la seconda è gratis e vale il %d%% (se protegge o potenzia, dura di più)" % [technique.overclock_count, _number(technique.duration), roundi(technique.overclock_share * 100.0)])
			if not boosts.is_empty():
				parts.append("%s %s per %s s" % ["a un compagno:" if technique.helps_ally() else ("solo lui" if technique.boost_self_only else "squadra"), ", ".join(boosts), _number(technique.duration)])
		TechniqueData.Effect.BOLT_RAIN:
			if technique.bolts_strike_caster:
				parts.append("attira %d fulmini in %s s e li scarica sui vicini" % [technique.hits, _number(technique.duration)])
			else:
				parts.append("%d fulmini in %s s attorno a sé" % [technique.hits, _number(technique.duration)])
		TechniqueData.Effect.DISCHARGE:
			parts.append("svuota la batteria: piena, danno x%s e area x%s" % [_number(1.0 + technique.battery_damage_bonus), _number(1.0 + technique.battery_area_bonus)])
		TechniqueData.Effect.FLURRY:
			parts.append("%d graffi in %s s sul nemico più vicino" % [technique.hits, _number(technique.duration)])
			if technique.renews_on_kill:
				parts.append("se batte un nemico, la durata riparte")
	if technique.step_forward > 0.0:
		parts.append("il mostro avanza")
	parts.append_array(_thieves_and_bells(technique))
	parts.append_array(_tides_and_castles(technique))
	if technique.full_readies:
		parts.append("a calma piena, una mossa pronta a testa")
	if technique.watch_seconds > 0.0:
		parts.append("il più grosso diventa il suo rivale e brucia; gli altri, al più %d, fanno il cerchio e per %s s guardano senza attaccare (gli élite no)" % [technique.watch_most, _number(technique.watch_seconds)])
	if technique.flees_below > 0.0:
		parts.append("chi resta sotto il %d%% della vita scappa" % roundi(technique.flees_below * 100.0))
	if technique.plants_bubbles > 0:
		parts.append("lascia %d bolle; per %s s barcolla fra gli altri, e chi urta ne prende una (un élite rallenta e basta)" % [technique.plants_bubbles, _number(technique.reels_seconds)])
	if technique.digs_stones > 0:
		parts.append("sul solco restano %d sassi in fila" % technique.digs_stones)
	if technique.thorn_seconds > 0.0:
		parts.append("per %s s a ogni attacco si ferisce (%s) e si indebolisce; se cade, la spina passa al più grosso vicino" % [_number(technique.thorn_seconds), _number(technique.thorn_damage)])
	if technique.lure_radius > 0.0:
		parts.append("per %s s chi è entro %s va dal fiore, poi cala la coda: fino a x%s se la testa finta è finita. Poi torna intera" % [_number(technique.fuse_seconds), _number(technique.lure_radius), _number(technique.tired_most)])
	elif technique.tired_most > 0.0:
		parts.append("danno da x%s col fiato pieno a x%s da sfinito, e allora larga x%s; poi il fiato torna quasi tutto" % [_number(technique.tired_least), _number(technique.tired_most), _number(1.0 + technique.tired_area)])
	if technique.marks_trophy:
		parts.append("un élite che cade ancora corrotto vale due trofei")
	if technique.wraps:
		parts.append("chiude chi prende in un bozzolo per 6 s: fermo, e spinto rotola (élite: solo lenti)")
	if technique.seeks_prey:
		parts.append("si butta sulla preda, fino a %s" % _number(technique.attack_range))
		if technique.prey_head_start > 0:
			parts.append("se cade, la prossima parte da %d" % technique.prey_head_start)
	if technique.fool_seconds > 0.0:
		parts.append("chi ha attorno si ferma a imboccarlo per %s s (gli élite %s s), anche oltre il massimo" % [_number(technique.fool_seconds), _number(technique.fool_elite_seconds)])
	if technique.flings_fooled:
		parts.append("ogni ingannato vola via dove scegli e ferisce chi incontra; un élite resta lì e prende danno x%s" % _number(technique.fling_elite))
	if technique.seeks_shoal:
		parts.append("va sul banco")
	if technique.mirror_share > 0.0:
		parts.append("per %s s le mosse dei compagni lì dentro rimbalzano al %d%%, e i nemici si stringono" % [_number(technique.duration), roundi(technique.mirror_share * 100.0)])
	if technique.plants_quills > 0:
		parts.append("pianta %d acule%s a testa" % [technique.plants_quills, "o" if technique.plants_quills == 1 else "i"])
	if technique.dark_wake_seconds > 0.0:
		parts.append("lascia una scia scura per %s s: chi c'è dentro non vede e non attacca, gli élite vanno piano" % _number(technique.dark_wake_seconds))
	elif technique.dazzle_seconds > 0.0:
		parts.append("abbaglia per %s s (gli élite %s s): vagano a caso e non attaccano%s" % [_number(technique.dazzle_seconds), _number(technique.dazzle_elite_seconds), "; a luce accesa il cerchio è più largo" if technique.lit_area > 1.0 else ""])
	if technique.wire_seconds > 0.0:
		parts.append("lo tiene all'amo per %s s: non va da te, e la corrente dei fili passa anche di lì" % _number(technique.wire_seconds))
	if technique.wire_bonus > 0.0:
		parts.append("i fili gli trascinano addosso chi trovano, poi lo morde: +%d%% per filo. Se cade, morde ancora" % roundi(technique.wire_bonus * 100.0))
	if technique.scrapes > 0:
		parts.append("toglie %d scaglie a tutti quelli davanti" % technique.scrapes)
	if technique.swell_seconds > 0.0:
		parts.append("si gonfia al massimo per %s s; più era sgonfio, più spinge" % _number(technique.swell_seconds))
	if technique.resisted_bonus > 0.0:
		parts.append("+%d%% a chi resiste" % roundi(technique.resisted_bonus * 100.0))
	if technique.pull_in:
		parts.append("tira %s" % ("verso il punto che scegli" if technique.shape == TechniqueData.Shape.CIRCLE and technique.pull_gap > 0.0 else "verso di sé"))
	# Lo stato del suo elemento (DESIGN.md, "Stati").
	var element_state: TypeData.ElementState = technique.element_state()
	if element != null and technique.leaves_element_state:
		element_state = element.element_state
	var state: String = STATE_WORDS.get(element_state, "") if not technique.only_grows_burn else ""
	# Scudo e Ebb Tide non colpiscono nessuno: lo stato lo lasciano solo i
	# loro Finali, che si dicono da soli (passo M21). Così l'esca (passo M24).
	if technique.fulfils_omens:
		parts.append("brucia chi ha il presagio, dovunque sia: uno strato l'uno, fino a %d" % (STATES_CONFIG.burn_max_steps + 1))
	elif technique.omens > 0:
		parts.append("per %s s chi passa nel cono è corrotto e prende un presagio" % _number(technique.duration))
	elif technique.casts_print:
		parts.append("lascia lo stato e il segno dell'ultima impronta; se non ne ha, %s" % state)
	elif technique.ground_state_only:
		parts.append("il filo resta %s s: %s chi lo attraversa, una volta sola a testa" % [_number(technique.duration), state])
	elif state != "" and not technique.wall_in_person and (technique.effect != TechniqueData.Effect.HEAL_AND_SCALD or technique.duration <= 0.0) and technique.effect != TechniqueData.Effect.SHIELD and technique.effect != TechniqueData.Effect.REWIND and technique.effect != TechniqueData.Effect.DECOY and technique.effect != TechniqueData.Effect.SQUAD_BOOST:
		parts.append(state)
	if technique.charge_count > 1 and state != "":
		parts.append("il carico fa scattare %d scariche" % technique.charge_count)
	if technique.charged_focus > 0.0:
		parts.append("se prende chi è carico tornano %s Focus" % _number(technique.charged_focus))
	if technique.free_jumps > 0:
		parts.append("gratis su chi ha già uno stato (fino a %d)" % technique.free_jumps)
	if technique.opener_damage > 0.0:
		parts.append("prima della raffica: danno +%d%%" % roundi(technique.opener_damage * 100.0))
	if technique.passes_walls:
		parts.append("passa rocce e acqua")
	if technique.battery_per_hit > 0:
		parts.append("ogni nemico preso carica la batteria")
	if technique.heartbeat_per_hit > 0.0:
		parts.append("ogni ago a segno fa salire il battito")
	if technique.spends_heartbeat:
		parts.append("spende il battito: pieno, danno x%s" % _number(1.0 + technique.heartbeat_damage_bonus))
	if technique.spends_burrow_charge:
		parts.append("spende la carica sotto terra: piena, danno x%s" % _number(1.0 + technique.burrow_damage_bonus))
	if technique.hunger_gain > 0.0:
		parts.append("fa salire la fame")
	if technique.latches:
		parts.append("il mostro resta attaccato a lui: fermi tutti e due, e intanto non attacca")
	if technique.latch_bonus > 0.0:
		parts.append("finché lo tiene, chi è preso subisce +%d%% di danno" % roundi(technique.latch_bonus * 100.0))
	if technique.avenge_bonus > 0.0:
		parts.append("x%s se il domatore è stato colpito negli ultimi %s s" % [_number(1.0 + technique.avenge_bonus), _number(technique.avenge_seconds)])
	if technique.crack_seconds > 0.0:
		parts.append("la crepa resta %s s: se il mostro riemerge si riapre, al %d%%" % [_number(technique.crack_seconds), roundi(technique.crack_share * 100.0)])
	if technique.reopens_cracks:
		parts.append("riemergendo riapre le sue crepe")
	if technique.pounce_range > 0.0:
		parts.append("salta addosso a chi è terrorizzato, fino a %s" % _number(technique.pounce_range))
	if technique.sates_hunger:
		parts.append("sazia la fame: piena, danno x%s" % _number(1.0 + technique.hunger_sate_damage_bonus))
	if technique.hunger_relief_per_hit > 0.0:
		parts.append("ogni morso cala la fame")
	parts.append_array(_gauge_parts(technique))
	if technique.spends_ardor:
		parts.append("consuma l'ardore: pieno, danno x%s e area x%s" % [_number(1.0 + technique.ardor_damage_bonus), _number(1.0 + technique.ardor_area_bonus)])
	if technique.terror_seconds > 0.0 and technique.flees_below <= 0.0:
		parts.append("terrore")
	if technique.kill_terror_seconds > 0.0:
		parts.append("chi muore terrorizza i vicini")
	if not is_equal_approx(technique.state_damage_multiplier, 1.0):
		parts.append("x%s su chi ha già il suo stato" % _number(technique.state_damage_multiplier))
	if technique.effect == TechniqueData.Effect.DASH and technique.knockback_distance > 0.0:
		parts.append("spinge da parte")
	if not is_equal_approx(technique.elite_damage_multiplier, 1.0):
		parts.append("x%s sugli élite" % _number(technique.elite_damage_multiplier))
	if technique.charging_multiplier > 1.0:
		parts.append("x%s a un élite che sta caricando un attacco%s" % [_number(technique.charging_multiplier),
				", e glielo ferma; ma costa il %d%% della vita a chi la usa" % roundi(technique.self_harm * 100.0) if technique.stops_attack else ""])
	# L'esca della tartaruga (passo M15).
	if technique.hook_seconds > 0.0:
		parts.append("mette all'amo")
	if not is_equal_approx(technique.hooked_damage_multiplier, 1.0):
		parts.append("x%s su chi è all'amo" % _number(technique.hooked_damage_multiplier))
	# I rovi della lumaca (passo M16).
	if technique.strips_brambles:
		parts.append("strappa i rovi attorno: cresciuti, danno x%s" % _number(1.0 + technique.strip_damage_bonus))
	if technique.grows_brambles:
		parts.append("fa crescere i rovi dove passa")
	# La medusa immortale (passo M18): Transfix e Maelstrom crescono con lo stadio.
	var strongest: float = 1.0
	for factor: float in technique.stage_strength:
		strongest = maxf(strongest, factor)
	if strongest > 1.0:
		parts.append("più forte con lo stadio (fino a x%s)" % _number(strongest))
	# Fuoco e morso (passo M20): le mosse nuove e le alterazioni di Forma,
	# Finale e Scia.
	if technique.fuse_seconds > 0.0 and technique.lure_radius <= 0.0 and not technique.throws_castle:
		parts.append("scoppia dopo %s s" % _number(technique.fuse_seconds))
	# Solo per chi brucia: Stuzzica lascia lo stato di chi la usa.
	var burns: TypeData = element if element != null else technique.type
	if technique.only_grows_burn:
		parts.append("fa crescere di %d passi la bruciatura di chi brucia già (fino a %d); su chi non brucia, niente" % [technique.burn_growth_steps, STATES_CONFIG.burn_max_steps])
	elif technique.burn_growth_steps > 1 and burns != null and burns.element_state == TypeData.ElementState.BURN:
		parts.append("la bruciatura cresce di %d passi (fino a %d)" % [technique.burn_growth_steps, STATES_CONFIG.burn_max_steps])
	if technique.split_strikes > 1:
		match technique.effect:
			TechniqueData.Effect.TRAP:
				parts.append("ognuna diventa %d più piccole" % technique.split_strikes)
			TechniqueData.Effect.DECOY:
				parts.append("%d esche più deboli" % technique.split_strikes)
			_:
				parts.append("%d colpi attorno al punto" % technique.split_strikes)
	if technique.fan_lines > 1:
		parts.append("%d linee a ventaglio" % technique.fan_lines)
	if technique.area_growth > 0.0:
		parts.append("%s fino a x%s" % ["si allunga" if technique.shape == TechniqueData.Shape.LINE else "si allarga", _number(1.0 + technique.area_growth)])
	# Le mosse riviste (passo N7).
	if technique.burning_focus > 0.0:
		parts.append("se prende chi brucia già torna %s Focus%s" % [_number(technique.burning_focus), "" if technique.burning_focus_kill <= 1.0 else ", %s se lo finisce" % _number(technique.burning_focus * technique.burning_focus_kill)])
	if technique.pierce_growth > 0.0:
		parts.append("+%d%% di danno per ogni nemico attraversato (fino a +%d%%)" % [roundi(technique.pierce_growth * 100.0), roundi(technique.pierce_growth_max * 100.0)])
	if technique.flow_speed > 0.0:
		parts.append("scorre piano in avanti")
	if technique.flow_pool > 0.0:
		parts.append("in fondo si raccoglie in una pozza")
	if technique.burn_hold_seconds > 0.0:
		parts.append("chi ci sta sopra resta acceso")
	if technique.catch_growth > 0.0:
		parts.append("si allarga a ogni nemico che ci cade dentro (fino a x%s)" % _number(1.0 + technique.catch_growth_max))
	if technique.sparks_early:
		parts.append("un'altra mossa del suo elemento la fa scoppiare subito")
	if technique.strong_bonus > 0.0:
		parts.append("+%d%% di danno a chi è %s%s" % [roundi(technique.strong_bonus * 100.0), STRONG_WORDS[technique.strong_against], ", e quello finisce" if technique.strong_spends else ""])
	if technique.eats_burn > 0.0:
		parts.append("chi brucia prende subito il fuoco che gli restava x%s, e si spegne" % _number(technique.eats_burn))
	if technique.fallen_heal > 0.0:
		parts.append("ogni nemico a terra che prende cura del %s%% %s (fino al %s%%)" % [_number(technique.fallen_heal * 100.0), "sia lui che il domatore" if technique.fallen_heal_both else "chi sta peggio fra lui e il domatore", _number(technique.fallen_heal_max * 100.0)])
	if technique.downed_damage_multiplier > 1.0:
		parts.append("a chi è a terra x%s danni" % _number(technique.downed_damage_multiplier))
	if technique.center_bonus > 0.0:
		parts.append("+%d%% proprio nel mezzo" % roundi(technique.center_bonus * 100.0))
	if technique.leap_growth > 0.0:
		parts.append("più lungo è il salto più fa male, al massimo +%d%%" % roundi(technique.leap_growth_max * 100.0))
	if technique.unbalance_falls > 1:
		parts.append("lo sbilanciato vale per %d cadute" % technique.unbalance_falls)
	if technique.holds_fallen:
		parts.append("chi è a terra lì dentro ci resta finché non si richiude")
	if technique.longer_with_element > 0.0:
		parts.append("+%s s a mossa del suo elemento (al più %s)" % [_number(technique.longer_with_element), _number(technique.longer_max)])
	if technique.state_inside_only:
		parts.append("solo finché ci sta dentro")
	if technique.one_per_monster:
		parts.append("una sola alla volta")
	if technique.holds_prey:
		parts.append("chi è preso resta chiuso finché si riapre, %s s" % _number(technique.reopen_seconds))
	if technique.extra_max > 0:
		parts.append("+%d per ogni trappola, zona, muro o creatura in campo, al massimo +%d" % [technique.extra_per_thing, technique.extra_max])
	if technique.wind_slow > 0.0:
		parts.append("chi cammina contro il vento va il %d%% più piano, e si ferisce solo lui" % roundi(technique.wind_slow * 100.0))
	if technique.crowd_growth > 0.0:
		parts.append("+%d%% di danno per ogni altro nemico lì dentro (fino a +%d%%)" % [roundi(technique.crowd_growth * 100.0), roundi(technique.crowd_growth_max * 100.0)])
	if technique.carries_tamer:
		parts.append("se passa sul domatore lo porta con sé, e intanto nessuno lo colpisce")
	if technique.twice_states > 0:
		parts.append("due tagli a chi ha almeno %d stati diversi" % technique.twice_states)
	if technique.lodge_max > 0:
		parts.append("i cristalli restano conficcati, al massimo %d: quando il nemico cade scoppiano, %s l'uno" % [technique.lodge_max, _number(technique.lodge_damage)])
	if technique.mark_uses > 1:
		parts.append("il segno vale per %d reazioni (la seconda a metà)" % technique.mark_uses)
	if technique.follows_enemy and not technique.follows_tamer:
		parts.append("%s un nemico; se cade passa al più vicino" % ("sta sopra" if technique.clouds < 2 else "%d nuvole, ognuna sopra" % technique.clouds))
	if technique.follows_caster:
		parts.append("segue il mostro")
	if technique.finale_fire > 0.0:
		parts.append("lascia fuoco a terra")
	if technique.embers > 0:
		parts.append("spenta, lascia %d braci" % technique.embers)
	if technique.trail_flash > 0.0:
		parts.append("all'arrivo la scia si accende")
	if technique.breath_hits > 1:
		parts.append("%d soffi in %s s" % [technique.breath_hits, _number(technique.breath_seconds)])
	if technique.second_target > 0.0:
		parts.append("anche un secondo nemico")
	if technique.kill_recharge < 1.0:
		parts.append("se uccide, ricarica x%s" % _number(technique.kill_recharge))
	if technique.strongest_state_target:
		parts.append("morde chi ha lo stato più forte")
	if technique.tip_pull > 0.0:
		parts.append("la punta tira verso di sé")
	# Acqua e occhi (passo M21).
	if technique.single_target and technique.shape == TechniqueData.Shape.LINE:
		parts.append("non trapassa: solo il primo nemico")
	if technique.passes_state:
		parts.append("chi cade lo passa a un vicino")
	if technique.state_seconds_multiplier > 1.0 and technique.element_state() != TypeData.ElementState.NONE:
		parts.append("lo stato dura x%s" % _number(technique.state_seconds_multiplier))
	# Terra e artigli (passo M22).
	if technique.landing_ring > 0.0:
		parts.append("atterra con un anello che si allarga")
	# Chi l'ha già detto ("attorno al domatore") non lo ripete.
	if technique.from_tamer and technique.effect != TechniqueData.Effect.SCATTER and not Array(parts).any(func(part: String) -> bool: return part.contains("al domatore") and not part.contains("cura")):
		parts.append("parte dal domatore")
	if technique.follows_tamer:
		parts.append("segue il domatore")
	if technique.sweep_hits > 1:
		parts.append("il getto gira di %s°" % _number(technique.sweep_degrees))
	if technique.ring_recoil > 0.0:
		parts.append("poi si ritira e tira verso il centro")
	if technique.finale_state_radius > 0.0:
		parts.append("finita, %s chi è vicino" % STATE_WORDS.get(technique.type.element_state, "colpisce"))
	if technique.strikers_state:
		parts.append("%s chi ha colpito il domatore" % STATE_WORDS.get(technique.type.element_state, "colpisce"))
	if technique.bounce_damage > 0.0:
		parts.append("rimbalza più avanti")
	if technique.close_hit > 0.0:
		parts.append("si richiude colpendo chi è dentro")
	if technique.shard_seconds > 0.0:
		parts.append("lascia schegge a terra")
	# Natura e tentacoli (passo M24).
	if technique.trap_growth > 0.0 and technique.trap_growth_max > 0:
		parts.append("cresce a ogni nemico che mangia (fino a x%s)" % _number(1.0 + technique.trap_growth * technique.trap_growth_max))
	if technique.trap_catches_all:
		parts.append("scatta su tutti quelli vicini")
	if technique.trap_respawn:
		parts.append("ogni fungo che scoppia ne fa nascere uno")
	if technique.finale_traps > 0:
		parts.append("sparendo lascia %d vesce" % technique.finale_traps)
	if technique.ring_hole > 0.0 and not technique.laps_tamer and technique.stings_every <= 0.0:
		parts.append("anello vuoto al centro")
	if technique.pull_burst > 0.0:
		parts.append("alla fine scoppia al centro")
	# Le barriere (passo M23).
	if technique.wall_in_person:
		parts.append("fa da muro davanti al domatore per %s s: ferma anche gli élite, e chi ci sbatte resta sbilanciato" % _number(technique.duration))
	elif technique.barrier_life > 0.0:
		parts.append("%s che ferma i nemici (vita %s, %s s)" % ["anello" if technique.barrier_ring else "muro", _number(technique.barrier_life), _number(technique.duration)])
		if technique.barrier_thorns > 0.0:
			parts.append("punge chi lo colpisce" + ("" if is_equal_approx(technique.barrier_thorns, 1.0) else " x%s" % _number(technique.barrier_thorns)))
		if technique.barrier_burst > 0.0:
			parts.append("rotto, scoppia (danno x%s)" % _number(technique.barrier_burst))
	# Aria e Fulmine (passo M26).
	if technique.trail_seconds > 0.0:
		parts.append("lascia una scia che %s (%s s)" % [STATE_WORDS.get(technique.type.element_state, "resta"), _number(technique.trail_seconds)])
	if technique.end_burst > 0.0:
		var burst: String = "all'arrivo" if technique.effect == TechniqueData.Effect.DASH else "in fondo"
		var what: PackedStringArray = PackedStringArray()
		if technique.end_burst_damage > 0.0:
			what.append("scoppia (danno x%s)" % _number(technique.end_burst_damage))
		if technique.end_burst_push > 0.0:
			what.append("spinge via chi è attorno")
		if what.is_empty():
			what.append("una folata che %s chi è attorno" % STATE_WORDS.get(technique.type.element_state, "colpisce"))
		parts.append("%s %s" % [burst, " e ".join(what)])
	if technique.push_to_axis:
		parts.append("spinge di lato e ammucchia")
	if technique.chain_split:
		parts.append("si divide in due catene")
	if technique.chain_farthest:
		parts.append("salta al più lontano")
	if technique.seeks_charged:
		parts.append("i fulmini cadono sui carichi")
	if technique.charged_recharge:
		parts.append("se prende un carico, si ricarica subito")
	if technique.vortex_state and not technique.pulls_to_self:
		parts.append("finché dura %s chi è dentro" % STATE_WORDS.get(technique.type.element_state, "tiene"))
	# Le evocazioni (passo M25).
	if technique.summon_count > 0:
		if technique.summon_big > 0.0:
			parts.append("una creatura grande per %s s: il morso prende tutti quelli vicini (danno x%d)" % [_number(technique.duration), technique.summon_count])
		else:
			parts.append("%d creature per %s s: mordono ogni %s s" % [technique.summon_count, _number(technique.duration), _number(technique.summon_bite_seconds)])
			if technique.summon_multiply:
				parts.append("un nemico ucciso ne fa nascere un'altra (fino a %d)" % maxi(technique.summon_max, technique.summon_count))
		if technique.tamer_life_cost > 0.0:
			parts.append("costa il %s%% della vita al domatore" % _number(technique.tamer_life_cost * 100.0))
		if technique.summon_burst > 0.0:
			parts.append("sparendo scoppiano (danno x%s)" % _number(technique.summon_burst))
	# La Corruzione (passo M28): Wither, il prezzo di Blight e di Grave Burst,
	# Bloodlust, il Finale di Contagion.
	if technique.max_hp_damage > 0.0:
		parts.append("toglie il %s%% della vita massima (%s%% sugli élite)" % [_number(technique.max_hp_damage * 100.0), _number(technique.elite_max_hp_damage * 100.0)])
	if technique.tamer_life_cost > 0.0 and technique.summon_count <= 0:
		parts.append("costa il %s%% della vita al domatore" % _number(technique.tamer_life_cost * 100.0))
	if technique.haste_fraction > 0.0 and technique.haste_seconds > 0.0:
		if technique.effect == TechniqueData.Effect.DAMAGE_AND_BURN:
			parts.append("chi è dentro corre il %d%% più in fretta" % roundi(technique.haste_fraction * 100.0))
		else:
			parts.append("chi sopravvive corre il %d%% più in fretta per %s s" % [roundi(technique.haste_fraction * 100.0), _number(technique.haste_seconds)])
	if technique.tamer_damage_taken > 0.0:
		parts.append("intanto il domatore prende il %d%% di danno in più" % roundi(technique.tamer_damage_taken * 100.0))
	if technique.kill_heal > 0.0:
		parts.append("finita, il domatore recupera il %s%% della vita per ogni nemico ucciso" % _number(technique.kill_heal * 100.0))
	if technique.life_share_corrupted > 1.0:
		parts.append("ai corrotti toglie x%s" % _number(technique.life_share_corrupted))
	if technique.passes_states > 0.0:
		parts.append("passa ai vicini tutti gli stati del primo, al %d%%" % roundi(technique.passes_states * 100.0))
	if technique.return_seconds > 0.0 and technique.shape == TechniqueData.Shape.LINE:
		parts.append("dopo %s s torna indietro e colpisce ancora (%d%% del danno)" % [_number(technique.return_seconds), roundi(technique.return_share * 100.0)])
	elif technique.return_seconds > 0.0:
		parts.append("due giri: colpisce due volte" + ("" if is_equal_approx(technique.return_growth, 1.0) else ", il secondo largo x%s" % _number(technique.return_growth)))
	if technique.reopens_seconds > 0.0:
		parts.append("riapre le ferite: chi brucia o è in un'area che fa danno ne prende subito %s s" % _number(technique.reopens_seconds))
	if technique.renews_states:
		parts.append("gli stati che il nemico ha ripartono da capo")
	if technique.stretches_states > 0.0:
		parts.append("tutti i suoi stati durano x%s (al massimo %s s)" % [_number(technique.stretches_states), _number(technique.stretch_max)])
	if technique.ignores_resistance:
		parts.append("la resistenza non conta")
	if technique.feed_seconds > 0.0:
		parts.append("ogni nemico finito le fa restare %s s in più (al massimo %s)" % [_number(technique.feed_seconds), _number(technique.feed_max)])
	if technique.chain_source_hit > 0.0:
		parts.append("chi lascia saltando prende un colpo")
	# Metallo (passo M27).
	if technique.caltrop_seconds > 0.0 and technique.caltrop_damage > 0.0:
		parts.append("lascia triboli lungo il percorso (%s s)" % _number(technique.caltrop_seconds))
	if technique.stop_state_radius > 0.0:
		parts.append("all'arrivo %s chi è attorno" % STATE_WORDS.get(technique.element_state(), "colpisce"))
	if technique.skewer > 0.0:
		parts.append("si ferma sul primo élite che incontra: danno x%s" % _number(technique.skewer))
	if technique.wire_delay > 0.0:
		parts.append("dopo %s s" % _number(technique.wire_delay))
	parts.append_array(_two_parts(technique))
	if technique.guard_slow > 0.0:
		parts.append("%s più lento del %d%%" % ["se lo dai al domatore, cammina" if technique.helps_ally() else "il domatore è", roundi(technique.guard_slow * 100.0)])
	if technique.execute_below > 0.0:
		parts.append("finisce chi resta sotto il %d%% della vita (élite: %d%%)" % [roundi(technique.execute_below * 100.0), roundi(technique.execute_elite_below * 100.0)])
	if technique.execute_weakened > 0.0:
		parts.append("indebolito: sotto il %d%% (élite: %d%%)" % [roundi(technique.execute_weakened * 100.0), roundi(technique.execute_elite_weakened * 100.0)])
	if technique.weakest_target:
		parts.append("colpisce chi ha meno vita")
	if technique.wire_cross_degrees > 0.0:
		parts.append("due fili incrociati")
	parts.append("ricarica %s s" % _number(technique.cooldown * LinkRules.gem_factor(gem, "cooldown")))
	return " · ".join(parts)


# La seconda metà delle mosse a due scheletri, coi suoi massimi.
static func _two_parts(technique: TechniqueData) -> PackedStringArray:
	var parts: PackedStringArray = PackedStringArray()
	if technique.flame_uses > 0:
		var burn: String = "brucia anche lei" + ("" if is_equal_approx(technique.flame_share, 1.0) else ", x%s" % _number(technique.flame_share))
		parts.append(("la prossima mossa di un altro mostro che ferisce %s" if technique.flame_uses == 1 else "le prossime " + str(technique.flame_uses) + " mosse di altri mostri che feriscono: ognuna %s") % burn)
	if technique.sharpens():
		var who: String = "affila sé stesso" if technique.sharpen_self else ("affila il compagno più vicino" if technique.sharpen_count == 1 else "affila i %d compagni più vicini" % technique.sharpen_count)
		parts.append("%s per %s s: i suoi colpi non sentono le resistenze" % [who, _number(technique.duration)])
	if technique.reaps != TechniqueData.Reap.NONE:
		var each: String = _number(technique.reap_each * 100.0)
		var most: String = _number(technique.reap_max * 100.0)
		var prey: String = {TechniqueData.Reap.FALLEN: "nemico a terra calpestato", TechniqueData.Reap.OVER_THINGS: "nemico sopra una cosa della squadra", TechniqueData.Reap.CORRUPTED: "corrotto, che smette di esserlo",
				TechniqueData.Reap.WEAKENED: "indebolito", TechniqueData.Reap.ARMOR_BROKEN: "nemico con l'armatura rotta"}[technique.reaps]
		match technique.reap_gift:
			TechniqueData.ReapGift.NEXT_STRONGER:
				parts.append("ogni %s: la prossima mossa di un compagno che ferisce vale +%s%% (al massimo +%s%%)" % [prey, each, most])
			TechniqueData.ReapGift.FASTER_FOCUS:
				parts.append("ogni %s: il Focus torna il %s%% più in fretta (al massimo +%s%%) per %s s" % [prey, each, most, _number(technique.duration)])
			TechniqueData.ReapGift.SPLINTERS:
				parts.append("da ogni %s cadono schegge, al massimo %d mucchi: per %s s %s a ogni passo lì sopra" % [prey, roundi(technique.reap_max), _number(technique.shed_seconds), _number(technique.shed_damage)])
			TechniqueData.ReapGift.SPLINTERS_FLY:
				parts.append("da ogni %s volano schegge sui vicini: %s danni (al massimo %d volte)" % [prey, _number(technique.shed_damage), roundi(technique.reap_max)])
			TechniqueData.ReapGift.HASTE_ALL, TechniqueData.ReapGift.HASTE_MONSTERS:
				var all: String = "squadra e domatore più veloci" if technique.reap_gift == TechniqueData.ReapGift.HASTE_ALL else "mostri più veloci"
				parts.append("ogni %s: %s, +%s%% l'uno (al massimo +%s%%) per %s s" % [prey, all, each, most, _number(technique.duration)])
			_:
				var cured: String = {TechniqueData.ReapGift.HEAL_WORST: "a chi sta peggio", TechniqueData.ReapGift.HEAL_TAMER: "al domatore", TechniqueData.ReapGift.HEAL_MONSTER: "al mostro ferito peggio"}[technique.reap_gift]
				parts.append("ogni %s: +%s%% di vita %s (al massimo +%s%%)" % [prey, each, cured, most])
	if technique.refills_mark > 0:
		parts.append("lascia una pozza per %s s: chi ci sta sopra ha sempre il segno %s, anche dopo una reazione (fino a %d a testa)" % [_number(technique.duration), "dell'ultimo elemento che l'ha toccata" if technique.pool_learns else "dell'Acqua", technique.refills_mark])
	if technique.takes_charge > 0.0:
		parts.append("prende le cariche vicine%s: +%s%% di vita l'una (fino a +%s%%)" % [" e delle batterie dei compagni" if technique.takes_mates else "", _number(technique.takes_charge * 100.0), _number(technique.takes_max * 100.0)])
		if technique.quickens > 0.0:
			parts.append("con %d o più le sue mosse sono pronte %s s prima" % [technique.quickens_from, _number(technique.quickens)])
	if technique.bait_seconds > 0.0:
		parts.append("%s: per %s s gli altri attaccano lui, e se cade restano fermi un attimo (un élite no)" % ["segna il nemico più vicino e quello dopo, che si attaccano fra loro" if technique.bait_pair else "segna il nemico più vicino", _number(technique.bait_seconds)])
	if technique.chews_seconds > 0.0:
		parts.append("glielo mangia: per %s s lo lasciano i suoi attacchi base" % _number(technique.chews_seconds))
	if technique.rolls_on > 0.0:
		parts.append("se chi è nel mezzo è sbilanciato, il masso rotola sul nemico dopo")
	if technique.drags_slowed:
		parts.append("i rallentati li porta con sé fino in fondo")
	if technique.ferries_states:
		parts.append("gli stati del primo passano anche all'ultimo della fila")
	if technique.carries_things:
		parts.append("porta con sé le cose della squadra che tocca: %s" % ("tornano dal domatore" if technique.carries_home else "si fermano in fondo"))
	if technique.swaps_out:
		parts.append("colpisce un nemico ed esce: entra gratis chi è in riserva")
		if technique.swap_boost > 0.0:
			parts.append("la prima mossa di chi entra vale +%d%%" % roundi(technique.swap_boost * 100.0))
		if technique.swap_recharge_times > 1.0:
			parts.append("il cambio si ricarica in x%s" % _number(technique.swap_recharge_times))
	return parts


## Come comincia la frase del duello (anche quella delle gemme): la fascia di
## scelta la riconosce da qui fra le note di una mossa.
const DUEL_PREFIX: String = "Nel duello"


## La frase su cosa fa la mossa nel duello col boss ("" se non ha una sua
## versione): si legge dove si sceglie una mossa, per farsi la squadra pensando
## anche al finale.
static func duel_line(technique: TechniqueData) -> String:
	var data: DuelMoveData = technique.duel if technique.duel != null else technique.source_file().duel
	if data == null or data.text.is_empty():
		return ""
	var line: String = "%s: %s" % [DUEL_PREFIX, data.text]
	# Chi prepara non chiude (docs/PIANO_CLASSI.md, sezione 2).
	if DUEL_CONFIG.preparations and data.opening != null:
		line = "%s · %s" % [line.trim_suffix("."), ("chiude se un compagno lo lascia %s" if data.closes_with_companion() else "lo lascia %s") % data.opening.display_name]
	# Come aiuta quando è il boss ad attaccare (docs/PIANO_INTERVENTI.md).
	if DUEL_CONFIG.interventions and data.intervention != null:
		line = "%s · se attacca il boss: %s" % [line.trim_suffix("."), data.intervention.style_name().to_lower()]
	return line


## Cosa fa la mossa quando è il boss ad attaccare, per intero ("" se niente):
## va dove c'è posto, come sul poster della scelta della squadra.
static func help_line(technique: TechniqueData) -> String:
	var data: DuelMoveData = technique.duel if technique.duel != null else technique.source_file().duel
	if DUEL_CONFIG.interventions and data != null and data.attack_only:
		return "Se attacca il boss: non si usa in difesa."
	if not DUEL_CONFIG.interventions or data == null or data.intervention == null:
		return ""
	return "Se attacca il boss, %s: %s" % [data.intervention.style_name().to_lower(), data.intervention.text]


## Il carattere della mossa ("Detonatore · se è l'ultima, ...") e, se ha una
## gemma, su una seconda riga la gemma col suo prezzo ("" se non c'è niente).
static func character_line(technique: TechniqueData, gem: MoveGemData = null) -> String:
	var lines: PackedStringArray = PackedStringArray()
	if technique.character != null:
		lines.append(_character_words(technique.character))
	if gem != null:
		# Doppia natura dice qual è il secondo carattere.
		var gives: String = gem.text if gem.second == null else "anche %s" % _character_words(gem.second)
		lines.append("%s: %s · %s" % [gem.display_name, gives, gem.price_text])
	return "\n".join(lines)


## La statistica che la mossa fa crescere a ogni livello ("" col sistema nuovo
## spento): si legge dove si sceglie una mossa.
static func trains_line(technique: TechniqueData) -> String:
	return "Allena %s" % MonsterData.STAT_NAMES[technique.source_file().trains] if STATS_CONFIG.wide_scale else ""


## La stessa cosa in piccolo, da mettere accanto al nome di una mossa.
static func trains_short(technique: TechniqueData) -> String:
	return "allena %s" % MonsterData.STAT_SHORT[technique.source_file().trains] if STATS_CONFIG.wide_scale else ""


# La riserva del mostro: quanta ne spende e cosa ne ricava, e le regole di Heatseeker.
static func _gauge_parts(technique: TechniqueData) -> PackedStringArray:
	var parts: PackedStringArray = PackedStringArray()
	if technique.seeks_burning > 0.0:
		parts.append("va da sola su chi brucia di più; se nessuno brucia non parte")
	if technique.drinks_burn > 0.0:
		parts.append("spegne chi prende, e ognuno lo scalda")
	if technique.burn_head_start > 0:
		parts.append("chi prende brucia già forte")
	if technique.blows_behind:
		parts.append("getti all'indietro, verso il domatore")
	if technique.second_eye:
		parts.append("un altro uguale va su chi guarda l'altro occhio")
	if technique.gauge_over_seconds > 0.0:
		parts.append("+%s, anche oltre il massimo per %s s; la prossima mossa che la usa la spende tutta" % [_number(technique.gauge_gain), _number(technique.gauge_over_seconds)])
	if technique.gauge_text != "":
		var gains: PackedStringArray = PackedStringArray()
		for gain: Array in [["danno", technique.gauge_damage_bonus], ["area", technique.gauge_area_bonus], ["durata", technique.gauge_seconds_bonus]]:
			if gain[1] > 0.0:
				gains.append("%s +%d%%" % [gain[0], roundi(gain[1] * 100.0)] if technique.gauge_per_unit else "%s x%s" % [gain[0], _number(1.0 + gain[1])])
		var each: String = (": per ognuna " if technique.gauge_text.contains("tutte ") else ": per ognuno ") if technique.gauge_per_unit else ": al massimo "
		parts.append(technique.gauge_text + (each + " e ".join(gains) if not gains.is_empty() else ""))
	if technique.scrap_seconds > 0.0:
		parts.append("i pezzi restano a terra %s s" % _number(technique.scrap_seconds))
	if technique.prey_damage > 0.0:
		parts.append("cadendo prendono danno x%s" % _number(technique.prey_damage))
	if technique.prey_focus > 0.0:
		parts.append("ognuna ridà %s Focus, mai più del costo" % _number(technique.prey_focus))
	if technique.recall_damage > 0.0:
		parts.append("richiama i pezzi a terra: feriscono chi attraversano (%s)" % _number(technique.recall_damage))
	return parts


## Com'è un mostro nel sistema nuovo: la sua indole e le due statistiche più
## alte ("" se spento o senza valori).
static func nature_line(data: MonsterData) -> String:
	if not STATS_CONFIG.wide_scale or data.values == null:
		return ""
	var order: Array = Array(MonsterData.STAT_ORDER)
	# A pari valore resta l'ordine in cui si mostrano: se no la frase cambierebbe da una volta all'altra.
	order.sort_custom(func(a: int, b: int) -> bool:
		var gap: int = data.values.value(a as MonsterData.Stat) - data.values.value(b as MonsterData.Stat)
		return gap > 0 or gap == 0 and MonsterData.STAT_ORDER.find(a) < MonsterData.STAT_ORDER.find(b))
	return "Indole: %s · forte in %s %d e %s %d" % [MonsterData.STAT_SHORT[data.values.nature],
			MonsterData.STAT_SHORT[order[0]], data.values.value(order[0]), MonsterData.STAT_SHORT[order[1]], data.values.value(order[1])]


## Tutto quello che si legge di una mossa dove la si sceglie, oltre ai numeri:
## cosa allena e il carattere, la gemma e la frase del duello, una per riga.
static func notes(technique: TechniqueData, gem: MoveGemData = null) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var first: String = character_line(technique, gem)
	if trains_line(technique) != "":
		first = trains_line(technique) + (" · " + first if first != "" else "")
	for line: String in [first, duel_line(technique)]:
		if not line.is_empty():
			lines.append(line)
	return "\n".join(lines)


static func _character_words(character: MoveCharacterData) -> String:
	return "%s · %s, %s" % [character.display_name, character.when_text, character.text]


# "il 10%", ma "l'8%" e "l'11%".
static func _share(part: float) -> String:
	var whole: int = roundi(part * 100.0)
	return "%s%d%%" % ["l'" if whole == 8 or whole == 11 or (whole >= 80 and whole < 90) else "il ", whole]


static func _number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value
