#!/usr/bin/env python3
"""Gli stati comuni delle preparazioni nel duello (docs/PIANO_CLASSI.md, sezione 2).

Ogni mossa che prepara lascia il boss in uno di tre stati; ogni mossa che chiude
e colpisce ne vuole uno. La tabella è provvisoria: la si cambia qui e si lancia

    python3 tools/duel_openings.py            scrive il campo "opening" nelle mosse
    python3 tools/duel_openings.py --check    dice solo se i dati sono quelli della
                                              tabella, e quanto si aiutano i mostri
"""
import itertools
import os
import random
import re
import sys
from glob import glob

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MOVES = os.path.join(ROOT, "data", "duel_moves")

LEAVES = {
    # spinto, tirato, senza più la terra sotto i piedi
    "spiazzato": """slipstream wing_buffet lava_flow ball_lightning lodestone tangle grapple flytrap maelstrom
        sea_spray khamsin tremor upheaval bear_trap tripwire bloodlust spallata buca mud_pack full_throttle buried_bolt
        hoist updraft_glide puff_up follow_the_leader big_mouth all_wrapped_up break_new_ground family_ties in_over_your_head turn_the_tide""",
    # guarda altrove: creature, esche, aiuti alla squadra, cose nei piedi
    "distratto": """sirocco dust_devil wing_frenzy wildfire riposte quick_charge overclock puffball
        honeypot sproutlings transfix bubble_guard sinkhole rampart caltrops ironclad third_eye
        shadow_brood incoraggia lecca_ferite riparo crosswind scapegoat harbinger gatekeeper bodyguard peekaboo make_a_wish hardheaded shriek grim_visage gill_tide
        velvet_rub frill_fright full_bloom hall_of_mirrors spotlight deep_breath bare_bones ringside fly_by_night hook_line_and_sinker lead_by_the_nose daylight_robbery bite_the_dust pearls_before_swine high_five""",
    # consumato poco a poco: fuoco, veleni, ruggine, stanchezza
    "logorato": """second_wind blaze_trail hot_breath fan_the_flames static_pulse stormcatcher
        bramble_patch spore_burst fairy_ring frond_fan evil_eye hot_spring crystal_shower hedgehog
        can_opener live_wire miasma blight stuzzica latch_on backdraft coil_shot last_laugh spare_gill drifting_garden corona_dash clay_cast pins_and_needles hot_pursuit punch_drunk thorn_in_the_side scratch_the_surface joined_at_the_hip a_line_in_the_sand with_open_arms""",
}
WANTS = {
    "spiazzato": "heartpiercer fleche blow_a_fuse boulder_toss clamp_down whiplash tide_cannon glass_quake hothead shedding_bolt hot_air crunch_time bolt_from_the_blue eye_of_the_storm face_the_music perfect_storm bigger_fish_to_fry straight_to_the_point castles_in_the_air come_full_circle",
    "distratto": "downdraft forked_lightning unfurl eye_beam undermine bayonet_charge ravage doomlight fire_lily talon_drop snout_shot hair_trigger deep_dive burnout burst_your_bubble heads_or_tails get_the_ball_rolling off_with_her_head take_the_plunge swallow_whole bite_off_more_than_you_can_chew",
    "logorato": "ballast_drop pile_driver chomp powder_keg rend fault_line railshot coup_de_grace grave_burst heatseeker lions_tooth memory_lane rekindle empty_nest lights_out bone_to_pick cutting_edge no_stone_unturned chip_off_the_old_block cough_it_up by_leaps_and_bounds opposites_attract",
}
# Chiude, ma tiene la sua condizione: toglie una parte fissa di vita.
ON_THEIR_OWN = {"wither"}


def table(rows):
    out = {}
    for state, names in rows.items():
        for name in names.split():
            assert name not in out, "due volte: " + name
            out[name] = state
    return out


def read(path):
    with open(path, encoding="utf-8") as file:
        return file.read()


def role_of(text):
    found = re.search(r"^role = (\d)$", text[text.index("[resource]"):], re.M)
    return int(found[1]) if found else 1


def with_opening(text, state):
    """Il testo del file con lo stato giusto (None = nessuno)."""
    text = re.sub(r'\[ext_resource type="Resource" path="res://data/duel_openings/[^\n]*\n', "", text)
    text = re.sub(r"^opening = [^\n]*\n", "", text, flags=re.M)
    if state is None:
        return text
    line = '[ext_resource type="Resource" path="res://data/duel_openings/%s.tres" id="opening"]\n' % state
    last = [m.end() for m in re.finditer(r"^\[ext_resource [^\n]*\n", text, re.M)][-1]
    text = text[:last] + line + text[last:]
    head = text.index("[resource]")
    role = re.compile(r"^role = \d\n", re.M).search(text, head)
    return text[:role.end()] + 'opening = ExtResource("opening")\n' + text[role.end():] if role else text


