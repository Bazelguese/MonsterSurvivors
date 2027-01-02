# Come ogni boss si fa vivo nella brughiera prima della tana (BossVisitData, docs/superpowers/specs/
# 2027-01-01-eventi-brughiera-design.md, sezione 4): scrive data/bosses/visits/ e collega ogni visita al suo
# corpo (campo visit in data/bosses/bodies/). Frasi, numeri, suoni e inquadratura si cambiano qui.
# Dalla radice: python3 tools/boss_visits.py
import os
import re

# Le inquadrature: i punti si contano da lui, x di lato, y in alto, z verso il domatore.
VISITS = {
    "padrone": dict(
        form=0, display_name="Non sei solo", call_line="Qualcuno ti guarda da lontano",
        start_line="Ogni volta che si fa buio è più vicino: fermalo con le mosse",
        task="Colpiscilo prima che arrivi", price="Un tuo mostro resta fermo mezzo minuto",
        won_line="Non c'è più", lost_line="Ti ha raggiunto", lost_more="Un mostro resta dov'è mezzo minuto",
        seconds=75.0, needs=3, width=1.5, tall=5.4, camera=1.3, tilt=24.0,
        steps=[30.0, 24.0, 18.0, 12.5, 7.5], every=12.0, sides=[24.0, -27.0, 31.0, -38.0, 50.0], blink=(0.1, 0.4, 0.3),
        poses=["idle", "idle", "loom", "ready_snapR", "ready_slamR"], touch_seconds=2.4, keeps_seconds=30.0,
        sounds=dict(appear="padrone_creak", act="padrone_dark", hit="hit_weak", leave="padrone_breath"),
        shot=dict(seconds=3.0, look_from=(0, 3.4, 0), look_to=(0, 4.2, 0), tilt=(-2, -7), heading=(186, 180), distance=(24, 15), lens=34.0, eased=1.0,
                  moon_behind=(-3, 9, -60), moon_size=0.24, mist=(18, 0.03, 0.7, 0.6), rim=0.7, sound="padrone_drone")),
    "coro": dict(
        form=1, display_name="Ti fissano", call_line="L'erba è piena di facce",
        start_line="Muoviti: si girano tutte insieme. Una è in ritardo",
        task="Colpisci quella che si gira in ritardo", price="Non tornano più",
        won_line="Era lei", lost_line="Sono sparite", lost_more="Chi erano non lo sai",
        seconds=60.0, needs=1, width=1.1, tall=2.5, camera=1.25, tilt=36.0,
        count=7, ring=9.0, turn_step=1.3, turn_every=1.2, turn_seconds=0.13, late=0.6, lean=16.0, look_most=55.0, crowd=20, crowd_from=15.0, sunk_seconds=1.4,
        sounds=dict(appear="choir_rises", act="choir_turned", hit="choir_hurt", wrong="choir_scream", leave="choir_swallow"),
        shot=dict(seconds=3.0, look_from=(0, 1.4, -5), look_to=(0, 1.9, -6), tilt=(6, 1), heading=(184, 178), distance=(15, 12), lens=44.0, eased=1.0,
                  moon_behind=(4, 12, -60), moon_size=0.2, mist=(16, 0.03, 0.8, 0.66), rim=0.5, sound="choir_whisper")),
    "last_tamer": dict(
        form=2, display_name="Qualcosa sotto terra", call_line="La terra si muove sotto i piedi",
        start_line="Esci dai cerchi, e spezza le mani con le mosse",
        task="Spezza le mani: due mosse l'una", price="Chi prendono resta fermo",
        won_line="Le hai spezzate", lost_line="È tornato sotto terra", lost_more="Chi era non lo sai",
        seconds=60.0, needs=2, width=1.6, tall=4.5, camera=1.2, tilt=36.0,
        hands=3, apart=9.0, warning=2.5, out_seconds=15.0, radius=3.0, hits=2, damage=12.0, shove=5.0, lift=2.0, grow=2.6,
        sounds=dict(appear="lair_slam", act="lair_stir", hit="hit_weak", leave="lair_breath"),
        shot=dict(seconds=2.6, look_from=(0, 1.6, 0), look_to=(0, 2.4, 0), tilt=(3, -4), heading=(170, 186), distance=(15, 11), lens=42.0, eased=1.0,
                  moon_behind=(5, 11, -60), moon_size=0.22, mist=(14, 0.035, 0.75, 0.62), rim=0.6, sound="lair_rise")),
}


def value(v):
    if isinstance(v, str):
        return f'"{v}"'
    if isinstance(v, list):
        kind = "PackedStringArray" if isinstance(v[0], str) else "PackedFloat32Array"
        return f"{kind}({', '.join(value(x) for x in v)})"
    if isinstance(v, tuple):
        return f"Vector{len(v)}({', '.join(str(x) for x in v)})"
    return str(v)


os.makedirs("data/bosses/visits", exist_ok=True)
for name, visit in VISITS.items():
    visit = dict(visit)
    sounds, shot = visit.pop("sounds"), dict(visit.pop("shot"))
    files = {f"{part}_sound": sound for part, sound in sounds.items()}
    files["shot"] = shot.pop("sound")
    text = '[gd_resource type="Resource" script_class="BossVisitData" format=3]\n\n'
    text += '[ext_resource type="Script" path="res://scripts/resources/boss_visit_data.gd" id="1"]\n[ext_resource type="Script" path="res://scripts/zones_spike/zones_shot.gd" id="2"]\n'
    for sound in sorted(set(files.values())):
        text += f'[ext_resource type="Resource" path="res://data/sounds/{sound}.tres" id="{sound}"]\n'
    text += '\n[sub_resource type="Resource" id="shot"]\nscript = ExtResource("2")\n' + "".join(f"{k} = {value(v)}\n" for k, v in shot.items()) + f'sound = ExtResource("{files["shot"]}")\n'
    text += '\n[resource]\nscript = ExtResource("1")\n' + "".join(f"{k} = {value(v)}\n" for k, v in visit.items())
    text += 'shot = SubResource("shot")\n' + "".join(f'{k} = ExtResource("{v}")\n' for k, v in files.items() if k != "shot")
    open(f"data/bosses/visits/{name}.tres", "w").write(text)
    path = f"data/bosses/bodies/{name}.tres"
    body = open(path).read()
    if "data/bosses/visits/" not in body:
        last = list(re.finditer(r"^\[ext_resource .*\]\n", body, re.M))[-1]
        body = body[:last.end()] + f'[ext_resource type="Resource" path="res://data/bosses/visits/{name}.tres" id="visit"]\n' + body[last.end():]
        body = body.rstrip("\n") + '\nvisit = ExtResource("visit")\n'
        open(path, "w").write(body)
print(len(VISITS), "visite")
