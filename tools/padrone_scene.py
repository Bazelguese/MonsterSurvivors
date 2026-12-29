#!/usr/bin/env python3
"""Le tre scene del Padrone nella brughiera, una riga per inquadratura: l'ingresso nella tana (docs/superpowers/specs/
2026-12-28-ingresso-padrone-design.md), la caduta e l'arrivo delle 20:00 (2026-12-28-caduta-e-venti-padrone-design.md). Scrive
data/config/zones_padrone_entrance.tres, _fall.tres e _rise.tres. Si cambiano qui. "Non lo vedi mai muoversi": a ogni buio è da un'altra parte.
I punti sono contati dal centro della tana (ZonesShot): z verso il varco, x a destra guardando di là; 180 = verso il fondo.
    python3 tools/padrone_scene.py"""
import os

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data/config/zones_padrone_%s.tres")
AHEAD, SPOT, BOSS, HAND, TAMER = range(5)
SOUNDS = dict(wind="lair_wind", heart="lair_heart", dark="padrone_dark", light="padrone_light", sniff="padrone_sniff", breath="padrone_breath", drone="padrone_drone",
              creak="padrone_creak", fall="lair_fall", crush="lair_crush", parry="padrone_parry", name="padrone_name", eyes="lair_eyes")
# Il suono del colpo che cade, per le scene che ne vogliono un altro.
SLAMS = {}


def V(*a):
    return "Vector%d(%s)" % (len(a), ", ".join("%g" % x for x in a))


def spots(*a):
    return "PackedVector2Array(%s)" % ", ".join("%g" % x for x in a)


def color(*a):
    return "Color(%s, 1)" % ", ".join("%g" % x for x in a)


def cam(at, tilt, heading, distance, lens, to=None, tilt_to=None, heading_to=None, distance_to=None, **more):
    """Da dove si guarda: at il punto, e dove va a finire la camera (chi non è detto resta fermo)."""
    pick = lambda a, b: a if b is None else b
    return dict(look_from=V(*at), look_to=V(*pick(at, to)), tilt=V(tilt, pick(tilt, tilt_to)), heading=V(heading, pick(heading, heading_to)),
                distance=V(distance, pick(distance, distance_to)), lens=lens, **more)


def tamer(z, facing=180, x=0, to=None, facing_to=None, move="guard", **more):
    return dict(tamer_from=V(x, z), tamer_to=V(*(to or (x, z))), tamer_facing=V(facing, facing if facing_to is None else facing_to), tamer_move='&"%s"' % move, **more)


def boss(move, start, at, facing=0, light=.5, eyes=1):
    return dict(boss_eyes=eyes, boss_move='&"%s"' % move, boss_from=start, boss_placed="true", boss_spot=V(*at), boss_facing=facing, boss_light=light)


def noise(*pairs):
    return dict(sounds="Array[ExtResource(\"3\")]([%s])" % ", ".join('ExtResource("%s")' % n for n, _ in pairs), sounds_at="PackedFloat32Array(%s)" % ", ".join("%g" % t for _, t in pairs))


# --- La luce ---
MOON = V(-7, 20, -120)                                             # in fondo, sempre lì
SIDE_MOON = V(110, 22, -44)                                        # la stessa, vista di fianco
BEHIND = dict(key_way=V(-.3, .45, -1), key_color=color(.72, .76, .74))
FRONT = dict(key_way=V(-.5, .6, 1), key_color=color(.7, .8, .9))
SQUAD = spots(-3.6, 6.6, 3.4, 7.4, -5.6, 8.6, 5.4, 9.0)
DARK = dict(moon_size=0, dark=V(1, 1), mist=V(12, .03, .1, .02))     # la luna è spenta: restano i rossi
# Alle spalle del domatore: la stessa inquadratura per tutto l'inizio, che stringe appena. A ogni buio lui è più vicino.
def over(start, end, **more):
    at = lambda k: (.75, 2.0 + .25 * k, 4.6)
    return dict(cam(at(start), -5 - 3 * start, 180, 3.3 - .5 * start, 36, to=at(end), tilt_to=-5 - 3 * end, distance_to=3.3 - .5 * end), rim=.9, eased=0, **more)
OPEN = dict(monsters=spots(-3.6, 5.2, 6.4, 9.4, -5.6, 8.6, 5.4, 11.0))      # dopo il buio gli hanno lasciato spazio attorno: restano lì fino al prossimo
FALLS = dict(slam_takes=.55, slam_spot=V(0, 4.4))     # la mano che cala, in due stacchi
CLEAR = dict(mist=V(12, .045, .8, .45))


