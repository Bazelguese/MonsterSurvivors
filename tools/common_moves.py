#!/usr/bin/env python3
"""Le sette mosse comuni (docs/nuovo_sistema/mosse.md): quelle che ogni mostro
puo' imparare. Numeri, frasi, alterazioni e livelli si cambiano nelle tabelle qui
sotto e si rilancia

    python3 tools/common_moves.py            scrive i file
    python3 tools/common_moves.py --check    controlla e basta

Scrive data/moves/common/, data/duel_moves/common/, data/config/common_moves.tres, data/config/no_element.tres
e il campo common_moves di ogni mostro. I numeri sono segnaposto.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MONSTERS = ["colibri_vortice", "furetto_mascherato", "lemure", "lumaca_felce", "medusa_ciclope", "talpa_geode", "tartaruga_cyborg", "tasso_occhi", "falena", "scarabeo", "barracuda", "sfinge", "squalo", "lombrico", "coniglio", "leone", "agnello", "scorpione", "pipistrello", "axolotl", "cavalluccio", "cervo", "scoiattolo", "clamidosauro", "elefante", "pescepalla", "upupa", "formica", "cuculo", "martin", "istrice", "lucciola", "ghepardo", "rana", "gipeto", "bruco", "grillo", "canocchia", "casuario", "diavolo", "cactus", "calamaro", "rana_pescatrice", "chitone", "vespa", "planaria", "fregata", "ragno", "megattera", "granchio", "ratto_canguro", "serpente", "geco", "stella_canestro"]

# I numeri degli elenchi (enum) di TechniqueData.
LINE, CIRCLE, CONE, NO_AIM = 0, 1, 2, 3
MULTIPLY, ADD, BONUS, SET = 0, 1, 2, 3
SHAPE, STRONGER, FINALE, TRAIL, TRADE = 0, 1, 2, 3, 4

# File: (nome, livello, carattere, numeri, alterazione (id, famiglia, nome breve,
# frase, cambi (numero, come, quanto))). Livello 0 = dall'inizio.
MOVES = {
    "assalto": ("Assalto", 0, "domino", dict(
        owner_element=True, by_zone=True, leaves_element_state=False, shape=CIRCLE, attack_range=8.0, radius=1.5,
        single_target=True, damage=20.0, cooldown=4.0, dash_speed=24.0, effect="DAMAGE"),
        ("finish", FINALE, "ricarica a metà se finisce", "Se il colpo finisce il nemico, la ricarica che resta si dimezza.",
         [("kill_recharge", SET, 0.5)])),
    "stuzzica": ("Stuzzica", 0, "opener", dict(
        owner_element=True, leaves_mark=False, shape=CIRCLE, attack_range=8.0, radius=2.4, damage=0.0, cooldown=8.0,
        state_seconds_multiplier=1.75, state_amount_multiplier=1.4, burn_growth_steps=2, effect="DAMAGE"),
        ("spread", FINALE, "lo stato passa a un vicino", "Chi cade mentre ha lo stato lo passa al nemico più vicino.",
         [("passes_state", SET, 4.0)])),
    "incoraggia": ("Incoraggia", 3, "helper", dict(
        leaves_mark=False, leaves_element_state=False, shape=NO_AIM, ally_target=1, cooldown=12.0, duration=6.0,
        boost_stat=0, boost_multiplier=1.4, effect="SQUAD_BOOST"),
        ("renew", STRONGER, "riparte a ogni nemico finito", "Se il compagno finisce un nemico, la durata riparte.",
         [("renews_on_kill", SET, 1.0)])),
    "lecca_ferite": ("Lecca ferite", 6, "sap", dict(
        leaves_mark=False, leaves_element_state=False, shape=NO_AIM, ally_target=2, cooldown=18.0, heal_fraction=0.25,
        effect="MEND"),
        ("haste", FINALE, "chi è curato corre", "Chi è curato si muove più in fretta del 40% per 5 secondi.",
         [("mend_haste", SET, 0.4), ("mend_haste_seconds", SET, 5.0)])),
    "riparo": ("Riparo", 3, "helper", dict(
        leaves_mark=False, leaves_element_state=False, shape=NO_AIM, ally_target=3, cooldown=12.0, duration=8.0,
        shield_share=0.3, effect="SHIELD"),
        ("push", FINALE, "rompendosi spinge via", "Quando i colpi rompono lo scudo, spinge via chi è vicino.",
         [("break_push", SET, 3.0), ("break_push_radius", SET, 3.0)])),
    "spallata": ("Spallata", 3, "anchor", dict(
        leaves_mark=False, leaves_element_state=False, shape=CONE, attack_range=4.0, angle_degrees=100.0, damage=0.0,
        cooldown=5.0, knockback_distance=4.0, step_forward=1.5, dash_speed=24.0, effect="KNOCKBACK"),
        ("pull", TRADE, "tira invece di spingere", "Invece di spingere via, tira verso di sé.",
         [("pull_in", SET, 1.0)])),
    "buca": ("Buca", 6, "pivot", dict(
        leaves_mark=False, leaves_element_state=False, shape=CIRCLE, attack_range=7.0, radius=0.8, burst_radius=1.6,
        damage=0.0, cooldown=9.0, duration=15.0, stun_seconds=2.0, max_active=1, effect="TRAP"),
        ("twice", STRONGER, "scatta due volte", "La buca scatta due volte prima di richiudersi.",
         [("reopen_seconds", SET, 1.5), ("trap_springs", SET, 2.0)])),
}

# Nel duello: peso, ruolo, coreografia, frase intera, riga della lista, campi, effetti
# (genere e campi), intervento (stile, frase, pezzi) o None = non si usa in difesa.
LIGHT, MEDIUM = 0, 1
PREPARE, PUSH = 0, 1
DUEL = {
    "assalto": (LIGHT, PUSH, "BY_ZONE", "Un colpo secco del suo elemento: gli lascia il segno, non lo stato.", "lascia il segno, non lo stato",
                dict(damage=18.0, leaves_state=False), [], None),
    "stuzzica": (LIGHT, PREPARE, "SHOT", "Niente danno: gli lascia lo stato del suo elemento, più lungo del solito.",
                 "niente danno: lascia il suo stato, più lungo", {}, [("STATE", dict(longer=True))], None),
    "incoraggia": (MEDIUM, PREPARE, "SUPPORT", "La prossima mossa che colpisce del compagno che scegli fa più male.",
                   "a un compagno: +{cheer}% alla prossima mossa che colpisce", {}, [("CHEER", dict(amount=0.4))], None),
    "lecca_ferite": (MEDIUM, PREPARE, "SUPPORT", "Cura chi scegli, sé stesso compreso. Se è a terra, lo rialza.",
                     "cura {heal}% chi scegli, o lo rialza", {}, [("HEAL", dict(amount=0.25, revives=True))], None),
    "riparo": (LIGHT, PREPARE, "SUPPORT", "Uno scudo su chi scegli: assorbe i colpi fino alla fine del turno del boss.",
               "scudo su chi scegli: assorbe il {soak}% della vita", {}, [("SOAK", dict(amount=0.25))],
               (3, "Uno scudo che assorbe il 25% della sua vita, prima del colpo.", [("SHIELD", dict(amount=0.25, before=True))])),
    "spallata": (LIGHT, PREPARE, "ASSAULT", "Niente danno: un colpo di Squilibrio anche se il boss non è debole, una volta per giro. Se c'è una Buca, ci cade.",
                 "spinta: Squilibrio, una volta per giro", {}, [("SHOVE", {})], None),
    "buca": (MEDIUM, PREPARE, "PLACE", "Una trappola: il boss ci cade quando attacca, e quell'attacco è più debole. Con Spallata ci cade subito.",
             "al prossimo attacco: −{cut}% · con Spallata ci cade subito", {},
             [("TRAP", dict(weakens=0.4, one_each=True, falls_on_shove=True))], None),
}
SHEETS = ("hit_sheet", "reaction", "hit_beats", "again_sheet", "lay_sheet", "answer_sheet", "trigger_sheet", "opening")


def enum_of(path, name):
    text = (ROOT / path).read_text(encoding="utf-8")
    inside = re.sub(r"#.*", "", re.search(rf"^enum {name} \{{([^}}]*)\}}", text, re.M | re.S)[1])
    return [part.split("=")[0].strip() for part in inside.split(",") if part.strip()]


def kinds_of(path):
    """Kind e' scritto una voce per riga, coi commenti."""
    text = (ROOT / path).read_text(encoding="utf-8")
    return re.findall(r"^\t([A-Z_]+),", re.search(r"^enum Kind \{(.*?)^\}", text, re.M | re.S)[1], re.M)


