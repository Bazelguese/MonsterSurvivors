"""Scrive i tre boss nuovi (docs/PIANO_BOSS_SORTEGGIO.md, passo S1): attacchi, regola
e numeri, in data/bosses/. Come si vedono lo dice il corpo in 3D (BODY). Rampasso è scritto a mano e
non si tocca.
Uso, dalla cartella del progetto:
    python3 tools/boss_data.py
"""
import os

OUT = "data/bosses"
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
# (file, nome, elementi, attacchi, speciale, mossa della linea)
BOSSES = [
    ("lombrico", "Lombrico corrotto", ["lightning", "earth"],
     ["frustata", "scosse", "crollo", "morso_pietra"], "fulmine_fossile", "lightning/skybolt"),
    ("squalo", "Squalo corrotto", ["metal", "water"],
     ["testata", "getti", "pinnata", "maglio"], "picchiata_acciaio", "water/rogue_wave"),
    ("sfinge", "Sfinge corrotta", ["earth", "air"],
     ["artigliata", "raffica_sabbia", "colpo_ala", "sguardo_pietra"], "tempesta_deserto", "air/dust_devil"),
]

# I colpi di Squilibrio per metterlo a terra, dove non sono 5: la Sfinge vive del suo enigma.
STAGGER = {"sfinge": 4}

# La regola di ognuno (BossRuleData): genere (0 si carica, 1 resta piantato, 2 l'enigma), nome,
# frase, quanti, quanta parte del colpo prende chi non è il bersaglio.
RULES = {
    "lombrico": (0, "Si carica", "una carica a giro; a tre, il suo attacco prende tutti i mostri. A terra si scarica.", 3, 0.2),
    "squalo": (1, "Resta piantato", "dopo l'attacco speciale, il giro dopo ne fa uno in meno.", 1, 0.0),
    "sfinge": (2, "L'enigma", "comincia il giro con l'elemento che ti chiede: Squilibrio +1.", 1, 0.0),
}

# Il disegno della mossa della linea nella tana, per chi nella partita non ne ha uno.
LINE_SHEETS = {"sfinge": "vortex"}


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
    for name, title, types, attacks, special, line in BOSSES:
        kind, title_of_rule, sentence, count, amount = RULES[name]
        write("%s/rules/%s.tres" % (OUT, name), HEAD % "BossRuleData" + ext("Script", "scripts/resources/boss_rule_data.gd", "1")
              + '\n[resource]\nscript = ExtResource("1")\nkind = %d\ndisplay_name = "%s"\ntext = "%s"\ncount = %d\namount = %s\n' % (kind, title_of_rule, sentence, count, amount))

        text = HEAD % "BossData" + ext("Script", "scripts/resources/boss_data.gd", "1")
        text += ext("Script", "scripts/resources/type_data.gd", "3") + ext("Script", "scripts/resources/boss_attack_data.gd", "4")
        for k, element in enumerate(types):
            text += ext("Resource", "data/types/%s.tres" % element, "t%d" % k)
        for k, one in enumerate(attacks):
            text += ext("Resource", "%s/attacks/%s.tres" % (OUT, one), "a%d" % k)
        text += ext("Resource", "%s/attacks/%s.tres" % (OUT, special), "s") + ext("Resource", "data/moves/%s.tres" % line, "m")
        text += ext("Resource", "%s/rules/%s.tres" % (OUT, name), "r")
        if name in LINE_SHEETS:
            text += ext("Resource", "data/vfx/%s.tres" % LINE_SHEETS[name], "ls")
        text += ext("Resource", BODY, "body")
        text += '\n[resource]\nscript = ExtResource("1")\ndisplay_name = "%s"\nbody = ExtResource("body")\n' % title
        text += 'types = Array[ExtResource("3")]([%s])\n' % ", ".join('ExtResource("t%d")' % k for k in range(len(types)))
        text += "max_hp = 2000.0\nstagger_hits = %d\nstagger_growth = 1\n" % STAGGER.get(name, 5)
        text += 'attacks = Array[ExtResource("4")]([%s])\n' % ", ".join('ExtResource("a%d")' % k for k in range(len(attacks)))
        text += 'line_move = ExtResource("m")\n' + ('lair_line_sheet = ExtResource("ls")\n' if name in LINE_SHEETS else "")
        text += 'special = ExtResource("s")\nrule = ExtResource("r")\n'
        write("%s/%s.tres" % (OUT, name), text)


if __name__ == "__main__":
    main()
