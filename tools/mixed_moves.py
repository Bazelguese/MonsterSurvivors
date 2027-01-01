#!/usr/bin/env python3
"""Le sedici mosse a due scheletri (docs/nuovo_sistema/mosse_a_due_scheletri.md e
mosse_miste_seconda_serie.md): due tipi di mossa insieme, tutti e due più deboli dei puri. Numeri, frasi, alterazioni e chi le impara si
cambiano nelle tabelle qui sotto e si rilancia

    python3 tools/mixed_moves.py            scrive i file
    python3 tools/mixed_moves.py --check    controlla e basta

Scrive le mosse in data/moves/, le versioni da duello in data/duel_moves/ e le righe
delle liste dei mostri. Tiene quello che scrivono gli altri strumenti (disegni, trains,
apertura). I numeri sono segnaposto. Ci sono anche le mosse di corpo nuove che sono pure (Bodyguard, Head-On, Shriek): si scrivono allo stesso modo.
"""
import re
import sys

from common_moves import ROOT, SHEETS, enum_of, kept, kinds_of, value

LINE, CIRCLE, CONE, NO_AIM = 0, 1, 2, 3
MULTIPLY, SET = 0, 3
SHAPE, STRONGER, FINALE, TRAIL, TRADE = 0, 1, 2, 3, 4
CLAWS, WINGS, SHELL_PART, HORNS, VOICE, BEAK, STING = 2, 4, 6, 8, 9, 10, 11
PHYSICAL = 1
# Gesti: servono per l'elenco dei gesti di ogni elemento e per la famiglia nel duello.
POINT, DASH, LONG_LINE, CONE_GESTURE, RING, SINGLE = 1, 3, 4, 5, 6, 7
# Cosa raccoglie (TechniqueData.Reap) e cosa ne fa (ReapGift).
FALLEN, OVER_THINGS, CORRUPTED, WEAKENED, ARMOR_BROKEN = 1, 2, 3, 4, 5
HASTE_ALL, HASTE_MONSTERS, HEAL_WORST, HEAL_TAMER, HEAL_MONSTER, NEXT_STRONGER, FASTER_FOCUS, SPLINTERS, SPLINTERS_FLY = range(9)