def value(v):
    if isinstance(v, str):
        return '"%s"' % v
    return ("true" if v else "false") if isinstance(v, bool) else repr(v)


def kept(path, *fields):
    """Le righe che scrivono altri strumenti (disegni, trains): si tengono."""
    if not path.exists():
        return [], []
    text = path.read_text(encoding="utf-8")
    lines, refs = [], []
    for field in fields:
        found = re.search(rf"^{field} = (.*)$", text.rsplit("[resource]", 1)[1], re.M)
        if found:
            lines.append(found[0])
            for ref in re.findall(r'ExtResource\("([^"]+)"\)', found[1]):
                refs.append(re.search(rf'^\[ext_resource .*id="{re.escape(ref)}"\]$', text, re.M)[0])
    return lines, refs


def move_file(key, effects):
    name, _level, character, numbers, (alt, family, short, sentence, changes) = MOVES[key]
    path = ROOT / f"data/moves/common/{key}.tres"
    lines, refs = kept(path, "skeletons", "trains", "vfx", "vfx_sheet")
    out = ['[gd_resource type="Resource" script_class="TechniqueData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/technique_data.gd" id="1"]',
           '[ext_resource type="Resource" path="res://data/config/no_element.tres" id="2"]',
           '[ext_resource type="Script" path="res://scripts/resources/move_alteration_data.gd" id="alt_data"]',
           '[ext_resource type="Script" path="res://scripts/resources/move_alteration_change.gd" id="alt_change"]',
           f'[ext_resource type="Resource" path="res://data/duel_moves/common/{key}.tres" id="duel_version"]',
           f'[ext_resource type="Resource" path="res://data/characters/{character}.tres" id="character"]'] + refs + [""]
    for k, (prop, mode, amount) in enumerate(changes):
        out += [f'[sub_resource type="Resource" id="change_{k}"]', 'script = ExtResource("alt_change")',
                f'property = &"{prop}"', f"mode = {mode}", f"amount = {amount!r}", ""]
    out += ['[sub_resource type="Resource" id="own"]', 'script = ExtResource("alt_data")', f'id = &"{key}_{alt}"',
            f"family = {family}", f'short_name = "{short}"', f'text = "{sentence}"', "in_game = true",
            'changes = Array[ExtResource("alt_change")]([%s])' % ", ".join(f'SubResource("change_{k}")' for k in range(len(changes))), "",
            "[resource]", 'script = ExtResource("1")'] + [line for line in lines if line.startswith(("skeletons", "trains"))] + [
            f'display_name = "{name}"', 'type = ExtResource("2")', "move_kind = 4",
            'alterations = Array[ExtResource("alt_data")]([SubResource("own")])'] + [line for line in lines if not line.startswith(("skeletons", "trains"))]
    for field, v in numbers.items():
        out.append(f"{field} = {effects.index(v) if field == 'effect' else value(v)}")
    out += ['duel = ExtResource("duel_version")', 'character = ExtResource("character")']
    return path, "\n".join(out) + "\n"


