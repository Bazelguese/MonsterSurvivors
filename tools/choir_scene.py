#!/usr/bin/env python3
"""Le tre scene del Coro nella brughiera, una riga per inquadratura (docs/superpowers/specs/2026-12-27-boss-coro-design.md, "Le tre scene"):
l'ingresso nella tana, la caduta e l'arrivo delle 20:00. Scrive data/config/zones_coro_entrance.tres, _fall.tres e _rise.tres. Si cambiano qui.
L'idea che le lega: nessuno ti guarda, poi ti guardano tutti. Attrezzi e punti sono quelli di padrone_scene.py.
    python3 tools/choir_scene.py"""
import os

import padrone_scene as p
from padrone_scene import AHEAD, BOSS, FRONT, HAND, SIDE_MOON, SPOT, TAMER, V, cam, noise, shot, spots, tamer

p.OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data/config/zones_coro_%s.tres")
# Collo, facce, fiato e stoffa suonano da sé, coi movimenti (tools/choir_bake.py): qui solo quello che gli sta attorno.
p.SOUNDS = dict(p.SOUNDS, dodge="lair_dodge", name="choir_name", crush="choir_slam", poise="choir_poise", weight="lair_crush")
p.SLAMS = {"fall": "weight"}
LOW, THICK = dict(mist=V(12, .045, .8, .45)), dict(mist=V(6, .06, .7, .5))
QUIET = dict(skip_shown="false")


def coro(move, at, start=0, light=.6, facing=0, reach=None, one=False, eyes=1):
    """Cosa fa il Coro, dove sta, da che secondo; verso dove si tende; se gli occhi da guardare sono quelli di una faccia sola."""
    d = p.boss(move, start, at, facing, light, eyes)
    if reach:
        d["boss_reach"] = V(*reach)
    if one:
        d["boss_one"] = "true"
    return d


# --- L'ingresso. Lui è laggiù, fermo: un mucchio. Il domatore si ferma in HERE; dopo il tuffo sta in SAFE ---
THERE, HERE, SAFE = (0, -9), (0, 4.4), (4.3, 5.3)
OUT = dict(monsters=spots(-3.6, 6.6, 7.2, 8.6, -5.6, 8.6, 5.0, 10.8))      # nel posto dove si butterà non c'è nessuno
SEEN = dict(boss_seen="false", mist=V(6, .055, .7, .6), key_power=1.2, rim=.9)

ENTRANCE = [
    shot("nessuno ti guarda", 4.6, cam((0, 2.6, 0), 9, 180, 27, 44, tilt_to=3, distance_to=22), LOW, tamer(9.6, to=(0, 6.6), move="idle"), coro("asleep", THERE, light=.35), noise(("wind", 0)),
         opens_in=1.6, crowd_hole=15, crowd_lane=3, rim=.6, monsters=spots(-3.6, 10.6, 3.4, 11.4, -5.6, 12.6, 5.4, 13), tamer_look=AHEAD),
    # Da vicino: mani e nuche.
    shot("tutti di spalle", 3.4, OUT, cam((.95, 2.4, 4.6), -4, 180, 4.1, 44, distance_to=3.7), LOW, FRONT, tamer(4.4, x=0), coro("asleep", THERE, 2, light=.75), rim=1, key_power=.3),
    shot("una si volta", 2.7, OUT, cam((.4, -.1, 0), 2, 180, 6.6, 40, distance_to=5.6), LOW, FRONT, tamer(4.4), coro("one", THERE, light=.9, one=True), noise(("heart", 1.15)), on_eyes="true", key_power=.6, rim=.7),
    # Resta su di lei; poi, insieme, tutte le altre. Nessun rumore: si gira anche l'orda.
    shot("tutte", 2.6, OUT, cam((.4, -.1, 0), 2, 180, 9.5, 44, distance_to=13.5), LOW, FRONT, tamer(4.4), coro("all", THERE, light=.9, one=True), noise(("drone", 1.0)), on_eyes="true", key_power=.6, rim=.7, crowd_stares_at=.8),
    # Contro la luna: non erano tante persone, è una cosa sola.
    shot("si alza", 3.6, OUT, cam((0, 4.8, -3), -4, 112, 22, 42, distance_to=20.5), LOW, tamer(4.4), coro("unfolds", THERE, light=.45), moon_behind=SIDE_MOON, rim=1),
    # Coi loro occhi, tre stacchi: ognuno lo guarda da una parte.
    shot("come ti vedono", .65, OUT, SEEN, FRONT, cam((0, 1.3, 4.4), 50, 10, 6, 40, distance_to=5.7), tamer(4.4), noise(("heart", 0)), roll=V(-9, -8)),
    shot("come ti vede un altro", .65, OUT, SEEN, FRONT, cam((0, 1.55, 4.4), 12, -38, 3.0, 40, distance_to=2.85), tamer(4.4), roll=V(6, 5)),
    shot("e un altro", .75, OUT, SEEN, FRONT, cam((0, 1.7, 4.4), 24, 52, 2.0, 34, distance_to=1.85), tamer(4.4), roll=V(-4, -3)),
    # Il collo gli gira attorno. Bocche aperte, nessuna voce.
    shot("in mezzo a loro", 3.6, OUT, cam((0, 2.1, 4.4), -14, 14, 4.8, 52, heading_to=2, distance_to=4.4), THICK, FRONT, tamer(4.4), coro("rings", THERE, 1.0, light=1, reach=HERE), key_power=.7, rim=.8, sway=.2, tamer_look=SPOT, tamer_look_spot=V(0, 3.4, 1)),
    shot("sopra di lui", 1.7, OUT, cam((.2, 3.6, 4.0), -20, 172, 7.8, 54, distance_to=7.3), LOW, FRONT, tamer(4.4), coro("ready_slamL", THERE, light=.9, reach=HERE), noise(("poise", 0)), key_power=.5, rim=1, tamer_look=SPOT, tamer_look_spot=V(0, 4, .5)),
    shot("si butta", 1.7, OUT, QUIET, cam((0, 3.4, -2), -2, 248, 19, 44, distance_to=18), LOW, tamer(4.4, to=SAFE, facing_to=204, move="dodge", tamer_when=V(.14, 1.2), tamer_darts="true"),
         coro("ready_slamL", THERE, light=.5, reach=HERE), noise(("fall", 0), ("dodge", .14)), slam_at=.62, slam_takes=.6, slam_spot=V(*HERE), moon_behind=V(-110, 22, -44), rim=1, tamer_look=HAND),
    shot("il nome", 3.8, OUT, QUIET, cam((1.6, 2.9, 5.0), -9, 173, 6.0, 52, distance_to=7.0), LOW, FRONT, tamer(SAFE[1], x=SAFE[0], facing=204, facing_to=200, move="dodge"), coro("idle", THERE, 2, light=.8), noise(("name", 0)),
         name_at=.6, key_power=.3, rim=1, crowd_stares_at=0),
]

