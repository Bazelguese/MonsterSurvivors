"""La giornata, le luci e la ripresa di ogni habitat ("Chi ti segue?"): da qui escono data/habitats/*.tres.
python3 -B tools/habitat_days.py riscrive i dati col terreno che c'è già; tools/habitat_model.py rifà anche i modelli.

Una riga per cosa, coi campi divisi da |:
  air|cielo|ambiente|forza|nebbia|densità        omni|dove|colore|forza|raggio[|s = fa ombra]
  spot|dove|verso dove|colore|forza|raggio|gradi  soft|dove|largo|alto|colore|0 sbuffo, 1 fascio|inclinazione
  motes|dove|area|quanti|colore|misura            moon|dove|grande|colore
  water|  fall|x,z                                arrive|occhio|sguardo|lente (come la telecamera ci arriva)
  near|quanto lontana lo segue|quanto più in alto stand|dove prova le mosse
  crumbs|cosa salta via mangiando                 sound|suono|quanto
  do|stay|dove|secondi|1 = guarda a destra|movimento delle ossa      do|dig = mangia o scava
  do|walk|dove|secondi|destra    do|hop o fly|dove|secondi|destra|quanto si alza    do|swim|dove|secondi|destra
Il giorno gira in tondo: l'ultima riga riporta dove comincia la prima. "nest" è il letto; quota 0 = per terra."""
import json, os, re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
DAYS = {}

# Fuoco: la fornace crollata.
DAYS["fire"] = """
air|10141f|68708c|1.35|1c1a26|0.012
omni|0.2,1.4,-4.6|ff8a40|3.9|10|s
omni|0.2,0.7,-7.6|ff5a18|3|4
omni|4.3,2.2,-1.3|ffb070|0.9|4.5|s
spot|-2.5,9.5,-1.0|-2.6,0,-1.8|b8ccff|9|15|24
omni|0,3.6,4.8|b0a8c0|1.6|13|s
soft|0.2,1.6,-5.6|5|4.6|ff702830|0|0
moon|-9,17,-60|3.2|e8dcd0
motes|0.2,2.4,-4.8|2.6,5,2.4|60|ff9a40|0.035
motes|0,2,-1|12,4,6|30|a89c98|0.016
arrive|-1.0,3.0,8.4|0.2,2.1,-3.4|50
stand|0.6,0,-1.7
crumbs|7a3f22
sound|moor_fire|0.35
do|stay|nest|3.2|0|tired
do|stay|nest|0.9|0|call
do|walk|3.0,0,-1.8|1.0|0
do|walk|-1.3,0,-2.2|1.9|0
do|dig|-1.7,0,-2.45|2.2|0|place
do|walk|-0.2,0,-1.9|0.9|1
do|stay|-0.2,0,-1.9|1.0|1|cast
do|hop|1.3,0,-2.0|0.7|1|0.8
do|hop|0.0,0,-1.7|0.7|0|0.8
do|walk|2.6,0,-1.8|1.4|1
do|stay|2.6,0,-1.8|0.6|1|help
do|stay|2.6,0,-1.8|0.4|0|stand
do|stay|2.6,0,-1.8|1.6|0|joy
do|walk|nest|1.5|1
"""

# Acqua: la grotta allagata.
DAYS["water"] = """
air|0a141e|5c7490|1.35|0f202c|0.014
spot|1.2,9.8,-4.6|0.4,0,-2.9|bcdcff|15|17|30
omni|-4.6,1.9,-.6|ffcf90|1.9|5|s
omni|0.4,1.2,-3.6|58e0dc|0.9|6
omni|5.6,2.3,-1.3|c8dcff|2.2|5.5|s
omni|1.9,6,-6.4|b8d8ff|3|7
omni|0,3.4,4.6|a8c0e0|1.0|13|s
fall|1.9,-7.0
soft|1.0,4.6,-4.4|4.6|9.5|b8dcff22|1|0
soft|1.9,0.7,-6.3|4.6|2.2|c8e8ff50|0|0
water|0,0,0
motes|0.5,1.8,-2.5|12,3.2,6|34|a8fff0|0.035
motes|1.9,0.7,-6.2|4.4,1.6,1.4|60|d8f0ff|0.03
arrive|1.8,2.6,8.2|0.6,2.2,-4.0|50
stand|-0.1,0,-2.5
crumbs|6fa8a8
sound|hub_fall|0.4
do|stay|-5.65,0.24,-1.75|3.6|1|tired
do|stay|-5.65,0.24,-1.75|0.8|1|call
do|hop|-3.7,0,-2.3|0.8|1|0.6
do|hop|-1.9,0,-1.5|0.75|1|0.55
do|hop|-0.1,0,-2.5|0.75|1|0.55
do|stay|-0.1,0,-2.5|0.7|1|cast
do|hop|0.75,-0.55,-0.7|0.8|1|0.8
do|swim|1.2,-0.5,-0.5|3.0|1
do|hop|1.75,0,-1.7|0.8|1|0.5
do|hop|3.3,0,-2.6|0.75|1|0.55
do|hop|5.55,0,-3.0|0.75|1|0.5
do|dig|5.55,0,-3.0|1.8|1|place
do|stay|5.55,0,-3.0|0.3|0|stand
do|stay|5.55,0,-3.0|1.6|0|joy
do|hop|3.3,0,-2.6|1.05|0|0.5
do|hop|1.75,0,-1.7|1.05|0|0.55
do|hop|-0.1,0,-2.5|1.05|0|0.55
do|hop|-1.9,0,-1.5|1.05|0|0.55
do|hop|-3.7,0,-2.3|1.05|0|0.55
do|hop|-5.65,0.24,-1.75|1.05|0|0.6
"""