def duel_file(key):
    weight, role, act, text, note, numbers, effects, help_ = DUEL[key]
    path = ROOT / f"data/duel_moves/common/{key}.tres"
    lines, refs = kept(path, *SHEETS)
    out = ['[gd_resource type="Resource" script_class="DuelMoveData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/duel_move_data.gd" id="1"]',
           '[ext_resource type="Script" path="res://scripts/resources/duel_move_effect.gd" id="3"]',
           '[ext_resource type="Script" path="res://scripts/resources/duel_intervention.gd" id="iv_i"]',
           '[ext_resource type="Script" path="res://scripts/resources/duel_intervention_part.gd" id="iv_p"]'] + refs + [""]
    kinds = kinds_of("scripts/resources/duel_move_effect.gd")
    for k, (kind, fields) in enumerate(effects):
        out += [f'[sub_resource type="Resource" id="effect_{k + 1}"]', 'script = ExtResource("3")', f"kind = {kinds.index(kind)}"]
        out += [f"{field} = {value(v)}" for field, v in fields.items()] + [""]
    if help_ is not None:
        style, said, parts = help_
        kinds = kinds_of("scripts/resources/duel_intervention_part.gd")
        for k, (kind, fields) in enumerate(parts):
            out += [f'[sub_resource type="Resource" id="iv_part_{k + 1}"]', 'script = ExtResource("iv_p")', f"kind = {kinds.index(kind)}"]
            out += [f"{field} = {value(v)}" for field, v in fields.items()] + [""]
        out += ['[sub_resource type="Resource" id="iv"]', 'script = ExtResource("iv_i")', f"style = {style}", f'text = "{said}"',
                'parts = Array[ExtResource("iv_p")]([%s])' % ", ".join(f'SubResource("iv_part_{k + 1}")' for k in range(len(parts))), ""]
    acts = enum_of("scripts/resources/duel_move_data.gd", "Act")
    out += ["[resource]", 'script = ExtResource("1")', f"weight = {weight}", f"role = {role}"]
    out += [line for line in lines if line.startswith("opening")]
    out += [f"act = {acts.index(act)}", f'text = "{text}"', f'note = "{note}"']
    out += [f"{field} = {value(v)}" for field, v in numbers.items()]
    if effects:
        out.append('effects = Array[ExtResource("3")]([%s])' % ", ".join(f'SubResource("effect_{k + 1}")' for k in range(len(effects))))
    if help_ is not None:
        out.append('intervention = SubResource("iv")')
    else:
        out.append("attack_only = true")
    return path, "\n".join(out + [line for line in lines if not line.startswith("opening")]) + "\n"