def shot(name, seconds, *parts, **more):
    d = dict(seconds=seconds, moon_behind=MOON, moon_size=.2, crowd_stares_at=-1, monsters=SQUAD, monsters_look=BOSS, tamer_look=BOSS, eased=1)
    for part in parts:
        d.update(part)
    d.update(more)
    return name, d


SHOTS = [
    # Gran campo: loro piccoli in fondo alla conca, l'orda che guarda da un'altra parte.
    shot("la conca", 4.8, cam((0, 2.6, 0), 9, 180, 27, 44, tilt_to=3, distance_to=22), CLEAR, tamer(9.6, to=(0, 4.6), move="idle", tamer_when=V(0, 4.8)), boss("idle", .1, (2.3, -25), light=.08, eyes=9),
         noise(("wind", 0)), opens_in=1.6, crowd_hole=13, crowd_lane=3, monsters=spots(-3.6, 10.6, 3.4, 11.4, -5.6, 12.6, 5.4, 13), tamer_look=AHEAD, rim=.6),
    shot("qualcuno", 3.4, over(0, .3), CLEAR, tamer(4.6), boss("idle", .3, (2.3, -25), light=.1, eyes=9), crowd_hole=13, crowd_lane=3),
    # Primo piano del domatore: ha visto qualcosa.
    shot("lo ha visto", 1.9, cam((0, 1.62, 4.6), 1, 8, 2.1, 30, distance_to=1.8), tamer(4.6), FRONT, dict(mist=V(5, .06, .8, .4)), key_power=.7, rim=.7, sway=.12),
    shot("è ancora lì", 1.6, over(.3, .4), CLEAR, tamer(4.6), boss("idle", .3, (2.3, -25), light=.1, eyes=9)),
    shot("buio", .55, over(.4, .45), DARK, tamer(4.6), noise(("dark", 0))),
    shot("più vicino", 1.7, over(.45, .6), CLEAR, tamer(4.6), boss("idle", 1.9, (1.7, -16.5), light=.12, eyes=9), noise(("light", 0)), crowd_stares_at=0),
    shot("buio ancora", .75, over(.6, .65), DARK, tamer(4.6), noise(("dark", 0))),
    shot("troppo vicino", 1.0, over(.65, .8), CLEAR, tamer(4.6), boss("idle", 5.45, (1.35, -9), light=.14, eyes=9), noise(("light", 0)), sway=.1),
    # Nero vero. Un cuore. Poi si accendono due occhi, enormi, qui davanti.
    shot("gli occhi", 3.6, cam((.3, 3.3, 3.6), -14, 180, 7.0, 46, to=(.3, 3.5, 3.6), distance_to=6.2), DARK, tamer(4.6), boss("loom", .4, (.2, -1.6), light=1.8), BEHIND, noise(("dark", 0), ("heart", .5), ("drone", 1.5)),
         dark=V(1, .84), dark_when=V(1.5, 2.8), mist=V(12, .03, .4, .1), key_power=.9, eyes_open=V(1.45, 1.75), glow=V(1.9, 1.7), glow_reach=4.6, crowd_hole=30, sway=.15),
    # Torna la luce: rasoterra, le zampe. Poi un movimento solo, dai piedi fino agli occhi.
    shot("non sono piedi", 1.9, cam((.9, .62, 3.2), 0, 192, 4.6, 34, to=(.9, .7, 3.2), distance_to=4.2), tamer(4.6), boss("idle", 1.0, (1.0, 1.6), light=1), FRONT, noise(("light", 0), ("creak", .5)),
         mist=V(7, .06, .8, .4), rim=1, key_power=.5),
    shot("non finisce mai", 4.0, cam((.2, 1.2, 2.0), -4, 176, 8.5, 50, to=(.2, 5.6, 1.4), tilt_to=-36), tamer(4.4), boss("idle", 2.6, (.2, 0), light=.8), FRONT,
         mist=V(12, .03, .4, .3), rim=1, key_power=.25, roll=V(0, 5)),
    # Gran campo di fianco, contro la luna: quanto è grande lui, quanto è piccolo l'altro. Si china.
    shot("si china", 4.0, cam((0, 3.9, 2.0), -4, 112, 17, 40, distance_to=15), tamer(4.4), boss("sniff", .3, (0, -.3), light=.42, eyes=2), noise(("wind", 0), ("creak", 1.0)),
         CLEAR, moon_behind=SIDE_MOON, rim=1),
    # Coi suoi occhi: scende sul domatore, che lo guarda e non si sposta.
    shot("coi suoi occhi", 2.2, cam((0, 1.5, 4.4), 48, 4, 5.4, 46, tilt_to=26, distance_to=3.2), tamer(4.4), boss("sniff", 3.2, (0, -.3)), FRONT, noise(("breath", 0)),
         boss_seen="false", mist=V(5, .06, .7, .55), dark=V(0, .1), glow=V(.5, .9), glow_reach=7, key_power=1, rim=.7, sway=.5, roll=V(-3, 3)),
    shot("lo annusa", 3.6, cam((.2, 2.5, 3.9), -3, 130, 7.4, 40, distance_to=6.2), tamer(4.4), boss("sniff", 4.7, (0, -.3), light=.95), noise(("sniff", .5)), FRONT,
         mist=V(6, .055, .8, .4), rim=.8, key_power=.25, moon_behind=V(78, 18, -88), glow=V(.6, .6), glow_reach=4),
    # Primissimo piano: la faccia è ferma, gli occhi no. La mano la liscia.
    shot("la faccia", 3.3, cam((0, -.45, 0), -4, 166, 3.6, 34, distance_to=2.6), tamer(4.4), boss("smooth", 1.5, (0, -1.5), light=1), FRONT, noise(("creak", .4), ("drone", .6)),
         on_eyes="true", mist=V(4, .05, .6, .3), dark=V(.2, .2), rim=.6, key_power=.9),
    shot("buio di nuovo", .8, cam((.3, 2.2, 2.0), 2, 174, 8.5, 48), OPEN, DARK, tamer(4.4), boss("idle", 1, (0, -60)), noise(("dark", 0)), boss_seen="false"),
    # Non c'è più niente. La camera si allontana e la lente stringe: la conca vuota gli viene addosso.
    shot("non c'è più", 3.0, cam((0, 1.9, 4.0), 3, 177, 5.6, 58, distance_to=13, lens_to=27), OPEN, tamer(4.4, tamer_look_spot=V(0, 2.5, -10)), noise(("light", 0), ("heart", 1.7)),
         boss_seen="false", mist=V(10, .05, .9, .5), rim=1, tamer_look=SPOT),
    # Di fronte al domatore. Dietro di lui, nel nero, si aprono due occhi; poi la testa gli scende accanto.
    shot("dietro", 4.6, cam((.45, 2.0, 4.6), -3, 6, 4.6, 40, distance_to=3.9), OPEN, tamer(4.4, facing_to=25, tamer_when=V(3.1, 4.4), tamer_look_spot=V(0, 2.5, -10), tamer_look_then=BOSS, tamer_look_then_at=3.1), boss("sniff", 6.9, (.65, 10.9), 180, 1),
         BEHIND, noise(("heart", 0), ("breath", 1.1)), dark=V(.97, .15), dark_when=V(1.5, 3.2), eyes_open=V(.9, 1.15), key_power=1, mist=V(6, .06, .8, .45), glow=V(1.3, .8), glow_reach=5, tamer_look=SPOT),
    # Il colpo, a pezzi: la mano che si alza; il campo largo, per capire dove sono tutti; la mano che cala; chi gliela prende.
    shot("la mano", 1.0, cam((-.5, -.5, 0), -16, 12, 6.0, 38, distance_to=5.0), OPEN, tamer(4.4, facing=25), boss("ready_slamL", .2, (0, 12.2), 180, 1), BEHIND, noise(("creak", 0)),
         on_hand="true", mist=V(8, .05, .6, .35), key_power=.7, rim=.8, moon_size=0, sway=.2),
    shot("un attimo", 1.3, cam((0, 5.5, 8.2), -8, 292, 22, 44, distance_to=20.5), OPEN, tamer(4.4, facing=25), boss("ready_slamL", 1.2, (0, 12.2), 180, .4, 2), CLEAR, moon_behind=V(-110, 22, 48), rim=1),
    shot("cala", .85, cam((.2, 2.3, 4.9), -20, 14, 5.0, 58, distance_to=4.5), tamer(4.4, facing=25), boss("ready_slamL", 2.4, (0, 12.2), 180, .8), BEHIND, CLEAR, noise(("fall", 0)),
         OPEN, FALLS, slam_at=.97, key_power=.6, rim=1, sway=.4),
    # Al rallentatore, da vicino e in luce: a mezz'aria il furetto gli prende la mano.
    shot("gliela prende", .175, cam((.7, 4.6, 5.0), -16, 24, 7.2, 58, distance_to=6.6), tamer(4.4, facing=25), boss("ready_slamL", 2.4, (0, 12.2), 180, .75), BEHIND, CLEAR,
         OPEN, FALLS, slam_at=.20, slow=V(.01, .17, .11), key_power=.8, rim=1, monster_light=1, parried_by=0, parry_when=V(.01, .10), parry_at=V(1.4, 6.6, 5.6), parry_lands=V(-2.2, 5.4), turned_spot=V(2.9, 5.2)),
    # Stacco sullo schianto: campo largo contro la luna. La mano è accanto al domatore, e lui non si è spostato.
    shot("lo schianto", 1.3, cam((0, 3.9, 6.6), -2, 292, 14.5, 42, distance_to=14), tamer(4.4, facing=25), boss("ready_slamL", 2.4, (0, 12.2), 180, .45, 2), BEHIND, CLEAR,
         FALLS, slam_at=.05, slam_spot=V(2.9, 5.2), key_power=.2, rim=1, moon_behind=V(-110, 22, 48), monsters=spots(-2.2, 5.4, 6.4, 9.4, -5.6, 8.6, 5.4, 11.0)),
    # Dal basso, tutti e tre: la mano piantata, il domatore che la guarda e poi alza gli occhi, la faccia che lo fissa.
    shot("di fianco a lui", 3.0, cam((.5, 2.4, 4.9), -20, 12, 5.4, 58, distance_to=4.7), tamer(4.4, facing=25, facing_to=70, tamer_when=V(1.0, 1.9), tamer_look_then=BOSS, tamer_look_then_at=1.2), BEHIND, CLEAR, noise(("breath", .9)),
         boss_light=.85, boss_eyes=1.4, key_power=.6, rim=.9, tamer_look=HAND, monsters=spots(-2.2, 5.4, 6.4, 9.4, -5.6, 8.6, 5.4, 11.0), sway=.15),
    shot("buio, l'ultimo", 1.0, cam((.95, 2.9, 4.6), -9, 180, 3.7, 52), DARK, tamer(4.6, facing=60, facing_to=180), boss("idle", .4, (.2, -7)), noise(("dark", 0)), crowd_hole=13, monsters=spots(-3.0, 3.2, 4.4, 3.0, -5.4, 4.2, 6.4, 4.4)),
    # È di nuovo laggiù, com'era all'inizio. E adesso ci sono tutti.
    shot("il nome", 3.6, cam((.95, 2.9, 4.6), -9, 180, 3.7, 52, distance_to=4.5), tamer(4.6), boss("idle", 1.3, (.2, -7), light=.3, eyes=4), FRONT, CLEAR, noise(("name", 0)),
         key_power=.3, rim=1, crowd_stares_at=0, name_at=.35, monsters=spots(-3.0, 3.2, 4.4, 3.0, -5.4, 4.2, 6.4, 4.4)),
]