# Terra: la sala scavata.
DAYS["earth"] = """
air|0a0807|5c6080|1.3|14121a|0.012
spot|-1.9,8.6,-3.1|-1.6,0,-2.3|bcd4ff|22|14|21
omni|-4.0,2.1,-4.2|a87cff|1.5|6.5|s
omni|4.5,2.2,-2.6|ffbe7a|1.5|6|s
omni|-6.4,1.0,0.2|58e8cc|0.7|4
omni|2.8,0.9,-4.1|58e8cc|0.5|2.6
omni|-0.6,4.0,4.4|c8c4e0|1.5|12|s
omni|10.8,3.8,-4.2|9ab4ff|1.6|6
soft|-1.8,3.4,-2.6|2.6|7.5|b8ccff20|1|-2
omni|5.7,2.2,1.6|ffcf98|2.0|5
motes|-1.7,2.4,-2.5|1.7,5,1.6|70|dce8ff|0.022
motes|0,2,0|13,4,6|40|c8a888|0.016
arrive|-1.6,3.0,8.6|0.4,1.9,-3.0|50
stand|0.8,0,-1.9
crumbs|5a4638
sound|lake_wind_low|0.12
do|stay|4.9,0,-4.0|3.4|0|tired
do|stay|4.9,0,-4.0|0.9|0|call
do|walk|3.4,0,-2.3|1.3|0
do|walk|0.6,0,-2.4|2.0|0
do|walk|-0.1,0,-3.7|0.9|0
do|dig|-0.1,0,-3.7|1.9|0|place
do|walk|1.6,0,-1.6|1.5|1
do|walk|4.9,0,-0.35|2.3|1
do|dig|4.9,0,-0.35|2.7|1|place
do|stay|4.9,0,-0.35|0.35|0|stand
do|stay|4.9,0,-0.35|1.6|0|joy
do|walk|3.4,0,-2.2|1.8|0
do|walk|4.9,0,-4.0|1.6|1
"""

# Natura: il sottobosco visto dal basso.
DAYS["nature"] = """
air|0b1a1c|60807a|1.1|12241f|0.030
spot|-1.2,9.0,-1.4|-0.8,0,-1.8|cfe8e0|15|14|26
spot|5.6,8.5,-6.5|3.0,0,-4.0|bfe0ff|10|14|26
omni|4.3,1.3,-1.9|c8f0b0|1.2|4.5|s
omni|-3.6,2.4,-1.4|ffe8b0|1.3|5.5|s
omni|0,3.6,4.8|98b8b0|0.8|13|s
soft|-1.0,4.0,-1.8|3.2|8.5|c8f0e022|1|0
motes|0,2,-1|13,4,6|46|d8ffc0|0.028
motes|-0.8,3,-1.6|2.6,6,2|50|e0fff0|0.02
arrive|-0.8,2.3,8.4|0.2,2.1,-3.4|50
stand|0.2,0,-1.9
crumbs|7f9a5c
sound|lake_wind_low|0.12
do|stay|nest|3.4|0|tired
do|stay|nest|0.9|0|call
do|walk|2.2,0,-1.6|2.0|0
do|walk|0.4,0,-2.0|1.7|0
do|walk|-1.6,0,-1.5|1.8|0
do|walk|-2.7,0,-2.0|1.2|0
do|dig|-2.7,0,-2.0|2.9|0|place
do|walk|-2.0,0,-1.8|1.0|1
do|stay|-2.0,0,-1.8|0.5|0|stand
do|stay|-2.0,0,-1.8|2.2|0|joy
do|walk|0.4,0,-2.0|2.4|1
do|walk|2.6,0,-1.7|2.2|1
do|walk|nest|2.2|1
"""

