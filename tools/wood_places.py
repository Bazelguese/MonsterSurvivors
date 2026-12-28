"""Il Bosco vecchio di notte: dove sta ogni luogo della partita (passo N1, docs/superpowers/plans/2026-12-28-notte-nel-bosco.md).

Coordinate del mondo (x verso est, z verso sud). La legge il forno della Terra intatta (tools/wilds_bake.py), che apre
radure e sentieri, e tools/wood_data.py, che scrive i dati della partita. Chi cambia un posto rilancia tutti e due.
"""
RADIUS = 29.0        # una roccaforte tonda
LAIR_RADIUS = 22.0
RIDGE_TURN = -35.0   # da che parte è lunga la Cresta
RIDGE_HALF = (40.0, 13.0)
FIRE = (-400.0, -120.0)          # il falò
START = (-400.0, -112.0)         # dove si parte, accanto
FATHER = (-220.0, 60.0)          # il tronco dell'Albero padre
AT = {
    "oak": (-300.0, -38.0), "springs": (-494.0, 76.0), "ridge": (-335.0, 212.0), "bog": (-124.0, 236.0),
    "nest": (-122.0, -84.0), "stones": (-238.0, -180.0), "father": (-222.0, 109.0),
}
LAIRS = [(-215.0, 338.0), (-484.0, 226.0)]
ROADS = [(FIRE, AT["oak"]), (FIRE, AT["stones"]), (FIRE, AT["springs"]), (AT["oak"], AT["father"]), (AT["oak"], AT["nest"]),
         (AT["oak"], AT["stones"]), (AT["stones"], AT["nest"]), (AT["nest"], AT["bog"]), (AT["father"], AT["bog"]), (AT["father"], AT["ridge"]),
         (AT["springs"], AT["ridge"]), (AT["springs"], AT["oak"]), (AT["springs"], LAIRS[1]), (AT["ridge"], LAIRS[1]), (AT["ridge"], LAIRS[0]), (AT["bog"], LAIRS[0])]

# Il quarto che cambia: fin dove arriva la notte (x, z, larghezza, altezza), e i quattro pezzi, che si toccano fra i luoghi
# senza tagliarne nessuno.
EDGE = (-600.0, -287.0, 565.0, 695.0)
CUT = (-269.0, 20.0)
QUARTERS = [(x, z, w, h) for x, w in ((EDGE[0], CUT[0] - EDGE[0]), (CUT[0], EDGE[0] + EDGE[2] - CUT[0])) for z, h in ((EDGE[1], CUT[1] - EDGE[1]), (CUT[1], EDGE[1] + EDGE[3] - CUT[1]))]


def glades():
    """Le radure: centro e raggio senza alberi (la Cresta è un ovale, qui un cerchio che lo contiene)."""
    return [(x, z, RIDGE_HALF[0] if name == "ridge" else RADIUS) for name, (x, z) in AT.items()] + [(x, z, LAIR_RADIUS + 6.0) for x, z in LAIRS]