def monster_moves(path):
    """Le mosse di un mostro: (firme fino allo stadio 1, 2, 3; tutte le altre)."""
    text = read(path)
    moves = {i: os.path.basename(p)[:-5] for p, i in
             re.findall(r'\[ext_resource type="Resource" path="res://(data/moves/[^"]+)" id="([^"]+)"\]', text)}
    subs = dict(re.findall(r'\[sub_resource type="Resource" id="([^"]+)"\]\n(.*?)(?=\n\[)', text, re.S))

    def named(line):
        return [moves[x] for sub in re.findall(r'SubResource\("([^"]+)"\)', line)
                for x in re.findall(r'ExtResource\("([^"]+)"\)', subs[sub]) if x in moves]

    stages = [named(line) for line in re.findall(r"^signatures = (.*)$", text, re.M)]
    rest = sum((named(line) for line in re.findall(r"^(?:start|level|goal)_moves = (.*)$", text, re.M)), [])
    if "common_moves = " in text:
        rest += re.findall(r'path="res://data/moves/common/([^"]+)\.tres"', read(os.path.join(ROOT, "data", "config", "common_moves.tres")))
    return [sum(stages[:k + 1], []) for k in range(3)], list(dict.fromkeys(rest))


def report(leaves, wants):
    """Quante squadre a caso hanno almeno una coppia che si apre."""
    monsters = {os.path.basename(p)[:-5]: monster_moves(p) for p in sorted(glob(os.path.join(ROOT, "data", "monsters", "*.tres")))}
    dice = random.Random(1)

    def drawn(name, stage):
        signs, rest = monsters[name]
        rest = [m for m in rest if m not in signs[stage]]
        dice.shuffle(rest)
        return (signs[stage] + rest)[:4]

    def works(squad):
        return any(leaves[a] == wants[b] for i, one in enumerate(squad) for j, two in enumerate(squad) if i != j
                   for a in one if a in leaves for b in two if b in wants)

    for stage in range(3):
        words = []
        # Più sono i mostri, più sono le squadre: meno lanci per ognuna, se no non finisce più.
        for size, rolls in ((2, 120), (3, 24), (4, 4)):
            good = total = 0
            worst = (2.0, "")
            for names in itertools.combinations(monsters, size):
                hits = sum(works([drawn(n, stage) for n in names]) for _ in range(rolls))
                good += hits
                total += rolls
                worst = min(worst, (hits / rolls, " + ".join(n.split("_")[0] for n in names)))
            words.append("%d mostri %d%% (la peggiore %d%%: %s)" % (size, 100 * good / total, 100 * worst[0], worst[1]))
        print("stadio %d, squadre con almeno una coppia che si apre: %s" % (stage + 1, "; ".join(words)))
    for name, (signs, rest) in monsters.items():
        mine = list(dict.fromkeys(signs[2] + rest))
        print("  %-20s lascia %-34s vuole %s" % (name, ", ".join(sorted({leaves[m] for m in mine if m in leaves})),
                                                ", ".join(sorted({wants[m] for m in mine if m in wants}))))


def main():
    leaves, wants = table(LEAVES), table(WANTS)
    checking = "--check" in sys.argv
    wrong = []
    for path in sorted(glob(os.path.join(MOVES, "*", "*.tres"))):
        name, text = os.path.basename(path)[:-5], read(path)
        role = role_of(text)
        state = leaves.get(name) if role == 0 else wants.get(name) if role == 2 else None
        if role == 0 and state is None or role == 2 and state is None and name not in ON_THEIR_OWN:
            wrong.append(name + ": manca nella tabella")
        if role != 0 and name in leaves or role != 2 and name in wants:
            wrong.append(name + ": nella tabella col ruolo sbagliato")
        new = with_opening(text, state)
        if new != text:
            if checking:
                wrong.append(name + ": il file non dice quello che dice la tabella")
            else:
                with open(path, "w", encoding="utf-8") as file:
                    file.write(new)
    report(leaves, wants)
    print("\n".join(wrong) if wrong else "Stati delle preparazioni: a posto (%d preparano, %d chiudono)" % (len(leaves), len(wants)))
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