# File: (nome, elemento o "body", gesto, carattere, numeri, alterazione (id, famiglia,
# nome breve, frase, cambi)).
# Il disegno che una mossa prende con la sua alterazione, quando cambia forma.
ALTERED_SHEETS = {"lightning/live_wire": "live_ring"}
MOVES = {
    "fire/pass_the_torch": ("Pass the Torch", "fire", POINT, "helper", dict(
        shape=CIRCLE, attack_range=4.5, radius=1.2, single_target=True, damage=9.0, cooldown=5.0, flame_uses=1,
        effect="DAMAGE"),
        ("both", TRADE, "due compagni, metà fuoco", "Il fuoco passa ai due compagni dopo, ma brucia la metà.",
         [("flame_uses", SET, 2.0), ("flame_share", SET, 0.5)])),
    "metal/whetstone": ("Whetstone", "metal", RING, "helper", dict(
        damage_class=PHYSICAL, shape=NO_AIM, radius=2.6, damage=7.0, cooldown=9.0, duration=8.0, sharpen_count=1,
        effect="DAMAGE"),
        ("self", TRADE, "affila sé stesso", "Affila chi la usa invece del compagno.", [("sharpen_self", SET, 1.0)])),
    "body/stampede": ("Stampede", "earth", DASH, "snowball", dict(
        body_part=CLAWS, shape=LINE, attack_range=8.0, width=2.0, damage=10.0, cooldown=9.0, dash_speed=26.0,
        duration=6.0, reaps=FALLEN, reap_gift=HASTE_ALL, reap_each=0.03, reap_max=0.3, effect="DASH"),
        ("monsters", TRADE, "solo i mostri, il doppio", "La rincorsa vale solo per i mostri, ma è il doppio.",
         [("reap_gift", SET, float(HASTE_MONSTERS)), ("reap_each", MULTIPLY, 2.0), ("reap_max", MULTIPLY, 2.0)])),
    "nature/taproot": ("Taproot", "nature", POINT, "sap", dict(
        shape=CIRCLE, attack_range=10.0, radius=2.2, damage=8.0, cooldown=8.0, reaps=OVER_THINGS, reap_gift=HEAL_WORST,
        reap_each=0.01, reap_max=0.08, effect="DAMAGE"),
        ("tamer", TRADE, "solo il domatore, x1.5", "La vita va solo al domatore, ma una volta e mezza.",
         [("reap_gift", SET, float(HEAL_TAMER)), ("reap_each", MULTIPLY, 1.5), ("reap_max", MULTIPLY, 1.5)])),
    "corruption/bloodletting": ("Bloodletting", "corruption", CONE_GESTURE, "harvest", dict(
        damage_class=PHYSICAL, shape=CONE, attack_range=3.2, angle_degrees=120.0, damage=9.0, cooldown=8.0,
        reaps=CORRUPTED, reap_gift=HEAL_TAMER, reap_each=0.015, reap_max=0.12, effect="DAMAGE"),
        ("monster", TRADE, "cura il mostro ferito peggio", "La vita va al mostro ferito peggio invece che al domatore.",
         [("reap_gift", SET, float(HEAL_MONSTER))])),
    "lightning/live_wire": ("Live Wire", "lightning", LONG_LINE, "pivot", dict(
        leaves_element_state=True, shape=LINE, attack_range=8.0, width=0.7, radius=3.0, damage=5.0, cooldown=5.0,
        duration=6.0, ground_state_only=True, effect="DAMAGE_AND_BURN"),
        ("ring", SHAPE, "un cerchio attorno al mostro", "Il filo fa un cerchio attorno al mostro invece di una linea.",
         [("shape", SET, float(NO_AIM))])),
    "water/flotsam": ("Flotsam", "water", LONG_LINE, "hook", dict(
        shape=LINE, attack_range=8.0, width=3.0, damage=8.0, cooldown=8.0, carries_things=True, effect="DAMAGE"),
        ("home", TRADE, "le riporta dal domatore", "L'onda torna indietro e porta le cose vicino al domatore.",
         [("carries_home", SET, 1.0)])),
    "body/hit_and_run": ("Hit and Run", "fire", SINGLE, "closer", dict(
        body_part=CLAWS, other_body_part=WINGS, shape=CIRCLE, attack_range=8.0, radius=1.5, single_target=True,
        damage=16.0, cooldown=7.0, dash_speed=26.0, swaps_out=True, effect="LEAP_AND_BURN"),
        ("boost", TRADE, "chi entra colpisce più forte", "La prima mossa di chi entra vale il 40% in più, ma il cambio si ricarica in una volta e mezza.",
         [("swap_boost", SET, 0.4), ("swap_recharge_times", SET, 1.5)])),
    "body/bodyguard": ("Bodyguard", "no_element", RING, "helper", dict(
        body_part=SHELL_PART, shape=NO_AIM, damage=0.0, cooldown=12.0, duration=5.0, guard_share=0.5, guards_in_person=True, leaves_mark=False,
        effect="SHIELD"),
        ("shove", TRAIL, "respinge chi colpisce", "Mentre protegge, chi colpisce il domatore viene spinto via.", [("answers_push", SET, 2.0)])),
    "body/head_on": ("Head-On", "fire", SINGLE, "domino", dict(
        damage_class=PHYSICAL, body_part=HORNS, shape=CIRCLE, attack_range=4.5, radius=1.2, single_target=True, damage=13.0, cooldown=4.5,
        dash_speed=28.0, charges=True, charging_multiplier=2.0, effect="LEAP_AND_BURN"),
        ("clash", TRADE, "ferma l'attacco, ma si fa male", "Lo scontro ferma l'attacco dell'élite, ma costa al mostro il 10% della vita.",
         [("stops_attack", SET, 1.0), ("self_harm", SET, 0.1)])),
    "body/shriek": ("Shriek", "no_element", RING, "opener", dict(
        body_part=VOICE, shape=NO_AIM, radius=4.8, damage=0.0, cooldown=10.0, stun_seconds=1.5, leaves_mark=False, effect="STUN"),
        ("scare", TRADE, "scappano invece di fermarsi", "I nemici scappano terrorizzati invece di fermarsi.",
         [("stun_seconds", SET, 0.0), ("terror_seconds", SET, 2.5)])),
    "body/hoist": ("Hoist", "no_element", SINGLE, "pivot", dict(
        body_part=HORNS, shape=CIRCLE, attack_range=5.0, radius=2.0, damage=0.0, cooldown=13.0, hurl_range=9.0, hurl_falls=2, leaves_mark=False, effect="KNOCKBACK"),
        ("onto", TRADE, "stordisce chi sta sotto", "Lo lancia sugli altri nemici, e chi sta sotto resta stordito.",
         [("hurl_stun", SET, 2.0), ("hurl_radius", SET, 1.8)])),
    "body/pinpoint": ("Pinpoint", "no_element", SINGLE, "hook", dict(
        body_part=BEAK, other_body_part=STING, damage_class=PHYSICAL, shape=CIRCLE, attack_range=8.0, radius=1.2, damage=16.0, cooldown=4.5, single_target=True, ignores_resistance=True, effect="DAMAGE"),
        ("chink", TRADE, "più forte su chi resiste", "Fa il 60% di danno in più a chi resiste, e il 25% in meno a tutti gli altri.",
         [("resisted_bonus", SET, 0.6), ("damage", MULTIPLY, 0.75)])),
}
# A chi va una mossa per la squadra: chiunque sia in piedi, domatore compreso.
STANDING = 3
FOR_ALLY = dict(leaves_mark=False, shape=NO_AIM, ally_target=STANDING)
# La seconda serie: una per elemento, attorno al suo stato.
MOVES |= {
    "fire/backdraft": ("Backdraft", "fire", RING, "helper", dict(
        leaves_element_state=True, shape=NO_AIM, radius=5.5, damage=0.0, cooldown=9.0, knockback_distance=4.5, pull_in=True,
        pull_gap=1.0, never_fells=True, effect="KNOCKBACK"),
        ("away", TRADE, "li tira dove scegli", "Invece di tirarli a sé, li tira verso il punto che scegli.",
         [("shape", SET, float(CIRCLE)), ("attack_range", SET, 9.0)])),
    "water/flash_flood": ("Flash Flood", "water", CONE_GESTURE, "helper", dict(
        shape=LINE, attack_range=6.5, width=3.4, damage=6.0, cooldown=9.0, duration=6.0, refills_mark=3, effect="DAMAGE_AND_BURN"),
        ("learns", TRADE, "prende l'ultimo elemento", "La pozza prende il segno dell'ultimo elemento che la tocca, invece di restare d'Acqua.",
         [("pool_learns", SET, 1.0)])),
    "earth/mud_pack": ("Mud Pack", "earth", RING, "sap", FOR_ALLY | dict(
        heal_fraction=0.1, cooldown=14.0, duration=8.0, guard_share=0.5, shield_hits=1, answers_state=True, answer_radius=2.2,
        effect="SHIELD"),
        ("thick", TRADE, "regge due colpi, non cura", "La crosta regge due colpi, ma non cura.",
         [("shield_hits", SET, 2.0), ("heal_fraction", SET, 0.0)])),
    "nature/nectar_theft": ("Nectar Theft", "nature", CONE_GESTURE, "helper", dict(
        shape=CONE, attack_range=4.5, angle_degrees=90.0, damage=7.0, cooldown=5.0, reaps=WEAKENED, reap_gift=NEXT_STRONGER,
        reap_each=0.1, reap_max=0.4, effect="DAMAGE"),
        ("tamer", TRADE, "la forza va al Focus", "La forza va al domatore: per qualche secondo il Focus torna più in fretta.",
         [("reap_gift", SET, float(FASTER_FOCUS)), ("reap_each", SET, 0.25), ("reap_max", SET, 1.0), ("duration", SET, 6.0)])),
    "air/crosswind": ("Crosswind", "air", RING, "pivot", FOR_ALLY | dict(
        cooldown=14.0, duration=5.0, guard_share=1.0, shield_hits=3, answers_state=True, effect="SHIELD"),
        ("all", TRADE, "tutti i mostri, un colpo a testa", "Protegge tutti i mostri invece di uno, ma ferma un colpo solo a testa.",
         [("guards_squad", SET, 1.0), ("ally_target", SET, 0.0), ("shield_hits", SET, 1.0)])),
    "lightning/jump_start": ("Jump Start", "lightning", RING, "sap", FOR_ALLY | dict(
        heal_fraction=0.08, cooldown=14.0, takes_charge=0.03, takes_max=0.15, takes_radius=5.0, quickens=3.0, effect="MEND"),
        ("mates", TRADE, "anche dai compagni", "Prende la carica anche dai compagni che ce l'hanno, come la batteria del lemure.",
         [("takes_mates", SET, 1.0)])),
    "metal/shrapnel": ("Shrapnel", "metal", POINT, "snowball", dict(
        damage_class=PHYSICAL, shape=CIRCLE, attack_range=7.0, radius=2.0, damage=11.0, cooldown=8.0, reaps=ARMOR_BROKEN,
        reap_gift=SPLINTERS, reap_each=1.0, reap_max=5.0, shed_seconds=6.0, shed_radius=0.9, shed_damage=3.0, effect="DAMAGE"),
        ("fly", TRADE, "le schegge volano sui vicini", "Le schegge volano subito sui vicini, invece di restare a terra.",
         [("reap_gift", SET, float(SPLINTERS_FLY))])),
    "corruption/scapegoat": ("Scapegoat", "corruption", SINGLE, "pivot", dict(
        leaves_element_state=True, shape=CIRCLE, attack_range=8.0, radius=1.5, single_target=True, damage=0.0, cooldown=12.0,
        corrupt_seconds=6.0, bait_seconds=6.0, bait_radius=4.5, bait_pause=1.0, never_fells=True, effect="DAMAGE"),
        ("pair", TRADE, "due, uno contro l'altro", "Segna due nemici: si attaccano fra loro.", [("bait_pair", SET, 1.0)])),
}

