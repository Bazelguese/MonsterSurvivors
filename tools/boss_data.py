"""Scrive i tre boss nuovi (docs/PIANO_BOSS_SORTEGGIO.md, passo S1): la creatura ridotta al
solo aspetto, gli attacchi e il boss, in data/bosses/. Rampasso è scritto a mano e non si tocca.
Uso, dalla cartella del progetto:
    python3 tools/boss_data.py
"""
import math
import os

from PIL import Image, ImageDraw

OUT = "data/bosses"
ART = "art/bosses"
# Il corpo in 3D con cui si vedono: per ora uno per tutti (BossBodyData, scritto a mano).
BODY = "data/bosses/bodies/last_tamer.tres"
HEAD = '[gd_resource type="Resource" script_class="%s" format=3]\n\n'

# Come colpisce chi ha un corpo in 3D, nell'ordine di BossAttackData.Gesture.
GESTURES = ["slam", "sweep", "snap", "cast"]

# (file, nome, elemento, fisico, danno a colpo, ritmo, anello, disegno del colpo, gesto: vedi GESTURES)
# Ogni attacco fa in tutto 14-15 danni, come quelli di Rampasso; 12-14 per Lombrico e Sfinge, che
# hanno la regola più dura (misurato con test_duel_balance.tscn).
ATTACKS = [
    # Lombrico
    ("frustata", "Frustata", "lightning", True, 12, [0.9], 0.8, "whip_hit", "sweep"),
    ("scosse", "Scosse a raffica", "lightning", False, 4.5, [0.8, 0.45, 0.45], 0.7, "forked_hit", "cast"),
    ("crollo", "Crollo", "earth", True, 12, [1.3], 1.0, "pound_hit", "slam"),
    ("morso_pietra", "Morso di pietra", "earth", True, 12, [0.8], 0.7, "maw_hit", "snap"),
    # Squalo
    ("testata", "Testata", "metal", True, 14, [0.8], 0.7, "ram_hit", "slam"),
    ("getti", "Getti incrociati", "water", False, 7, [0.9, 0.55], 0.7, "water_jet_hit", "cast"),
    ("pinnata", "Risacca", "water", True, 14, [0.9], 0.8, "wave_hit", "sweep"),
    ("maglio", "Maglio", "metal", True, 14, [1.3], 1.0, "pound_hit", "slam"),
    # Sfinge
    ("artigliata", "Artigliata", "earth", True, 12, [0.8], 0.7, "rend_hit", "sweep"),
    ("raffica_sabbia", "Raffica di sabbia", "air", False, 4.5, [0.9, 0.45, 0.45], 0.7, "sirocco_hit", "cast"),
    ("colpo_ala", "Manrovescio", "air", True, 12, [1.0], 0.8, "buffet_hit", "sweep"),
    ("sguardo_pietra", "Sguardo di pietra", "earth", False, 12, [1.3], 1.0, "eye_beam_hit", "cast"),
]
# (file, nome, elemento, fisico, disegno, gesto): sul domatore, metà della sua vita, come le Fauci.
SPECIALS = [
    ("fulmine_fossile", "Fulmine fossile", "lightning", False, "skybolt_hit", "cast"),
    ("picchiata_acciaio", "Picchiata d'acciaio", "metal", True, "coup_hit", "slam"),
    ("tempesta_deserto", "Tempesta del deserto", "air", False, "dust_devil_hit", "cast"),
]
# Quelli che il corpo in 3D fa con tutte e due le mani.
BOTH_HANDS = ["crollo", "picchiata_acciaio"]
# (file, nome, disegno, elementi, altezza, quanto sta sospeso, attacchi, speciale, mossa della linea)
BOSSES = [
    ("lombrico", "Lombrico corrotto", "lombrico_3", ["lightning", "earth"], 6.4, 0.0,
     ["frustata", "scosse", "crollo", "morso_pietra"], "fulmine_fossile", "lightning/skybolt"),
    ("squalo", "Squalo corrotto", "squalo_3", ["metal", "water"], 6.6, 0.8,
     ["testata", "getti", "pinnata", "maglio"], "picchiata_acciaio", "water/rogue_wave"),
    ("sfinge", "Sfinge corrotta", "sfinge_3", ["earth", "air"], 6.2, 0.0,
     ["artigliata", "raffica_sabbia", "colpo_ala", "sguardo_pietra"], "tempesta_deserto", "air/dust_devil"),
]

# I colpi di Squilibrio per metterlo a terra, dove non sono 5: la Sfinge vive del suo enigma.
STAGGER = {"sfinge": 4}