# Aria: la mensola sulla parete a picco.
DAYS["air"] = """
air|1a2a44|6c84a8|1.15|2c4260|0.011
spot|8,12,7|-1,0,-3.5|cfe0ff|17|26|34
omni|-4.6,2.0,-1.6|ffd8a0|1.1|4.5|s
omni|5.8,4.2,-.6|c8dcff|1.0|6|s
omni|0,3.4,5.4|90a8d0|0.8|14
moon|15,17,-60|5.5|f0ece0
soft|15,17,-58|26|26|c0d4f040|0|0
soft|0,-5.5,-7|34|7|a8c0e070|0|0
soft|10,-4.6,-3|26|6|a8c0e060|0|0
soft|14,-6,-26|80|16|90a8c890|0|0
motes|2,2,-1|16,7,7|60|e0ecff|0.022
arrive|3.4,3.2,10.0|1.6,1.9,-3.0|50
stand|-1.2,0,-2.4
crumbs|d8b878
sound|lake_wind_low|0.5
do|stay|nest|3.4|1|tired
do|stay|nest|0.9|1|call
do|fly|-3.2,1.6,-2.4|0.9|1|0.4
do|fly|-1.05,0.06,-2.45|1.2|1|0.5
do|dig|-1.05,0.06,-2.45|2.0|1|place
do|fly|2.4,1.0,-0.6|1.1|1|0.4
do|fly|6.6,2.2,0.9|1.7|1|0.35
do|fly|3.8,3.4,0.6|1.5|0|0.35
do|fly|5.4,2.45,-2.2|1.4|1|0.5
do|stay|5.4,2.45,-2.2|0.9|0|stand
do|stay|5.4,2.45,-2.2|1.8|0|joy
do|fly|2.6,2.6,-0.4|1.3|0|0.5
do|fly|-2.4,1.5,-1.8|1.7|0|0.5
do|fly|nest|1.2|0|0.3
"""

# Fulmine: la chioma dell'albero colpito.
DAYS["lightning"] = """
air|141626|6a6c8c|1.05|20243c|0.014
omni|0,1.7,-4.0|ffd850|2.6|7|s
omni|4.6,2.2,-1.5|ffe0a0|1.3|5|s
omni|-4.4,2.4,-1.8|ffe0a0|1.4|5.5|s
spot|-3,12,5|0,0,-3|b8c0ff|12|24|30
omni|0,3.6,5|8c94c8|0.9|14|s
soft|0,1.6,-3.7|3.4|5.4|ffd85038|0|0
soft|0,-5,-5|34|7|5c6490a0|0|0
motes|0,1.8,-3.6|3,4,1.6|50|fff080|0.03
motes|0,2,0|13,5,6|30|c8c8a0|0.016
arrive|-1.2,3.0,9.0|0.2,2.6,-3.6|52
stand|0.0,0,-2.8
crumbs|d8a040
sound|lake_wind_low|0.25
do|stay|nest|3.4|0|tired
do|stay|nest|0.9|0|call
do|hop|3.0,0,-2.7|0.9|0|0.6
do|hop|1.5,0,-2.6|0.7|0|0.7
do|hop|0.4,0,-2.8|0.7|0|0.6
do|stay|0.4,0,-2.8|1.2|0|help
do|stay|0.4,0,-2.8|1.0|0|cast
do|hop|-1.2,0,-2.6|0.75|0|0.7
do|hop|-2.7,0,-2.75|0.75|0|0.7
do|dig|-2.7,0,-2.75|2.6|0|place
do|stay|-2.7,0,-2.75|1.6|0|triumph
do|stay|-2.7,0,-2.75|0.5|0|stand
do|stay|-2.7,0,-2.75|1.6|0|joy
do|hop|-1.0,0,-2.6|0.75|1|0.7
do|hop|0.8,0,-2.7|0.75|1|0.7
do|hop|2.8,0,-2.8|0.75|1|0.7
do|hop|nest|0.75|1|0.6
"""