# Nel duello: peso, ruolo, coreografia, frase intera, riga della lista, campi, effetti.
LIGHT, MEDIUM = 0, 1
PREPARE, PUSH = 0, 1
BURN, SLOW, UNBALANCED, STATE_WEAKENED, CONFUSED, CHARGED, STATE_ARMOR, STATE_CORRUPTED = 1, 2, 3, 4, 5, 6, 7, 8
# Le condizioni (DuelMoveBonus.When).
IF_UNBALANCED, IF_WEAKENED, IF_CHARGED, IF_ARMOR = 2, 3, 5, 6
# Le etichette degli interventi (DuelIntervention.Style).
DEFENDS, ASSISTS, DEFLECTS, RESCUES = 0, 1, 2, 3
DUEL = {
    "fire/pass_the_torch": (LIGHT, PUSH, "ASSAULT", "Un colpo leggero. La prossima mossa di un compagno che colpisce fa anche bruciare il boss.",
                            "la prossima mossa di un compagno lo fa anche bruciare", dict(damage=15.0),
                            [("PASS_STATE", dict(count=1, tick_state=BURN))]),
    "metal/whetstone": (MEDIUM, PUSH, "ASSAULT", "Un colpo leggero, e un compagno a scelta si affila: alla sua prossima mossa la resistenza del boss non conta.",
                        "a un compagno: la prossima mossa non sente la resistenza", dict(damage=14.0), [("HONE", {})]),
    "body/stampede": (MEDIUM, PUSH, "ASSAULT", "Se il boss è a terra gli corre sopra e l'azione torna: una volta sola per ogni caduta.",
                      "col boss a terra l'azione torna, una volta per caduta", dict(damage=22.0), [("GIVE_ACTION", {})]),
    "nature/taproot": (MEDIUM, PUSH, "SHOT", "Per ogni cosa diversa che la squadra ha in campo, chi sta peggio recupera un po' di vita.",
                       "cura {things}% chi sta peggio: di più con più cose in campo", dict(damage=22.0),
                       [("HEAL_THINGS", dict(amount=0.05, maximum=3))]),
    "corruption/bloodletting": (MEDIUM, PUSH, "ASSAULT", "Se il boss è corrotto smette di esserlo, e il domatore recupera vita.",
                                "se è corrotto smette, e il domatore recupera il {drain}%", dict(damage=22.0), [("DRAIN", dict(amount=0.15))]),
    "lightning/live_wire": (LIGHT, PREPARE, "SHOT", "Il filo resta due giri: al primo attacco di ogni suo turno il boss lo tocca e torna carico.",
                            "per 2 giri, al suo primo attacco torna carico", dict(damage=10.0),
                            [("TRAP", dict(count=2, tick_state=CHARGED, always=True, each_turn=True))]),
    "water/flotsam": (MEDIUM, PUSH, "SHOT", "Le trappole in campo finiscono addosso al boss e scattano subito.",
                      "tutte le trappole scattano subito", dict(damage=22.0), [("SPRING_TRAPS", {})]),
    "body/hit_and_run": (LIGHT, PUSH, "ASSAULT", "Colpisce ed esce: entra il compagno che scegli, con una sola azione.",
                         "poi esce, ed entra chi scegli", dict(damage=15.0), [("SWAP_OUT", {})]),
    "body/bodyguard": (LIGHT, PREPARE, "SUPPORT", "Si mette davanti al domatore: il primo attacco diretto a lui lo prende questo mostro, più piccolo.",
                       "il prossimo attacco al domatore lo prende lui: −{guard}%", dict(), [("STEP_IN", dict(amount=0.6, on_tamer=True))],
                       (DEFENDS, "Si mette in mezzo e prende lui il colpo: −50%.", [("TAKE", dict(amount=0.5))])),
    "body/head_on": (LIGHT, PUSH, "ASSAULT", "Una testata secca. In difesa rende di più: gli va incontro mentre attacca.",
                     "secca, senza condizioni", dict(damage=15.0), [],
                     (ASSISTS, "Danno 12, −25%: gli va incontro.", [("CUT", dict(amount=0.25)), ("DAMAGE", dict(amount=12.0))])),
    "body/shriek": (MEDIUM, PREPARE, "SUPPORT", "Niente danno: il boss salta il prossimo attacco. Mai due turni di fila.",
                    "salta il prossimo attacco", dict(guard_note="in guardia: lo rallenta e basta"), [("STUN", dict())]),
    "body/hoist": (2, PREPARE, "ASSAULT", "Gli infila le corna sotto e gli alza le zampe da terra: due passi verso la caduta, una volta per giro.",
                   "due passi verso la caduta", dict(), [("SHOVE", dict(count=2))]),
    "body/pinpoint": (LIGHT, PUSH, "ASSAULT", "Un colpo di punta, preciso: se il boss resiste al suo elemento, il danno resta normale.",
                      "la resistenza non conta", dict(damage=15.0, pierces=True), []),
}
# La seconda serie: in fondo, per chi si usa anche in difesa, (etichetta, frase, pezzi).
DUEL |= {
    "fire/backdraft": (MEDIUM, PREPARE, "SHOT", "Niente danno: il boss si brucia, di più se bruciava già. Il suo prossimo attacco va su chi la lancia.",
                       "uno strato di bruciatura, e il suo prossimo attacco va su chi la lancia", dict(leaves_mark=True),
                       [("STATE", dict(tick_state=BURN)), ("TAUNT", dict(amount=1.0))],
                       (DEFLECTS, "−40%. Se il boss brucia, le fiamme gli tornano addosso.", [("CUT", dict(amount=0.4))])),
    "water/flash_flood": (MEDIUM, PUSH, "SHOT", "Un colpo leggero. Fino alla fine del giro dopo, quando una reazione usa il segno dell'Acqua, il segno torna. Poi riposa un giro.",
                          "resta allagato per 2 giri: dopo ogni reazione il segno torna, al massimo 3 volte · poi riposa", dict(damage=15.0, rests=True),
                          [("FLOOD", dict(turns=2, count=3))]),
    "earth/mud_pack": (MEDIUM, PREPARE, "SUPPORT", "Cura un po' chi scegli. Il prossimo attacco che riceve fa di meno e sbilancia il boss.",
                       "a chi scegli: +{heal}% di vita, il prossimo attacco −{guard}%, e il boss resta sbilanciato", {},
                       [("HEAL", dict(amount=0.1)), ("GUARD", dict(amount=0.6, turns=1, one_attack=True, tick_state=UNBALANCED))],
                       (RESCUES, "−25%, poi recupera il 10% della vita. Il boss resta sbilanciato.",
                        [("CUT", dict(amount=0.25)), ("HEAL", dict(amount=0.1)), ("STATE", dict(state=UNBALANCED))])),
    "nature/nectar_theft": (LIGHT, PUSH, "SHOT", "Un colpo leggero. Se il boss è indebolito, la prossima mossa di un compagno fa molto più danno. Lui resta indebolito.",
                            "", dict(damage=15.0),
                            [("NEXT_MATE", dict(amount=0.3, note="la prossima mossa di un compagno +{nectar}%",
                                                needs=dict(when=IF_WEAKENED, text_off="se è indebolito, un compagno fa di più")))]),
    "air/crosswind": (MEDIUM, PREPARE, "SUPPORT", "Il prossimo attacco contro chi scegli fa la metà. Dopo, il boss resta confuso.",
                      "su chi scegli il prossimo attacco −{guard}%, e il boss resta confuso", {},
                      [("GUARD", dict(amount=0.5, turns=1, one_attack=True, tick_state=CONFUSED))],
                      (DEFLECTS, "−45%, e il boss resta confuso per il suo attacco dopo.",
                       [("CUT", dict(amount=0.45)), ("STATE", dict(state=CONFUSED))])),
    "lightning/jump_start": (MEDIUM, PUSH, "SUPPORT", "Cura chi scegli, di più per ogni carica che toglie al boss: con tre non deve più riposare.",
                             "a chi scegli +{heal}% di vita, togliendo le cariche al boss ({charges}) · con 3 smette anche di riposare", {},
                             [("TAKE_CHARGES", dict(amount=0.1, step=0.07, count=3))],
                             (RESCUES, "Lascia arrivare il colpo, poi recupera il 10% della vita, e il 7% in più per ogni carica che toglie al boss.",
                              [("HEAL", dict(amount=0.1, bonus=dict(when=IF_CHARGED, per_count=0.07, consumes=True)))])),
    "metal/shrapnel": (MEDIUM, PUSH, "SHOT", "Un colpo medio. Se il boss ha l'armatura rotta le schegge restano fino alla fine del giro dopo, e a ogni attacco ci mette il piede.",
                       "", dict(damage=22.0),
                       [("TRAP", dict(damage=8.0, turns=2, always=True, one_each=True, note="le schegge restano 2 giri: {sting} a ogni suo attacco",
                                      needs=dict(when=IF_ARMOR, text_off="con l'armatura rotta restano le schegge")))]),
    "corruption/scapegoat": (MEDIUM, PREPARE, "SUPPORT", "Il prossimo attacco va su un compagno, e fa di meno. Se resta in piedi, corrompe il boss.",
                             "il prossimo attacco va su chi scegli, −{guard}%: se resta in piedi, il boss resta corrotto", {},
                             [("TAUNT", dict(amount=0.6, on_mate=True, tick_state=STATE_CORRUPTED))],
                             (DEFENDS, "Prende lui il colpo, −35%. Il boss resta corrotto.",
                              [("TAKE", dict(amount=0.35)), ("STATE", dict(state=STATE_CORRUPTED))])),
}

