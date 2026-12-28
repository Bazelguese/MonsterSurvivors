#!/usr/bin/env python3
"""Le otto mosse a due scheletri (docs/nuovo_sistema/mosse_a_due_scheletri.md):
un colpo e un altro scheletro insieme. Numeri, frasi, alterazioni e chi le impara si
cambiano nelle tabelle qui sotto e si rilancia

    python3 tools/mixed_moves.py            scrive i file
    python3 tools/mixed_moves.py --check    controlla e basta

Scrive le mosse in data/moves/, le versioni da duello in data/duel_moves/ e le righe
delle liste dei mostri. Tiene quello che scrivono gli altri strumenti (disegni, trains,
apertura). I numeri sono segnaposto.
"""
import re
import sys

from common_moves import ROOT, SHEETS, enum_of, kept, kinds_of, value

LINE, CIRCLE, CONE, NO_AIM = 0, 1, 2, 3
MULTIPLY, SET = 0, 3
SHAPE, STRONGER, FINALE, TRAIL, TRADE = 0, 1, 2, 3, 4
CLAWS, WINGS = 2, 4
PHYSICAL = 1
# Gesti: servono per l'elenco dei gesti di ogni elemento e per la famiglia nel duello.
POINT, DASH, LONG_LINE, CONE_GESTURE, RING, SINGLE = 1, 3, 4, 5, 6, 7
# Cosa raccoglie (TechniqueData.Reap) e cosa ne fa (ReapGift).
FALLEN, OVER_THINGS, CORRUPTED = 1, 2, 3
HASTE_ALL, HASTE_MONSTERS, HEAL_WORST, HEAL_TAMER, HEAL_MONSTER = 0, 1, 2, 3, 4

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
}

# Nel duello: peso, ruolo, coreografia, frase intera, riga della lista, campi, effetti.
LIGHT, MEDIUM = 0, 1
PREPARE, PUSH = 0, 1
BURN, CHARGED = 1, 6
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
}

# Chi le impara, fra gli otto mostri: (mostro, mossa, livello) o (mostro, mossa, 0, stadio).
# Due mosse nello stesso livello no: stanno al livello libero più vicino a quello della scheda.
LEARN = [
    ("furetto_mascherato", "fire/pass_the_torch", 5), ("furetto_mascherato", "body/hit_and_run", 7),
    ("tartaruga_cyborg", "metal/whetstone", 5), ("talpa_geode", "body/stampede", 0, 2),
    ("lumaca_felce", "nature/taproot", 5), ("tasso_occhi", "corruption/bloodletting", 7),
    ("lemure", "lightning/live_wire", 4), ("lemure", "body/hit_and_run", 8),
    ("medusa_ciclope", "water/flotsam", 5), ("colibri_vortice", "body/hit_and_run", 5),
]


def move_file(key, effects):
    name, element, gesture, character, numbers, (alt, family, short, sentence, changes) = MOVES[key]
    path = ROOT / f"data/moves/{key}.tres"
    stem = key.split("/")[1]
    lines, refs = kept(path, "skeletons", "trains", "vfx", "vfx_sheet")
    numbers = {"leaves_element_state": False, **numbers}
    drawn = ALTERED_SHEETS.get(key)
    if drawn:
        refs = refs + [f'[ext_resource type="Resource" path="res://data/vfx/{drawn}.tres" id="vfx_altered"]']
    out = ['[gd_resource type="Resource" script_class="TechniqueData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/technique_data.gd" id="1"]',
           f'[ext_resource type="Resource" path="res://data/types/{element}.tres" id="2"]',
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


def duel_file(key):
    weight, role, act, text, note, numbers, effects = DUEL[key]
    path = ROOT / f"data/duel_moves/{key}.tres"
    lines, refs = kept(path, *SHEETS)
    out = ['[gd_resource type="Resource" script_class="DuelMoveData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/duel_move_data.gd" id="1"]',
           '[ext_resource type="Script" path="res://scripts/resources/duel_move_effect.gd" id="3"]'] + refs + [""]
    kinds = kinds_of("scripts/resources/duel_move_effect.gd")
    for k, (kind, fields) in enumerate(effects):
        out += [f'[sub_resource type="Resource" id="effect_{k + 1}"]', 'script = ExtResource("3")', f"kind = {kinds.index(kind)}"]
        out += [f"{field} = {value(v)}" for field, v in fields.items()] + [""]
    acts = enum_of("scripts/resources/duel_move_data.gd", "Act")
    out += ["[resource]", 'script = ExtResource("1")', f"weight = {weight}", f"role = {role}"]
    out += [line for line in lines if line.startswith("opening")]
    out += [f"act = {acts.index(act)}", f'text = "{text}"', f'note = "{note}"']
    out += [f"{field} = {value(v)}" for field, v in numbers.items()] + ["leaves_state = false"]
    out.append('effects = Array[ExtResource("3")]([%s])' % ", ".join(f'SubResource("effect_{k + 1}")' for k in range(len(effects))))
    out.append("attack_only = true")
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