# Metallo: il ventre del relitto.
DAYS["metal"] = """
air|0a121c|60789a|1.25|101a24|0.013
spot|-1.8,8.6,-3.4|-1.6,0,-1.0|bcd8ff|16|15|26
omni|-1.3,3.1,-2.5|ffdf98|2.2|7|s
omni|4.6,2.0,-.9|ffc890|1.7|5|s
omni|1.9,2.7,-4.8|88c8e0|1.0|4
omni|0,3.4,4.8|a0b0c8|1.5|14|s
soft|-1.7,4.0,-3.6|3.6|8|b8d0ff22|1|0
soft|-1.3,3.2,-2.55|1.6|1.6|ffe0a040|0|0
moon|-13,24,-50|2.8|dce8f0
motes|-1.7,3,-2.2|2.6,6,2.4|60|c8dcff|0.022
motes|0,2,0|13,4,6|34|b0a898|0.016
arrive|1.4,3.0,8.4|0.0,2.3,-3.4|50
stand|-0.6,0,-2.0
crumbs|8a8e92
sound|lake_wind_low|0.16
do|stay|nest|3.4|0|tired
do|stay|nest|0.9|0|call
do|walk|1.7,0,-2.2|2.0|0
do|dig|1.5,0,-2.3|2.4|0|place
do|walk|-2.6,0,-2.2|2.5|0
do|dig|-3.0,0,-2.45|1.9|0|place
do|stay|-3.0,0,-2.45|1.2|0|help
do|walk|-1.4,0,-2.0|1.5|1
do|stay|-1.4,0,-2.0|0.5|0|stand
do|stay|-1.4,0,-2.0|1.8|0|joy
do|walk|2.0,0,-2.1|2.8|1
do|walk|nest|2.4|1
"""

# Corruzione: la tana sotto l'albero morto.
DAYS["corruption"] = """
air|1e1828|74688c|1.15|2a2038|0.020
omni|-1.6,2.7,-2.7|ffcf88|2.6|8|s
omni|4.6,2.0,-1.4|ffb890|1.2|4.6|s
omni|0.4,1.4,-6.4|ff78b0|1.6|6
omni|7,0.9,.4|ff78b0|0.9|4
omni|-7,0.9,.4|ff78b0|0.9|4
omni|0,3.2,4.8|9c90b8|0.9|13|s
soft|-1.6,2.7,-2.95|1.7|1.7|ffd09048|0|0
omni|-3.6,2.0,-1.4|ffd8a8|1.7|5
motes|0,2,-2|13,4,7|46|ff98c8|0.028
arrive|0.6,2.8,8.4|0.0,2.2,-3.6|52
stand|-0.4,0,-2.1
crumbs|f0a020
sound|lake_wind_low|0.2
do|stay|nest|3.4|0|tired
do|stay|nest|0.9|0|call
do|walk|2.1,0,-2.2|1.7|0
do|dig|1.7,0,-2.5|2.3|0|place
do|walk|-2.3,0,-2.1|2.6|0
do|dig|-2.6,0,-2.3|2.2|0|place
do|stay|-2.6,0,-2.3|1.0|0|help
do|walk|-1.6,0,-2.0|0.9|1
do|stay|-1.6,0,-2.0|0.4|0|stand
do|stay|-1.6,0,-2.0|1.8|0|joy
do|walk|2.4,0,-2.2|2.8|1
do|walk|nest|1.9|1
"""


def color(text):
    v = [int(text[i:i + 2], 16) / 255 for i in range(0, len(text), 2)]
    return "Color(%s)" % ", ".join("%.4g" % x for x in (v + [1.0])[:4])


vec = lambda t: "Vector3(%s)" % ", ".join("%g" % float(x) for x in t.split(","))
KINDS = {"light": "HabitatLight", "glow": "HabitatGlow", "motes": "HabitatMotes", "step": "HabitatStep"}
DOES = {"stay": 0, "dig": 1, "walk": 2, "hop": 3, "fly": 4, "swim": 5}