# Chi le impara, fra gli otto mostri: (mostro, mossa, livello) o (mostro, mossa, 0, stadio).
# Due mosse nello stesso livello no: stanno al livello libero più vicino a quello della scheda.
LEARN = [
    ("furetto_mascherato", "fire/pass_the_torch", 5), ("furetto_mascherato", "body/hit_and_run", 7),
    ("tartaruga_cyborg", "metal/whetstone", 5), ("talpa_geode", "body/stampede", 0, 2),
    ("lumaca_felce", "nature/taproot", 5), ("tasso_occhi", "corruption/bloodletting", 7),
    ("lemure", "lightning/live_wire", 4), ("lemure", "body/hit_and_run", 8),
    ("medusa_ciclope", "water/flotsam", 5), ("colibri_vortice", "body/hit_and_run", 5),
    # La seconda serie: una per mostro.
    ("furetto_mascherato", "fire/backdraft", 8), ("medusa_ciclope", "water/flash_flood", 7), ("talpa_geode", "earth/mud_pack", 10),
    ("lumaca_felce", "nature/nectar_theft", 7), ("colibri_vortice", "air/crosswind", 7), ("lemure", "lightning/jump_start", 7),
    ("tartaruga_cyborg", "metal/shrapnel", 7), ("tasso_occhi", "corruption/scapegoat", 5),
]