# --- La caduta: lui è in (0, -2), il domatore davanti ---
DOWN = dict(QUIET, monsters=spots(-3.4, 6.0, 3.2, 6.6, -5.4, 7.6, 5.2, 8.0), crowd_gone="true")
LIES = (0, -2)
FAR = dict(monsters=spots(-9, 9, 9, 9, -11, 9, 11, 9))      # fuori campo
FALL = [
    # Le mani mollano tutte insieme; quando cede la stoffa, l'urto fa volare via l'orda.
    shot("mollano tutte", 3.0, DOWN, cam((0, 3.6, .5), -2, 112, 18, 42, distance_to=17), LOW, tamer(6.4), coro("fall", LIES, light=.55), crowd_gone="false", crowd_hole=9, moon_behind=SIDE_MOON, rim=1, opens_in=.3),
    shot("silenzio", 2.6, DOWN, cam((0, 1.0, 1.5), 20, 200, 25, 40, distance_to=23.5), LOW, tamer(6.8), coro("downed", LIES, light=.5), noise(("wind", 0)), rim=1),
    shot("ci cammina in mezzo", 3.0, DOWN, cam((.8, 1.7, 6.2), 10, 180, 3.8, 46, to=(.8, 1.7, 4.4)), LOW, FRONT, tamer(6.4, to=(0, 4.6), tamer_when=V(.1, 2.5)), coro("downed", LIES, light=.6), rim=.9, key_power=.25),
    # Dietro gli occhi non c'è niente.
    shot("era solo questo", 2.2, DOWN, cam((0, .05, 0), 32, 215, 2.7, 38, tilt_to=28, distance_to=2.3), THICK, FRONT, tamer(4.6), coro("downed", LIES, light=.8, one=True), FAR, on_eyes="true", key_power=.6, rim=.8),
    # Uno stacco, nessun rumore.
    shot("no", 2.0, DOWN, cam((0, .8, .5), 26, 180, 10.5, 46, distance_to=9.6), LOW, FRONT, tamer(5.6), coro("stir", LIES, light=.8), key_power=.5, rim=.8),
    shot("il domatore", 1.6, DOWN, cam((0, 1.62, 4.6), -2, 10, 2.1, 34, distance_to=1.8), FRONT, tamer(4.6), coro("stir", LIES), noise(("heart", .1)), boss_seen="false", mist=V(5, .06, .6, .4), dark=V(.05, .3), key_power=.8, rim=.6, glow=V(.05, .6), glow_reach=11, sway=.12, tamer_look=SPOT, tamer_look_spot=V(0, 1.5, 0)),
    # Dentro gli occhi di quella che sorride: l'ultima inquadratura è quella da cui parte il duello (downed_eyes_shot di duel_stage.tres).
    shot("quella che sorride", 1.3, DOWN, cam((-1.2, 0, 0), 3, 176, 5.4, 42, to=(0, -.09, 0), tilt_to=0, heading_to=180, distance_to=1.72), THICK, FRONT, tamer(4.6), coro("stir", LIES, light=.95), noise(("eyes", .5)),
         FAR, on_eyes="true", key_power=.5, rim=.8, haste=2.0, eased=0, moon_behind=V(-3.5, 6, -12), moon_size=.17),
]