def list_file():
    out = ['[gd_resource type="Resource" script_class="CommonMovesData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/resources/common_moves_data.gd" id="1"]',
           '[ext_resource type="Script" path="res://scripts/resources/move_entry.gd" id="2"]']
    out += [f'[ext_resource type="Resource" path="res://data/moves/common/{key}.tres" id="{key}"]' for key in MOVES] + [""]
    for key, move in MOVES.items():
        out += [f'[sub_resource type="Resource" id="row_{key}"]', 'script = ExtResource("2")', f'move = ExtResource("{key}")',
                f'planned_name = "{move[0]}"', f"level = {move[1]}", ""]
    out += ["[resource]", 'script = ExtResource("1")',
            'entries = Array[ExtResource("2")]([%s])' % ", ".join(f'SubResource("row_{key}")' for key in MOVES)]
    return ROOT / "data/config/common_moves.tres", "\n".join(out) + "\n"


NO_ELEMENT = '''[gd_resource type="Resource" script_class="TypeData" format=3]

[ext_resource type="Script" path="res://scripts/resources/type_data.gd" id="1"]

[resource]
script = ExtResource("1")
display_name = "Senza elemento"
color = Color(0.93, 0.87, 0.74, 1)
'''


def main():
    check = "--check" in sys.argv
    effects = enum_of("scripts/resources/technique_data.gd", "Effect")
    files = [move_file(key, effects) for key in MOVES] + [duel_file(key) for key in DUEL] + [list_file(), (ROOT / "data/config/no_element.tres", NO_ELEMENT)]
    for name in MONSTERS:
        path = ROOT / f"data/monsters/{name}.tres"
        text = path.read_text(encoding="utf-8")
        if 'id="common"' not in text:
            text = text.replace("[sub_resource", '[ext_resource type="Resource" path="res://data/config/common_moves.tres" id="common"]\n\n[sub_resource', 1)
            text = text.rstrip("\n") + '\ncommon_moves = ExtResource("common")\n'
        files.append((path, text))
    changed = [(path, text) for path, text in files if not path.exists() or path.read_text(encoding="utf-8") != text]
    for path, text in changed:
        print("da cambiare" if check else "scritto", path.relative_to(ROOT))
        if not check:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
    print(f"{len(MOVES)} mosse comuni, {len(MONSTERS)} mostri; file da cambiare: {len(changed)}")
    sys.exit(1 if check and changed else 0)


if __name__ == "__main__":
    main()