def move_file(key, effects):
    name, element, gesture, character, numbers, (alt, family, short, sentence, changes) = MOVES[key]
    path = ROOT / f"data/moves/{key}.tres"
    stem = key.split("/")[1]
    lines, refs = kept(path, "skeletons", "trains", "vfx", "vfx_sheet", "shed_sheet")
    numbers = {"leaves_element_state": False, **numbers}
    drawn = ALTERED_SHEETS.get(key)
    if drawn:
        refs = refs + [f'[ext_resource type="Resource" path="res://data/vfx/{drawn}.tres" id="vfx_altered"]']
    out = ['[gd_resource type="Resource" script_class="TechniqueData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/technique_data.gd" id="1"]',
           f'[ext_resource type="Resource" path="res://data/{"config" if element == "no_element" else "types"}/{element}.tres" id="2"]',
           '[ext_resource type="Script" path="res://scripts/resources/move_alteration_data.gd" id="alt_data"]',
           '[ext_resource type="Script" path="res://scripts/resources/move_alteration_change.gd" id="alt_change"]',
           f'[ext_resource type="Resource" path="res://data/duel_moves/{key}.tres" id="duel_version"]',
           f'[ext_resource type="Resource" path="res://data/characters/{character}.tres" id="character"]'] + refs + [""]
    for k, (prop, mode, amount) in enumerate(changes):
        out += [f'[sub_resource type="Resource" id="change_{k}"]', 'script = ExtResource("alt_change")',
                f'property = &"{prop}"', f"mode = {mode}", f"amount = {amount!r}", ""]
    out += ['[sub_resource type="Resource" id="own"]', 'script = ExtResource("alt_data")', f'id = &"{stem}_{alt}"',
            f"family = {family}", f'short_name = "{short}"', f'text = "{sentence}"', "in_game = true",
            'changes = Array[ExtResource("alt_change")]([%s])' % ", ".join(f'SubResource("change_{k}")' for k in range(len(changes)))] + (['sheet = ExtResource("vfx_altered")'] if drawn else []) + ["",
            "[resource]", 'script = ExtResource("1")'] + [line for line in lines if line.startswith(("skeletons", "trains"))] + [
            f'display_name = "{name}"', 'type = ExtResource("2")', f"move_kind = {3 if key.startswith('body/') else 2}",
            f"gesture = {gesture}", "replaced_gesture_alterations = PackedInt32Array(1, 2)",
            'alterations = Array[ExtResource("alt_data")]([SubResource("own")])'] + [line for line in lines if not line.startswith(("skeletons", "trains"))]
    for field, v in numbers.items():
        out.append(f"{field} = {effects.index(v) if field == 'effect' else value(v)}")
    out += ['duel = ExtResource("duel_version")', 'character = ExtResource("character")']
    return path, "\n".join(out) + "\n"