# --- Le 20:00: il domatore di fronte, e l'inquadratura non si muove più. A ogni battito della luna, dietro di lui c'è qualcosa in più ---
AROUND = dict(QUIET, moon_behind=V(4, 24, 120), moon_size=.24, monsters=spots(-3.2, -2.6, 3.4, -3.0, -5.2, -1.6, 5.4, -1.8), monsters_look=TAMER, tamer_look=AHEAD)
BEHIND, STILL = (0, 9), (0, -3.5)
AWAY = dict(monsters=spots(-5, -12, 5, -12, -7, -12, 7, -12))      # al buio un mostro rosso si vedrebbe come gli occhi
BEAT = dict(p.DARK, **AWAY)


def front():
    return cam((.5, 2.0, -3.5), -7, 4, 5, 44)


RISE = [
    shot("si voltano tutti", 2.2, AROUND, cam((0, 2.2, -3.5), 6, 14, 15, 44, distance_to=13), LOW, tamer(-3.5), noise(("wind", 0)), boss_seen="false", crowd_hole=8, crowd_stares_at=.5, rim=1, opens_in=.35, tamer_look=AHEAD, skip_shown="true"),
    shot("dietro non c'è nessuno", 1.7, AROUND, front(), LOW, FRONT, tamer(-3.5), boss_seen="false", rim=1, key_power=.3, tamer_look=AHEAD),
    shot("un battito", .35, AROUND, front(), BEAT, tamer(-3.5), coro("one", BEHIND, 1.6, 0, 180, eyes=0), noise(("dark", 0)), tamer_look=AHEAD),
    shot("di spalle", 1.6, AROUND, front(), LOW, FRONT, tamer(-3.5), coro("one", BEHIND, 1.7, .6, 180), noise(("light", 0)), rim=1, key_power=.3, tamer_look=AHEAD),
    shot("un altro battito", .35, AROUND, front(), BEAT, tamer(-3.5), coro("idle", BEHIND, 2, 0, 180, eyes=0), noise(("dark", 0)), tamer_look=AHEAD),
    shot("tutte", 1.5, AROUND, front(), LOW, FRONT, tamer(-3.5), coro("idle", BEHIND, 0, .75, 180), noise(("light", 0)), rim=1, key_power=.35, tamer_look=AHEAD),
    shot("un altro ancora", .35, AROUND, front(), BEAT, tamer(-3.5), coro("ready_embrace", BEHIND, 1.5, 0, 180, reach=STILL, eyes=0), noise(("dark", 0)), tamer_look=AHEAD),
    shot("addosso", 1.8, AROUND, front(), LOW, FRONT, tamer(-3.5), coro("ready_embrace", BEHIND, 1.5, .95, 180, reach=STILL), noise(("light", 0), ("poise", .1)), rim=1, key_power=.5, tamer_look=AHEAD),
    # Coi loro occhi: alza la testa solo adesso.
    shot("come ti vedono", 1.6, AROUND, cam((0, 1.3, -3.5), 46, 170, 5, 42, distance_to=4.3), THICK, FRONT, tamer(-3.5, facing_to=130, tamer_when=V(.3, 1.2)), noise(("heart", 0)), boss_seen="false", key_way=V(-.4, .8, .6), key_power=1.2, rim=.9, roll=V(-7, -5),
         tamer_look=AHEAD, tamer_look_then=SPOT, tamer_look_then_at=.35, tamer_look_spot=V(0, 5, 0)),
    shot("il nome", 3.4, AROUND, cam((.95, 3.0, -3.5), -10, 0, 4.2, 52, distance_to=4.9), LOW, FRONT, tamer(-3.5, facing=0), coro("idle", BEHIND, 2, .8, 180), noise(("name", 0)), name_at=.35, key_power=.3, rim=1, monsters_look=BOSS, tamer_look=BOSS, crowd_stares_at=0),
]

p.SCENES = {
    "entrance": (ENTRANCE, "boss_ahead = -9.0\nleaves_heading = 180.0\nboss_facing = 0.0\n"),
    "fall": (FALL, "boss_ahead = -2.0\nboss_facing = 0.0\nhush_seconds = 0.4\nshake = 0.7\n"),
    "rise": (RISE, "boss_ahead = 9.0\nboss_facing = 180.0\nhush_seconds = 0.3\n"),
}

if __name__ == "__main__":
    p.main()