# --- La caduta: dalla tana al duello. Lui è in (0, -2), il domatore davanti. L'unico movimento che si vede è il crollo ---
DOWN = dict(monsters=spots(-3.4, 6.0, 3.2, 6.6, -5.4, 7.6, 5.2, 8.0), crowd_gone="true")
LIES = (0, -2)


def behind(z, distance, to):
    """Alle spalle del domatore: la stessa inquadratura prima e dopo il buio."""
    return cam((.8, 2.0, z), -3, 180, distance, 38, distance_to=to)


FALL = [
    # Campo largo di fianco, contro la luna: le ginocchia mollano, e l'urto fa volare via l'orda.
    shot("cede", 2.4, DOWN, cam((0, 3.6, 1), -2, 112, 18, 42, distance_to=16.8), CLEAR, tamer(5.4), boss("fall", 0, LIES, light=.45, eyes=2), crowd_gone="false", crowd_hole=8,
         moon_behind=SIDE_MOON, rim=1, opens_in=.3),
    # Primissimo piano: non respira. Gli occhi non si spengono: sono aperti, e basta.
    shot("gli occhi restano aperti", 2.1, DOWN, cam((0, -.35, 0), -2, 150, 3.4, 34, distance_to=3.05), tamer(5.4), boss("downed", 0, LIES, light=.8), FRONT, noise(("drone", 0)),
         on_eyes="true", mist=V(4, .05, .7, .4), key_power=.5, rim=.8),
    shot("silenzio", 2.6, DOWN, cam((0, 1.6, 1.5), 14, 200, 27, 40, distance_to=25), CLEAR, tamer(6.6), boss("downed", 0, LIES, light=.3), noise(("wind", 0)), rim=1),
    # Due passi avanti: è finita. Buio. Stessa inquadratura, stesso corpo: la testa è dritta verso di lui.
    shot("è finita", 2.1, DOWN, behind(6.6, 3.5, 3.4), CLEAR, tamer(6.6, to=(0, 5.6), tamer_when=V(.1, 1.7)), boss("downed", 0, LIES, light=.35), rim=.9, look_to=V(.8, 2.0, 5.6)),
    shot("buio", .6, DOWN, DARK, behind(5.6, 3.4, 3.35), tamer(5.6), boss("downed", 0, LIES, light=0, eyes=0), noise(("dark", 0)), monster_light=.02),
    shot("ti guarda", 1.5, DOWN, behind(5.6, 3.35, 3.2), CLEAR, tamer(5.6), boss("stir", 1.7, LIES, light=.55, eyes=3), noise(("light", 0)), rim=.9),
    # Il volto del domatore, fermo: il rosso di quegli occhi gli sale in faccia.
    shot("il rosso", 1.6, DOWN, cam((0, 1.62, 5.6), -2, 14, 2.1, 32, distance_to=1.8), tamer(5.6), FRONT, boss("stir", 2.0, LIES), noise(("heart", 0)), boss_seen="false",
         mist=V(5, .06, .6, .3), dark=V(.05, .3), key_power=.8, rim=.6, glow=V(.05, .5), glow_reach=11, sway=.12),
    # Dentro gli occhi: l'ultima inquadratura è quella da cui parte il duello (downed_eyes_shot, eyes_entrance_from di duel_stage.tres).
    shot("dentro gli occhi", .95, DOWN, cam((0, -.5, 0), -2, 188, 4.6, 42, to=(0, 0, 0), tilt_to=0, heading_to=180, distance_to=1.15), tamer(5.6), boss("stir", 1.4, LIES, light=.95),
         noise(("eyes", 0)), on_eyes="true", mist=V(5, .05, .8, .6), haste=2.2, eased=0, moon_behind=V(-3.5, 6, -12), moon_size=.17, skip_shown="false"),
]