# La regola di ognuno (BossRuleData): genere (0 si carica, 1 resta piantato, 2 l'enigma), nome,
# frase, quanti, quanta parte del colpo prende chi non è il bersaglio.
RULES = {
    "lombrico": (0, "Si carica", "una carica a giro; a tre, il suo attacco prende tutti i mostri. A terra si scarica.", 3, 0.35),
    "squalo": (1, "Resta piantato", "dopo l'attacco speciale, il giro dopo ne fa uno in meno.", 1, 0.0),
    "sfinge": (2, "L'enigma", "comincia il giro con l'elemento che ti chiede: Squilibrio +1.", 1, 0.0),
}

# La parte che sta davanti al corpo (BossData.front_shape), a punti nello sprite da 256.
FRONTS = {
    "squalo": [(3, 188), (6, 180), (13, 175), (24, 172), (40, 177), (70, 182), (100, 188), (120, 189), (128, 194), (126, 203),
               (115, 214), (101, 221), (90, 222), (80, 219), (55, 217), (35, 212), (14, 206), (4, 200)],
}


# Chi si alza mentre si sceglie la mossa, e a che altezza (BossData.hover_watching).
WATCHING = {"squalo": 2.4}


# Come si muove nella tana (BossLairData): 0 scava, 1 piomba, 2 salta; la parte che resta
# piantata, il nome del colpo, dov'è quella parte nello sprite (davanti al centro, sopra i
# piedi, in parti dell'altezza), di quanti gradi si china, quanto sta sospeso.
LAIRS = {
    "lombrico": (0, "la testa", "Sbuca da sotto", (0.35, 0.66), 75.0, 0.0),
    "squalo": (1, "l'incudine", "Picchiata", (0.2, 0.2), 30.0, 1.4),
    "sfinge": (2, "la zampa", "Balzo", (0.28, 0.03), 14.0, 0.0),
}
# Il disegno della mossa della linea nella tana, per chi nella partita non ne ha uno.
LINE_SHEETS = {"sfinge": "vortex"}

# Chi va raddrizzato: di quanti gradi girare lo sprite (in senso orario) e dove ha gli occhi
# nello sprite da 256 (x, y, raggio). Lo Squalo è disegnato in picchiata, con la testa in
# basso: nel duello finirebbe sotto il menu.
TURNED = {"squalo": (23, [(93, 212, 6), (11.7, 195, 4.5)])}
SIDE = 512


