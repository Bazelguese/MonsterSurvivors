class_name ZonesMapFacts
extends RefCounted
## Dallo stato della partita all'elenco di ciò che si può guardare sulla mappa, con le sue scritte.
## Un'informazione nuova della mappa è una riga qui: la prova (test_zones_map) la va a cercare.

const T := ZonesMapThing.Tone
const COLUMN_COLOR: Color = Color(0.78, 0.55, 1.0)
const FUGITIVE_COLOR: Color = Color(1.0, 0.68, 0.34)
## Quello che resta in giro, contato: uno, tanti (nell'ordine di ZonesErrandData.Kind).
const LEFT_NAMES: Array[Array] = [["branco in fuga", "branchi in fuga"], ["élite vagante", "élite vaganti"], ["vena da spezzare", "vene da spezzare"], ["pietra dormiente", "pietre dormienti"], ["passaggio «Vai tu!»", "passaggi «Vai tu!»"]]


static func all(s: ZonesMapState) -> Array[ZonesMapThing]:
	var things: Array[ZonesMapThing] = []
	for k: int in s.config.strongholds.size():
		things.append(_place(s, k))
	things.append(_lair(s))
	for place: StrongholdData in s.config.quiet_places():
		var quiet: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.QUIET, place.center, place.display_name, "Nessun esercito", place.landmark)
		quiet.say(place.trick.hint, T.FAINT)
		things.append(quiet)
	if s.event != null:
		things.append(_event(s))
	for k: int in s.altars.size():
		if ZonesAltars.is_unused(s.altars[k]):
			var altar: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.ALTAR, s.altars[k].at, "Altare", "Ti aspetta", k)
			altar.say("Scegli un cimelio fra tre: non scade")
			things.append(altar)
	for k: int in mini(s.errand_spots.size(), s.errands_done.size()):
		if s.errands_done[k] == 0:
			things.append(_errand(s, k))
	for k: int in s.marcher_centers.size():
		if s.marcher_kinds[k] != ZonesWar.Kind.PATROL:
			things.append(_march(s, k))
	if s.has_storm():
		var storm: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.STORM, s.storm_at, "Temporale", "Esperienza doppia sotto le nuvole")
		storm.say("Cadono fulmini, segnati a terra prima")
		storm.say("Va lungo la linea tratteggiata", T.FAINT)
		things.append(storm)
	if s.config.quarter != null:
		var quarter: ZonesQuarterData = s.config.quarter
		var part: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.QUARTER, quarter.area.get_center(), quarter.display_name, "Tutto il quarto %s" % quarter.side())
		part.lead_color = quarter.color.lightened(0.3)
		part.say(quarter.hint)
		part.say(quarter.cost)
		things.append(part)
	things.append(_relics(s))
	return things


## Cosa resta in giro, contato: [quante, come si scrive, di che genere], una riga per genere.
static func left(s: ZonesMapState) -> Array[Array]:
	var rows: Array[Array] = []
	if s.errands_done.is_empty():
		return rows
	for kind: ZonesErrandData in s.config.errand_kinds:
		var count: int = 0
		for k: int in s.errands_done.size():
			count += 1 if s.config.errands[k].kind == kind.kind and s.errands_done[k] == 0 else 0
		rows.append([count, "%d %s" % [count, LEFT_NAMES[kind.kind][0 if count == 1 else 1]], kind])
	return rows


## Chiusa: quante ne mancano. Aperta: quanta vita ha il boss adesso.
static func lair_state(s: ZonesMapState) -> String:
	if s.lair_open:
		return "Aperta, il boss ha %d di vita" % roundi(s.config.boss.max_hp * s.boss_life)
	var more: int = s.config.lair_opens_at - s.freed.count(1)
	return "Chiusa: libera %s" % ("una roccaforte" if more == 1 else "%d roccaforti" % more)


## L'arena cambiata di una roccaforte ("" = com'era).
static func ground_line(s: ZonesMapState, k: int) -> String:
	if not s.grounds.has(k):
		return ""
	return "%s, nemici con il %d%% di vita in meno" % [s.grounds[k].display_name, roundi(s.config.strongholds[k].obstacle.life_lost * 100.0)]


static func altar_line(waiting: int) -> String:
	return "Un altare ti aspetta" if waiting == 1 else "%d altari ti aspettano" % waiting


static func _place(s: ZonesMapState, k: int) -> ZonesMapThing:
	var place: StrongholdData = s.config.strongholds[k]
	var is_free: bool = s.freed[k] == 1
	var lead: String = "Libera"
	if not is_free:
		lead = "%s, vuota" % place.element.display_name if s.away.has(k) else "%s, %d nemici" % [place.element.display_name, s.armies[k]]
	var thing: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.PLACE, place.center, place.display_name, lead, k)
	if s.away.has(k) and not is_free:
		thing.say("L'esercito è alla tana: dentro c'è solo il guardiano")
	var said: String = "Se la liberi: %s. %s"
	if s.prizes[k] == ZonesPrizes.State.LIT:
		said = "Il premio ti aspetta dentro: %s. %s"
	if s.prizes[k] == ZonesPrizes.State.TAKEN:
		thing.say("Premio già preso: %s" % place.prize.display_name, T.OFF).icon = place.prize.draw_symbol.bind(0.5)
	else:
		thing.say(said % [place.prize.display_name, place.prize.sentence]).icon = place.prize.draw_symbol
	if k < s.obstacles.size() and s.obstacles[k] <= ZonesObstacles.State.CALLED and place.obstacle != null:
		thing.say("Rompi %s con %s. %s" % [place.obstacle.named, place.obstacle.keys(), _can(s.able(func(monster: MonsterData, _stage: int) -> bool: return place.obstacle.opens_to(monster)))]).icon = place.obstacle.draw_symbol
	var changed: String = ground_line(s, k)
	if not changed.is_empty():
		thing.say("L'arena è cambiata: %s" % changed)
	for altar: ZonesAltars.Altar in s.altars:
		if ZonesAltars.is_unused(altar) and place.depth(altar.at) <= 0.0:
			thing.say("Qui un altare ti aspetta: scegli un cimelio")
	thing.say(place.trick.hint, T.FAINT)
	return thing