def pieces(name, script, source, rows):
    """Gli effetti di una mossa o i pezzi di un intervento, con le loro condizioni."""
    out = []
    kinds = kinds_of(source)
    for k, (kind, fields) in enumerate(rows):
        body = []
        for field, v in fields.items():
            if isinstance(v, dict):
                out += [f'[sub_resource type="Resource" id="{name}_{field}_{k + 1}"]', 'script = ExtResource("2")']
                out += [f"{key} = {value(it)}" for key, it in v.items()] + [""]
                body.append(f'{field} = SubResource("{name}_{field}_{k + 1}")')
            else:
                body.append(f"{field} = {value(v)}")
        out += [f'[sub_resource type="Resource" id="{name}_{k + 1}"]', f'script = ExtResource("{script}")', f"kind = {kinds.index(kind)}"] + body + [""]
    return out


def duel_file(key):
    weight, role, act, text, note, numbers, effects, *more = DUEL[key]
    path = ROOT / f"data/duel_moves/{key}.tres"
    lines, refs = kept(path, *SHEETS)
    out = ['[gd_resource type="Resource" script_class="DuelMoveData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/duel_move_data.gd" id="1"]',
           '[ext_resource type="Script" path="res://scripts/resources/duel_move_effect.gd" id="3"]']
    if any("needs" in fields or "bonus" in fields for _, fields in effects + (more[0][2] if more else [])):
        out.append('[ext_resource type="Script" path="res://scripts/resources/duel_move_bonus.gd" id="2"]')
    if more:
        out += ['[ext_resource type="Script" path="res://scripts/resources/duel_intervention.gd" id="iv_i"]',
                '[ext_resource type="Script" path="res://scripts/resources/duel_intervention_part.gd" id="iv_p"]']
    out += refs + [""]
    out += pieces("effect", "3", "scripts/resources/duel_move_effect.gd", effects)
    if more:
        style, said, parts = more[0]
        out += pieces("iv_part", "iv_p", "scripts/resources/duel_intervention_part.gd", parts)
        out += ['[sub_resource type="Resource" id="iv"]', 'script = ExtResource("iv_i")', f"style = {style}", f'text = "{said}"',
                'parts = Array[ExtResource("iv_p")]([%s])' % ", ".join(f'SubResource("iv_part_{k + 1}")' for k in range(len(parts))), ""]
    acts = enum_of("scripts/resources/duel_move_data.gd", "Act")
    out += ["[resource]", 'script = ExtResource("1")', f"weight = {weight}", f"role = {role}"]
    out += [line for line in lines if line.startswith("opening")]
    out += [f"act = {acts.index(act)}", f'text = "{text}"', f'note = "{note}"']
    out += [f"{field} = {value(v)}" for field, v in numbers.items()] + ["leaves_state = false"]
    out.append('effects = Array[ExtResource("3")]([%s])' % ", ".join(f'SubResource("effect_{k + 1}")' for k in range(len(effects))))
    out.append('intervention = SubResource("iv")' if more else "attack_only = true")
    return path, "\n".join(out + [line for line in lines if not line.startswith("opening")]) + "\n"


