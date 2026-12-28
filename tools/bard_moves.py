"""Le pose della Bardatura (docs/superpowers/specs/2026-12-28-bardatura-design.md). In BD1 sono tre, ferme: in
piedi, allungata e raccolta, cioè i due estremi del galoppo. I movimenti veri arrivano con BD2.

Una posa è {osso: (rotazione, spostamento)}. Il segno di x: positivo = la punta va in giù e avanti per il corpo,
all'indietro per le zampe.
"""
import numpy as np

from model_core import rot

FPS = 30


def turned(**bones):
    """bones: osso = (x, y, z) gradi."""
    return {k: (rot(*v), np.zeros(3)) for k, v in bones.items()}


def lifted(pose, up, ahead=0.0, tilt=0.0):
    out = dict(pose)
    out["hips"] = (rot(tilt) @ out.get("hips", (np.eye(3), 0))[0], np.array([0, up, ahead], float))
    return out


def stand():
    return {}


def stretched():
    """Il volo del galoppo: davanti si allunga, dietro ha appena spinto."""
    return lifted(turned(chest=(-5, 0, 0), neck0=(18, 0, 0), neck1=(8, 0, 0), neck2=(2, 0, 0), head=(-22, 0, 0), earL=(-24, 0, 0), earR=(-24, 0, 0),
                         FLa=(-52, 0, 0), FLb=(-14, 0, 0), FLc=(16, 0, 0), FLh=(30, 0, 0), FRa=(-18, 0, 0), FRb=(-42, 0, 0), FRc=(62, 0, 0), FRh=(34, 0, 0),
                         BLa=(34, 0, 0), BLb=(26, 0, 0), BLc=(-6, 0, 0), BLh=(46, 0, 0), BRa=(16, 0, 0), BRb=(26, 0, 0), BRc=(4, 0, 0), BRh=(22, 0, 0),
                         tail0=(22, 0, 0), tail1=(4, 0, 0), tail2=(-6, 0, 0), tail3=(-6, 0, 0)), .02, 0, 4)


def gathered():
    """Raccolta: le zampe dietro arrivano sotto la pancia, davanti piega."""
    return lifted(turned(spine=(6, 0, 0), chest=(5, 0, 0), neck0=(6, 0, 0), head=(-8, 0, 0), earL=(-14, 0, 0), earR=(-14, 0, 0),
                         FLa=(10, 0, 0), FLb=(-10, 0, 0), FLc=(76, 0, 0), FLh=(30, 0, 0), FRa=(26, 0, 0), FRb=(2, 0, 0), FRc=(22, 0, 0), FRh=(40, 0, 0),
                         BLa=(-46, 0, 0), BLb=(18, 0, 0), BLc=(-10, 0, 0), BLh=(20, 0, 0), BRa=(-30, 0, 0), BRb=(24, 0, 0), BRc=(4, 0, 0), BRh=(24, 0, 0),
                         tail0=(8, 0, 0), tail1=(10, 0, 0)), -.03, 0, -6)


# nome: (elenco di pose, si ripete)
CLIPS = {"stand": ([stand()] * 2, True), "stretched": ([stretched()] * 2, True), "gathered": ([gathered()] * 2, True)}