# --- Le 20:00: arriva dovunque sia il domatore, che gli dà le spalle. La luna sta dietro, e lui ci compare davanti ---
BACK_MOON = dict(moon_behind=V(4, 24, 120), moon_size=.24)
AROUND = dict(BACK_MOON, monsters=spots(-3.2, -2.6, 3.4, -3.0, -5.2, -1.6, 5.4, -1.8), monsters_look=TAMER)
OVER = (0, -1.5)      # a cavallo del domatore, un passo più indietro: fra i due non si tocca niente


def facing(distance, to):
    """Il domatore di fronte: la stessa inquadratura prima, durante e dopo il buio."""
    return cam((0, 1.55, -3.5), -7, 5, distance, 40, distance_to=to)


def still(facing=180, **more):
    return tamer(-3.5, facing=facing, tamer_look=AHEAD, **more)


RISE = [
    # Sono tutti fermi, e guardano di qua.
    shot("tutti fermi", 2.2, AROUND, cam((0, 2.2, -3.5), 6, 14, 15, 44, distance_to=13), CLEAR, still(), noise(("wind", 0)), tamer_look=AHEAD, boss_seen="false", crowd_hole=7, crowd_stares_at=0, rim=1, opens_in=.35),
    shot("dietro non c'è nessuno", 1.7, AROUND, facing(5.2, 5.1), CLEAR, still(), FRONT, tamer_look=AHEAD, boss_seen="false", rim=1, key_power=.35),
    # (Lui è già al suo posto, nero: il primo fotogramma in cui un corpo compare si perde. I mostri sono fuori campo: uno rosso, al buio, si vedrebbe come gli occhi.)
    shot("buio", .6, AROUND, facing(5.1, 5.08), DARK, still(), boss("idle", .4, OVER, 180, 0, 0), noise(("dark", 0)), tamer_look=AHEAD, monsters=spots(-5, -12, 5, -12, -7, -12, 7, -12)),
    # Stessa inquadratura. È in mezzo alle sue gambe.
    shot("non eri solo", 1.9, AROUND, facing(5.08, 4.95), CLEAR, still(), FRONT, boss("idle", 1, OVER, 180, .35), noise(("light", 0), ("creak", .7)), tamer_look=AHEAD, rim=1, key_power=.35),
    # Un movimento solo, dalle gambe alla faccia, che sta già guardando giù.
    shot("era sopra di te", 3.5, AROUND, cam((0, 2.0, -3.2), -12, 4, 6.2, 50, to=(0, 5.7, -2.2), tilt_to=-30, distance_to=7.6), CLEAR, still(tamer_look_then=BOSS, tamer_look_then_at=.9),
         boss("asleep", 1, OVER, 180, .75, 2), FRONT, noise(("breath", 1.3)), tamer_look=AHEAD, rim=1, key_power=.5),
    # Coi suoi occhi: il domatore alza la testa e lo guarda.
    shot("dall'alto", 1.7, AROUND, cam((0, 1.3, -3.3), 52, 176, 4.6, 46, distance_to=3.6), tamer(-3.5, facing=180, facing_to=60, tamer_when=V(0, .7)), FRONT, boss("asleep", .5, OVER, 180), noise(("sniff", .3)),
         key_way=V(-.4, .8, .6), boss_seen="false", mist=V(6, .05, .6, .4), dark=V(.25, .3), glow=V(.6, 1.0), glow_reach=8, key_power=1.1, rim=.8, roll=V(-5, 4), sway=.3, tamer_look=SPOT, tamer_look_spot=V(0, 7, -1.0)),
    shot("buio ancora", .8, AROUND, cam((.95, 2.9, -3.5), -9, 0, 3.7, 52), DARK, still(0), boss("idle", .5, (0, 7), 180, 0, 0), noise(("dark", 0)), monster_light=.02,
         crowd_hole=13, monsters=spots(-3.0, -2.2, 4.4, -2.0, -5.4, -3.2, 6.4, -3.4)),
    shot("il nome", 3.4, AROUND, cam((.95, 2.9, -3.5), -9, 0, 3.7, 52, distance_to=4.6), CLEAR, tamer(-3.5, facing=0), boss("idle", 1.3, (0, 7), 180, .3, 4), FRONT, noise(("name", 0)), monsters_look=BOSS,
         key_power=.3, rim=1, crowd_stares_at=0, name_at=.35, monsters=spots(-3.0, -2.2, 4.4, -2.0, -5.4, -3.2, 6.4, -3.4)),
]