static func _lair(s: ZonesMapState) -> ZonesMapThing:
	var sight: ZonesReveal.Sight = s.sight
	var known: bool = sight.portrait != null
	var thing: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.PLACES, ZonesMapThing.Look.LAIR, s.config.lair, "La tana", lair_state(s))
	if known:
		var face: ZonesMapThing.Line = thing.say("È la tana di %s: %s" % [sight.display_name, sight.element_names()])
		face.picture = sight.portrait
		face.tall = 104.0
	elif sight.elements.is_empty():
		thing.say("Chi c'è dentro non si sa ancora")
	else:
		thing.say("Non si sa chi c'è, ma un suo elemento è %s" % sight.element_names())
	if not sight.weak_to.is_empty():
		thing.say("È debole a %s" % sight.weak_names())
	if sight.notches > 0:
		thing.say("Squilibrio già preso: %d" % sight.notches)
	if not sight.rule.is_empty():
		thing.say("%s: %s" % [sight.rule, sight.rule_text])
	if not sight.attacks.is_empty():
		thing.say("Attacchi: %s. Speciale: %s" % [", ".join(sight.attacks), sight.special])
	if not sight.next.is_empty():
		thing.say("La prossima roccaforte libera dirà: %s" % sight.next, T.FAINT)
	return thing


static func _errand(s: ZonesMapState, k: int) -> ZonesMapThing:
	var errand: ZonesErrandData = s.config.errands[k]
	var thing: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.ERRAND, s.errand_spots[k], errand.display_name, "", k)
	match errand.kind:
		ZonesErrandData.Kind.VEIN:
			thing.title = errand.title()
		ZonesErrandData.Kind.STONE:
			thing.lead = errand.element.display_name
			thing.lead_color = errand.element.color.lightened(0.25)
		ZonesErrandData.Kind.PASSAGE:
			thing.title = errand.passage.display_name
			thing.lead = "Passaggio «Vai tu!»"
	if k == s.call:
		thing.say("Ti sta chiamando adesso")
	if errand.passage != null:
		thing.say("%s. %s" % [errand.passage.who, _can(s.able(errand.passage.fits))])
	else:
		thing.say(errand.hint)
	thing.say("Premio: %s" % _low(errand.gift()))
	if errand.is_double:
		thing.say("Vale doppio: è nel quarto infestato", T.FAINT)
	return thing


static func _event(s: ZonesMapState) -> ZonesMapThing:
	var show: ZonesEvents.Show = s.event
	var thing: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.EVENT, show.at, show.event.display_name, "Ancora %d secondi" % ceili(show.left))
	thing.lead_color = show.event.color.lightened(0.25)
	for text: String in s.event_lines:
		thing.say(text)
	return thing


static func _march(s: ZonesMapState, k: int) -> ZonesMapThing:
	var size: int = s.marcher_sizes[k]
	var thing: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.ABROAD, ZonesMapThing.Look.MARCH, s.marcher_centers[k], "Colonna in marcia", "%d nemici" % size, k)
	thing.lead_color = marcher_color(s.marcher_kinds[k])
	match s.marcher_kinds[k]:
		ZonesWar.Kind.FUGITIVES:
			thing.title = "Fuggiaschi"
			thing.lead = "Ancora %d" % size
			thing.say("Prendili in sella: se arrivano, un'altra roccaforte si rinforza")
		ZonesWar.Kind.RANKS:
			thing.title = "Esercito schierato"
			thing.say("È uscito di casa per difendere la tana")
		ZonesWar.Kind.WARRIORS:
			thing.title = "Esercito in guerra"
			thing.say("È uscito di casa per combattere altri corrotti")
		_:
			thing.say("Va a rinforzare una roccaforte")
	return thing


static func _relics(s: ZonesMapState) -> ZonesMapThing:
	var waiting: int = ZonesAltars.left(s.altars)
	var count: int = s.relics.size() + s.dimmed.size()
	var thing: ZonesMapThing = ZonesMapThing.of(ZonesMapThing.Group.RELICS, ZonesMapThing.Look.RELICS, s.tamer, "Cimeli", altar_line(waiting) if waiting > 0 else "Nessuno ancora" if count == 0 else "Uno con te" if count == 1 else "%d con te" % count)
	if count == 0 and waiting == 0:
		thing.say("Ogni guardiano battuto lascia un altare: lì ne scegli uno fra tre")
	for relic: RelicData in s.relics + s.dimmed:
		var is_off: bool = s.dimmed.has(relic)
		var line: ZonesMapThing.Line = thing.say("Rubato: torna alla prossima roccaforte libera" if is_off else relic.sentence, T.OFF if is_off else T.BODY)
		line.head = relic.display_name
		line.picture = relic.picture
		line.tall = 74.0
	return thing


static func marcher_color(kind: int) -> Color:
	return FUGITIVE_COLOR if kind == ZonesWar.Kind.FUGITIVES else COLUMN_COLOR


static func _can(names: PackedStringArray) -> String:
	if names.is_empty():
		return "Nessuno dei tuoi può"
	return "%s %s" % [ZonesReveal.listed(names), "può" if names.size() == 1 else "possono"]


static func _low(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)