def write(name, spots):
    """spots = {ground: {at, step, wide, rows}, nest: [x, y, z]}, dal modello."""
    nest = ",".join("%.3f" % x for x in spots["nest"]) if "nest" in spots else ""
    subs, lists, own, sound = [], {k: [] for k in KINDS}, [], None
    def sub(kind, rows): i = "%s%d" % (kind, len(lists[kind])); lists[kind].append(i); subs.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("%s")\n%s\n' % (i, kind, "\n".join(rows)))
    for line in DAYS[name].strip().split("\n"):
        r = line.replace("|nest|", "|%s|" % nest).split("|"); k = r[0]
        if k == "air": own += ["sky = " + color(r[1]), "ambient = " + color(r[2]), "ambient_energy = " + r[3], "fog = " + color(r[4]), "fog_density = " + r[5]]
        elif k == "omni": sub("light", ["at = " + vec(r[1]), "color = " + color(r[2]), "energy = " + r[3], "reach = " + r[4]] + (["has_shadow = true"] if len(r) > 5 else []))
        elif k == "spot": sub("light", ["at = " + vec(r[1]), "color = " + color(r[3]), "energy = " + r[4], "reach = " + r[5], "has_shadow = true", "is_beam = true", "aim = " + vec(r[2]), "angle = " + r[6]])
        elif k == "soft": sub("glow", ["at = " + vec(r[1]), "size = Vector2(%s, %s)" % (r[2], r[3]), "color = " + color(r[4])] + (["is_shaft = true"] if r[5] == "1" else []) + (["tilt_degrees = " + r[6]] if float(r[6]) else []))
        elif k == "motes": sub("motes", ["at = " + vec(r[1]), "area = " + vec(r[2]), "count = " + r[3], "color = " + color(r[4]), "size = " + r[5]])
        elif k == "moon": own += ["moon = " + vec(r[1]), "moon_size = " + r[2], "moon_color = " + color(r[3])]
        elif k == "water": own += ["has_water = true"]
        elif k == "fall": own += ["has_fall = true", "fall = Vector2(%s)" % r[1].replace(",", ", ")]
        elif k == "arrive": own += ["arrive_eye = " + vec(r[1]), "arrive_look = " + vec(r[2]), "arrive_fov = " + r[3]]
        elif k == "near": own += ["near = " + r[1], "rise = " + r[2]]
        elif k == "stand": own += ["stand = " + vec(r[1])]
        elif k == "crumbs": own += ["crumbs = " + color(r[1])]
        elif k == "sound": sound = r[1]; own += ['sound = ExtResource("sound")', "sound_level = " + r[2]]
        elif k == "do":
            rows = ["does = %d" % DOES[r[1]], "to = " + vec(r[2]), "seconds = " + r[3]] + (["looks_right = true"] if r[4] == "1" else [])
            sub("step", rows + (['role = "%s"' % r[5]] if r[1] in ("stay", "dig") else ["height = " + r[5]] if r[1] in ("hop", "fly") else []))
        else: raise ValueError(line)
    g = spots["ground"]; path = os.path.join(ROOT, "data", "habitats", name + ".tres")
    text = '[gd_resource type="Resource" script_class="HabitatData" format=3]\n\n[ext_resource type="Script" path="res://scripts/resources/habitat_data.gd" id="data"]\n'
    for k in KINDS: text += '[ext_resource type="Script" path="res://scripts/resources/habitat_%s.gd" id="%s"]\n' % (k, k)
    text += '[ext_resource type="Resource" path="res://data/types/%s.tres" id="type"]\n' % name + ('[ext_resource type="Resource" path="res://data/sounds/%s.tres" id="sound"]\n' % sound if sound else "")
    arr = lambda k: 'Array[ExtResource("%s")]([%s])' % (k, ", ".join('SubResource("%s")' % i for i in lists[k]))
    text += "\n" + "\n".join(subs) + '\n[resource]\nscript = ExtResource("data")\nelement = ExtResource("type")\nmodel = "res://art/habitats/%s.glb"\n' % name
    text += "ground_from = Vector2(%g, %g)\nground_step = %g\nground_wide = %d\nground = PackedFloat32Array(%s)\n" % (*g["at"], g["step"], g["wide"], ", ".join("%g" % x for x in g["rows"]))
    text += "nest = %s\n" % vec(nest) if nest else ""
    text += "\n".join(own) + "\nlights = %s\nglows = %s\nmotes = %s\nday = %s\n" % tuple(arr(k) for k in KINDS)
    os.makedirs(os.path.dirname(path), exist_ok=True); open(path, "w").write(text)


def known(name):
    """Terreno e letto già scritti."""
    t = open(os.path.join(ROOT, "data", "habitats", name + ".tres")).read(); num = lambda s: [float(x) for x in s.split(",")]
    out = dict(ground=dict(at=num(re.search(r"^ground_from = Vector2\((.*)\)", t, re.M)[1]), step=float(re.search(r"^ground_step = (.*)", t, re.M)[1]), wide=int(re.search(r"^ground_wide = (.*)", t, re.M)[1]), rows=num(re.search(r"^ground = PackedFloat32Array\((.*)\)", t, re.M)[1])))
    found = re.search(r"^nest = Vector3\((.*)\)", t, re.M)
    return dict(out, nest=num(found[1])) if found else out


if __name__ == "__main__":
    for one in DAYS: write(one, known(one))
    print("Scritti %d habitat" % len(DAYS))