HEAD = '''[gd_resource type="Resource" format=3]

[ext_resource type="Script" path="res://scripts/zones_spike/zones_entrance_config.gd" id="1"]
[ext_resource type="Script" path="res://scripts/zones_spike/zones_shot.gd" id="2"]
[ext_resource type="Script" path="res://scripts/resources/sound_data.gd" id="3"]
'''


SCENES = {
    "entrance": (SHOTS, "boss_ahead = -7.0\nleaves_heading = 180.0\nboss_facing = 0.0\n"),
    "fall": (FALL, "boss_ahead = -2.0\nboss_facing = 0.0\nhush_seconds = 0.4\nshake = 1.0\n"),
    "rise": (RISE, "boss_ahead = 7.0\nhush_seconds = 0.3\n"),
}


def main():
    for scene, (shots, numbers) in SCENES.items():
        out = HEAD + "".join('[ext_resource type="Resource" path="res://data/sounds/%s.tres" id="%s"]\n' % (path, name) for name, path in SOUNDS.items()) + "\n"
        for i, (name, d) in enumerate(shots, 1):
            out += '[sub_resource type="Resource" id="shot%d"]\nresource_name = "%d, %s"\nscript = ExtResource("2")\n' % (i, i, name)
            out += "".join("%s = %s\n" % (k, v if isinstance(v, str) else "%g" % v) for k, v in d.items()) + "\n"
        out += '[resource]\nscript = ExtResource("1")\nshots = Array[ExtResource("2")]([%s])\n' % ", ".join('SubResource("shot%d")' % i for i in range(1, len(shots) + 1))
        out += numbers + 'music_at_name = true\nhand_sound = ExtResource("creak")\nplant_sound = ExtResource("crush")\nslam_sound = ExtResource("%s")\nparry_sound = ExtResource("parry")\n' % SLAMS.get(scene, "crush")
        with open(OUT % scene, "w", encoding="utf-8") as f:
            f.write(out)
        print(OUT % scene, "%d inquadrature, %.1f secondi" % (len(shots), sum(d["seconds"] for _, d in shots)))


if __name__ == "__main__":
    main()