def turn(name, sprite):
    """Scrive il disegno girato e la sua parte davanti; dice gli occhi per data/config/eyes.tres."""
    degrees, eyes = TURNED[name]
    big = Image.open("art/sprites/%s.png" % sprite).convert("RGBA").resize((1024, 1024), Image.LANCZOS)
    front = Image.new("L", big.size, 0)
    ImageDraw.Draw(front).polygon([(x * 4, y * 4) for x, y in FRONTS[name]], fill=255)
    around = Image.new("RGBA", (2048, 2048))
    around.paste(big, (512, 512))
    front_around = Image.new("L", around.size, 0)
    front_around.paste(front, (512, 512))
    around = around.rotate(-degrees, Image.BICUBIC)
    front_around = front_around.rotate(-degrees, Image.BICUBIC)
    left, top, right, bottom = around.getchannel("A").point(lambda a: 255 * (a > 127)).getbbox()
    side = round((right - left) * 1.02)
    corner = ((left + right - side) // 2, bottom + side // 100 - side)
    box = (corner[0], corner[1], corner[0] + side, corner[1] + side)
    os.makedirs(ART, exist_ok=True)
    around.crop(box).resize((SIDE, SIDE), Image.LANCZOS).save("%s/%s.png" % (ART, name))
    front_around.crop(box).resize((SIDE, SIDE), Image.LANCZOS).save("%s/%s_front.png" % (ART, name))
    angle = math.radians(degrees)
    places = []
    for x, y, radius in eyes:
        dx, dy = x * 4 - 512, y * 4 - 512
        places += [(dx * math.cos(angle) - dy * math.sin(angle) + 1024 - corner[0]) / side,
                   (dx * math.sin(angle) + dy * math.cos(angle) + 1024 - corner[1]) / side, radius * 4 / side]
    print("occhi di %s: PackedVector3Array(%s)" % (name, ", ".join("%.3f" % v for v in places)))


def ext(kind, path, key):
    return '[ext_resource type="%s" path="res://%s" id="%s"]\n' % (kind, path, key)


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as out:
        out.write(text)
    print(path)


def attack(name, title, element, physical, sheet, gesture, numbers):
    text = HEAD % "BossAttackData"
    text += ext("Script", "scripts/resources/boss_attack_data.gd", "1")
    text += ext("Resource", "data/types/%s.tres" % element, "2")
    text += ext("Resource", "data/vfx/%s.tres" % sheet, "3")
    text += '\n[resource]\nscript = ExtResource("1")\ndisplay_name = "%s"\ntype = ExtResource("2")\n' % title
    if not physical:
        text += "physical = false\n"
    text += 'hit_sheet = ExtResource("3")\n' + numbers
    if GESTURES.index(gesture):
        text += "gesture = %d\n" % GESTURES.index(gesture)
    if name in BOTH_HANDS:
        text += "both_hands = true\n"
    write("%s/attacks/%s.tres" % (OUT, name), text)


def main():
    for name, title, element, physical, damage, delays, ring, sheet, gesture in ATTACKS:
        attack(name, title, element, physical, sheet, gesture, "damage_per_hit = %.1f\nhit_delays = PackedFloat32Array(%s)\nring_seconds = %s\n"
               % (damage, ", ".join(str(d) for d in delays), ring))
    for name, title, element, physical, sheet, gesture in SPECIALS:
        attack(name, title, element, physical, sheet, gesture, "tamer_life_share = 0.5\nhit_delays = PackedFloat32Array(1.6)\nring_seconds = 1.3\n")
    for name, title, sprite, types, size, hover, attacks, special, line in BOSSES:
        if name in TURNED:
            turn(name, sprite)
        picture = "%s/%s.png" % (ART, name) if name in TURNED else "art/sprites/%s.png" % sprite
        text = HEAD % "MonsterData" + ext("Script", "scripts/resources/monster_data.gd", "1")
        text += ext("Texture2D", picture, "2")
        for k, element in enumerate(types):
            text += ext("Resource", "data/types/%s.tres" % element, "t%d" % k)
        text += '\n[resource]\nscript = ExtResource("1")\ndisplay_name = "%s"\nprimary_type = ExtResource("t0")\nsecondary_type = ExtResource("t1")\n' % title
        text += 'sprite = ExtResource("2")\nsprite_size = %s\n' % size + ("floats = true\n" if hover > 0 else "")
        write("%s/creatures/%s.tres" % (OUT, name), text)
        kind, title_of_rule, sentence, count, amount = RULES[name]
        write("%s/rules/%s.tres" % (OUT, name), HEAD % "BossRuleData" + ext("Script", "scripts/resources/boss_rule_data.gd", "1")
              + '\n[resource]\nscript = ExtResource("1")\nkind = %d\ndisplay_name = "%s"\ntext = "%s"\ncount = %d\namount = %s\n' % (kind, title_of_rule, sentence, count, amount))

        text = HEAD % "BossData" + ext("Script", "scripts/resources/boss_data.gd", "1")
        text += ext("Resource", "%s/creatures/%s.tres" % (OUT, name), "2")
        if name in FRONTS:
            text += ext("Texture2D", "%s/%s_front.png" % (ART, name), "f")
        text += ext("Script", "scripts/resources/type_data.gd", "3") + ext("Script", "scripts/resources/boss_attack_data.gd", "4")
        for k, element in enumerate(types):
            text += ext("Resource", "data/types/%s.tres" % element, "t%d" % k)
        for k, one in enumerate(attacks):
            text += ext("Resource", "%s/attacks/%s.tres" % (OUT, one), "a%d" % k)
        text += ext("Resource", "%s/attacks/%s.tres" % (OUT, special), "s") + ext("Resource", "data/moves/%s.tres" % line, "m")
        text += ext("Resource", "%s/rules/%s.tres" % (OUT, name), "r")
        way, part, blow, touch, lean, floats = LAIRS[name]
        text += ext("Script", "scripts/resources/boss_lair_data.gd", "l")
        if name in LINE_SHEETS:
            text += ext("Resource", "data/vfx/%s.tres" % LINE_SHEETS[name], "ls")
        text += ext("Resource", BODY, "body")
        text += '\n[sub_resource type="Resource" id="lair"]\nscript = ExtResource("l")\nway = %d\npart = "%s"\nblow = "%s"\ntouch = Vector2(%s, %s)\nlean = %s\nhover = %s\n' % (way, part, blow, *touch, lean, floats)
        text += 'line_sheet = ExtResource("ls")\n' if name in LINE_SHEETS else ""
        text += '\n[resource]\nscript = ExtResource("1")\ndisplay_name = "%s"\nbody = ExtResource("body")\nmonster = ExtResource("2")\nstage = 3\n' % title
        text += 'types = Array[ExtResource("3")]([%s])\n' % ", ".join('ExtResource("t%d")' % k for k in range(len(types)))
        text += "max_hp = 2000.0\nstagger_hits = %d\nstagger_growth = 1\nsprite_size = %s\n" % (STAGGER.get(name, 5), size) + ("hover = %s\nhover_watching = %s\n" % (hover, WATCHING[name]) if name in WATCHING else "")
        text += 'front_shape = ExtResource("f")\n' if name in FRONTS else ""
        text += 'attacks = Array[ExtResource("4")]([%s])\n' % ", ".join('ExtResource("a%d")' % k for k in range(len(attacks)))
        text += 'line_move = ExtResource("m")\nlair = SubResource("lair")\nspecial = ExtResource("s")\nrule = ExtResource("r")\n'
        write("%s/%s.tres" % (OUT, name), text)


if __name__ == "__main__":
    main()