def monster_files():
    texts = {}
    for name, key, level, *stage in LEARN:
        path = ROOT / f"data/monsters/{name}.tres"
        text = texts.get(path, path.read_text(encoding="utf-8"))
        stem = key.split("/")[1]
        ref, row = f"mix_{stem}", f"row_{stem}"
        if f'id="{ref}"' not in text:
            text = text.replace("[sub_resource", f'[ext_resource type="Resource" path="res://data/moves/{key}.tres" id="{ref}"]\n\n[sub_resource', 1)
        text = re.sub(rf'\[sub_resource type="Resource" id="{row}"\]\n.*?\n\n', "", text, flags=re.S)
        when = f"stage = {stage[0]}" if stage else f"level = {level}"
        text = text.replace("[resource]", f'[sub_resource type="Resource" id="{row}"]\nscript = ExtResource("m1_1")\nmove = ExtResource("{ref}")\n'
                            f'planned_name = "{MOVES[key][0]}"\n{when}\n\n[resource]', 1)
        field = "stage_moves" if stage else "level_moves"
        found = re.search(rf"^{field} = Array\[ExtResource\(\"m1_1\"\)\]\(\[(.*)\]\)$", text, re.M)
        rows = [item for item in re.findall(r'SubResource\("([^"]+)"\)', found[1]) if item != row] + [row]
        if not stage:
            def level_of(item, body=text):
                return int(re.search(rf'id="{item}"\].*?^level = (\d+)', body, re.M | re.S)[1])
            rows.sort(key=level_of)
        text = text[:found.start(1)] + ", ".join(f'SubResource("{item}")' for item in rows) + text[found.end(1):]
        texts[path] = text
    return list(texts.items())


def main():
    check = "--check" in sys.argv
    effects = enum_of("scripts/resources/technique_data.gd", "Effect")
    files = [move_file(key, effects) for key in MOVES] + [duel_file(key) for key in DUEL] + monster_files()
    changed = [(path, text) for path, text in files if not path.exists() or path.read_text(encoding="utf-8") != text]
    for path, text in changed:
        print("da cambiare" if check else "scritto", path.relative_to(ROOT))
        if not check:
            path.write_text(text, encoding="utf-8")
    print(f"{len(MOVES)} mosse a due scheletri; file da cambiare: {len(changed)}")
    sys.exit(1 if check and changed else 0)


if __name__ == "__main__":
    main()
