#!/usr/bin/env python3
"""I movimenti del Coro: scrive data/config/choir_moves.tres (ChoirMovesData). Si cambiano qui, poi si importa.

  python3 tools/choir_moves.py           controlla e scrive
  python3 tools/choir_moves.py --check   controlla soltanto

Ogni movimento è una fila di pose nel tempo. Del corpo si dice solo dove passa il collo: le spire gli vanno
dietro da sole (ChoirPath). I punti del collo si contano dal corpo (B: di lato, in alto, avanti), lungo la strada
verso il bersaglio (W: di lato, in alto, a che parte della strada) o dal bersaglio (T: di lato, in alto, dietro di
lui). Le misure sono del modello: una maschera è alta 0,5, un mostro circa 0,8, il bersaglio sta fra 4 e 5,3.
Le mani mollano a DROP, i colpi arrivano a hits: se si cambia un tempo di qua, di là non serve cambiare niente.
"""
import os
import sys

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "config", "choir_moves.tres")
SMOOTH, IN, OUT_, EVEN = 0, 1, 2, 3
DROP, GATHER, ASSEMBLE, LIMP, SLIDE = range(5)
B = lambda x, y, z: (0, x, y, z)
W = lambda x, y, s: (1, x, y, s)
T = lambda x, y, z: (2, x, y, z)

# --- I colli ---------------------------------------------------------------------------------------
RISE = [B(.8, 1.05, -.8)]                                   # il primo tratto, dietro le spire, è di tutti
TALL = RISE + [B(-.05, 1.8, -.75), B(0, 2.7, -.2), B(.04, 3.15, .2)]
BACK = RISE + [B(-.05, 1.65, -.9), B(-.1, 2.45, -.75), B(-.1, 2.9, -.45)]
LOOM = RISE + [B(-.1, 1.95, -.7), W(0, 2.45, .16), W(0, 2.15, .46), W(0, 1.75, .70), T(0, 1.45, -.85)]
# Abbraccio: basso lungo la strada, su davanti al bersaglio, dietro di lui, e la testa che torna di lato.
CREEP = RISE + [B(-.1, 1.8, -.8), W(.05, 1.85, .14), W(.22, 1.25, .44), W(.18, 1.45, .74), T(.08, 2.05, -.15), T(0, 1.75, .55)]
RING = RISE + [B(-.1, 1.65, -.75), W(.05, 1.60, .16), W(.12, 1.45, .46), W(.10, 1.80, .78), T(.05, 2.05, .10), T(.08, 1.60, .92), T(-.12, .92, 1.0), T(-.62, .74, .72)]
GRIP = RISE + [B(-.1, 1.65, -.75), W(.05, 1.60, .16), W(.10, 1.40, .46), W(.08, 1.72, .78), T(.05, 1.96, .08), T(.07, 1.54, .86), T(-.11, .91, .94), T(-.58, .74, .66)]
# Canone e gli altri da lontano: a esse, tirato indietro, poi la testa va avanti a ogni voce.
DRAWN = RISE + [B(.05, 1.7, -1.25), B(.05, 2.55, -1.15), B(0, 3.0, -.5), W(0, 2.75, .05)]
SING = [RISE + [B(.05, 1.7, -1.2), B(.05, 2.55, -1.0), W(0, 3.0, .02), W(0, 2.75, .16)],
        RISE + [B(.05, 1.75, -1.1), B(-.05, 2.6, -.75), W(-.12, 2.95, .08), W(-.05, 2.65, .22)],
        RISE + [B(0, 1.8, -1.05), B(0, 2.68, -.68), W(.10, 2.92, .11), W(.05, 2.55, .26)]]
GUST = RISE + [B(-.05, 1.85, -.75), W(0, 2.6, .06), W(0, 2.6, .22), W(0, 2.25, .34)]
OVER = RISE + [B(-.05, 1.9, -.85), B(0, 2.9, -.45), W(0, 3.25, .12), W(0, 3.0, .32), W(0, 2.55, .44)]
STAB = RISE + [B(-.05, 1.9, -.8), B(0, 2.85, -.3), W(0, 3.1, .17), W(0, 2.75, .38), W(0, 2.25, .50)]
REAR = RISE + [B(0, 1.95, -1.0), B(0, 2.95, -.75), B(0, 3.6, -.15), W(0, 3.55, .10)]
CONFIDE = RISE + [B(0, 1.9, -.9), B(0, 2.7, -.4), W(0, 2.9, .16), W(0, 2.45, .40), W(0, 1.95, .55)]
FLUNG = RISE + [B(.1, 1.65, -.95), B(.25, 2.3, -.95), B(.35, 2.55, -.55)]
ASK = RISE + [B(-.05, 1.75, -.7), B(-.05, 2.55, -.15), B(-.12, 2.85, .25)]

# Nella tana lo si guarda dall'alto: aspetta col collo piegato in avanti (dritto se ne vedrebbe la bocca aperta), la
# testa si alza sopra il punto e ci si butta, e per terra resta stesa.
WAIT = RISE + [B(.10, 1.75, -.75), B(-.10, 2.35, -.20), B(-.05, 2.62, .50), B(0, 2.30, 1.15)]
HANG = RISE + [B(-.05, 1.75, -.8), B(0, 2.35, -.2), W(0, 2.6, .34), W(0, 2.5, .64), W(0, 2.0, .88)]
WIND = RISE + [B(0, 1.75, -1.0), B(0, 2.4, -.85), B(0, 2.85, -.2), W(0, 2.85, .30), W(0, 2.35, .52)]
CRASH = RISE + [B(-.05, 1.7, -.7), W(0, 2.1, .15), W(0, 1.8, .45), W(0, 1.05, .76), T(0, .38, -.24), T(0, .27, .28)]
COCKED = RISE + [B(0, 1.65, -1.0), W(0, 1.9, .12), W(0, 1.55, .45), W(0, 1.0, .80)]
SCRAPE = RISE + [B(-.05, 1.65, -.7), W(0, 1.90, .15), W(0, 1.62, .44), W(0, .85, .76), T(0, .38, -.24), T(0, .30, .26)]
HOWL = RISE + [B(0, 1.75, -.8), B(0, 2.3, -.3), B(0, 2.6, .35), B(0, 2.55, 1.0)]
CURLED = RISE + [B(-0.55, 1.41, -0.88), B(-1.08, 1.35, -0.67), B(-1.13, 1.19, 0.43), B(-0.48, 1.4, 0.75), B(0.34, 1.33, 0.3)]
# Queste due sono cercate per tentativi, perché da vicino nessuna faccia ne tocchi un'altra (lo guarda ChoirMovesChecks).
SPREAD = RISE + [B(0.35, 1.92, -1.24), B(0.46, 2.25, -1.19), B(0.21, 2.7, -0.29)]


def pose(at, neck=(), pace=SMOOTH, **more):
    return dict(at=at, neck=list(neck), pace=pace, **more)


def move(seconds, *keys, hits=(), events=(), holds=False, next="", lag=0.):
    return dict(seconds=seconds, keys=list(keys), hits=list(hits), events=list(events), holds=holds, next=next, lag=lag)


# I volti grandi, nell'ordine di ChoirModel.Look. Una posa senza la sua tiene quella di prima; l'ultima, tornando a
# riposo, la lascia decidere al volto.
STARE, OPEN, LOOSE, BLIND = range(4)
F = lambda side=0, up=0, way=0: (side, up, way)
M = lambda top, neck=None, coils=None: (top, top if neck is None else neck, top if coils is None else coils)

MOVES = {
    # --- Col corpo -----------------------------------------------------------------------------------
    # Quella in ritardo fa una cosa da sola: si volta, e poi ci ripensa.
    "twitch": move(2.6, pose(0), pose(.5, ASK, late_turned=1), pose(1.5, ASK, late_turned=1, late_mouth=.5), pose(2.0, late_turned=0), pose(2.6), lag=.15),
    # Gli agguati. loom = l'allarme, il collo teso con le facce a un passo.
    "loom": move(.7, pose(0, LOOM, mouths=M(.12, 0, 0)), holds=True),
    "ready_embrace": move(.7, pose(0, CREEP, inward=.9, press=.2, alive=1.0), holds=True),
    "ready_canon": move(.7, pose(0, DRAWN, mouths=M(.10), bulge=(.80, .42), alive=.7), holds=True),
    "ready_turn": move(.7, pose(0, TALL, turned=1, press=.4, alive=.5), holds=True),
    "ready_stare": move(1.6, pose(0, OVER, eyes=.35, alive=.4), pose(1.6, OVER, eyes=.35, lit=.45, alive=.15), holds=True),
    "ready_voice": move(.8, pose(0, REAR, mouths=M(1), alive=.4), holds=True),
    # I colpi.
    "embrace": move(3.1,
        pose(0), pose(.55, CREEP, inward=.45, press=.3), pose(1.05, RING, IN, inward=1, press=.3, mouths=M(.25, .15, 0)),
        pose(1.25, GRIP, IN, inward=1, press=.3, mouths=M(.8, .5, .1)), pose(1.75, GRIP, inward=1, press=.3, mouths=M(1, .7, .1), bulge=(.72, .16)),
        pose(2.3, CREEP, inward=.6, press=.4, mouths=M(.2, 0, 0)), pose(3.1), hits=[1.25], lag=.10),
    "canon": move(2.9,
        pose(0), pose(.75, DRAWN, bulge=(.66, .5), mouths=M(.05)), pose(.9, SING[0], IN, bulge=(.97, .3), mouths=(1, 0, 0)),
        pose(1.18, SING[0], bulge=(.60, .5), mouths=(.45, .1, 0)), pose(1.35, SING[1], IN, bulge=(.90, .35), mouths=(.5, 1, 0)),
        pose(1.63, SING[1], bulge=(.52, .5), mouths=(.4, .45, .1)), pose(1.8, SING[2], IN, bulge=(.80, .3), mouths=(1, 1, 1)),
        pose(2.2, SING[2], mouths=M(.6)), pose(2.9), hits=[.9, 1.35, 1.8], lag=.06),
    "turn": move(2.6,
        pose(0), pose(.45, TALL, turned=1), pose(1.0, BACK, turned=1, press=1, bulge=(.80, .35), alive=.2),
        pose(1.2, GUST, IN, turned=0, mouths=M(1)), pose(1.6, GUST, OUT_, mouths=M(.7), alive=.6), pose(2.6), hits=[1.2], lag=.08),
    "stare": move(3.0,
        pose(0), pose(.5, OVER, eyes=.12, alive=.3), pose(.7, OVER, eyes=.12, lit=0, alive=0), pose(1.4, OVER, EVEN, eyes=.12, lit=.8, alive=0),
        pose(1.5, STAB, IN, eyes=1, lit=1, alive=0, mouths=M(.15)), pose(2.1, STAB, eyes=1, lit=1, alive=.2), pose(3.0, lit=0), hits=[1.5]),
    "voice": move(4.0,
        pose(0), pose(.6, REAR, mouths=M(.6), eyes=.8), pose(1.1, REAR, mouths=M(1), eyes=.6, alive=.2), pose(1.6, REAR, mouths=M(1), eyes=.6, alive=0),
        pose(1.85, REAR, IN, mouths=M(0), eyes=.25, alive=0), pose(2.35, CONFIDE, mouths=M(0), eyes=.25, alive=.2),
        pose(2.5, CONFIDE, IN, mouths=M(0), late_mouth=1, eyes=1.9, alive=.1), pose(3.1, CONFIDE, late_mouth=.7, eyes=1.2, alive=.3), pose(4.0), hits=[2.5], lag=.10),
    "hit": move(.9, pose(0), pose(.12, FLUNG, OUT_, mouths=M(.35)), pose(.9), lag=.05),
    # A terra: le facce cadono, le mani le cercano, poi le braccia si spengono e cadono anche loro, come quelle di un
    # burattino; la stoffa resta su, vuota, e si affloscia.
    "fall": move(2.9, pose(0), pose(.22, TALL, OUT_, eyes=.4, alive=.2, mouths=M(.3)), pose(.30, TALL, eyes=.15, alive=0), pose(1.7, TALL, eyes=.15, alive=.25),
        pose(2.45, FLUNG, IN, eyes=.15, alive=.2, empty=1), pose(2.9, FLUNG, eyes=.15, alive=0, empty=1), events=[(.22, DROP), (1.0, LIMP)], next="down"),
    "down": move(1.0, pose(0, FLUNG, eyes=.15, alive=0, empty=1), holds=True),
    "rise": move(3.0, pose(0, FLUNG, eyes=.15, alive=0, empty=1), pose(.9, TALL, eyes=.15, turned=1, empty=0, alive=.4), pose(2.25, eyes=.15, turned=1),
        pose(2.6, TALL, eyes=1, turned=0), pose(3.0), events=[(.45, GATHER)], lag=.1),
    # Metà vita. Si bloccano e ti fissano; le mani tirano le facce dentro la stoffa, dalla coda in su, e quello che
    # hanno ingoiato sale lungo il collo; in cima si apre una fessura, e le mani, da dentro, la spalancano mentre il
    # corpo ci finisce dentro; dal buio affiorano le facce, agitate; di scatto ti guardano tutte; gli si aprono gli
    # occhi; si carica, e urla.
    "split": move(8.1, pose(0), pose(.35, TALL, OUT_, eyes=1.7, alive=.05), pose(.8, TALL, eyes=1.7, alive=.1, bulge=(.30, .0)), pose(1.25, BACK, IN, eyes=1.7, alive=1, bulge=(.62, .60)),
        pose(1.72, REAR, OUT_, eyes=1.7, alive=.6, bulge=(.97, .85), raised=0, filled=0, unrest=1, look=BLIND),
        pose(2.10, REAR, OUT_, alive=.6, bulge=(.99, .5), raised=.20, filled=0, unrest=1), pose(2.45, REAR, alive=.4, raised=.25, filled=0, unrest=1, grip=1), pose(2.62, REAR, alive=.4, raised=.20, filled=0, unrest=1, grip=1),
        pose(3.10, FLUNG, IN, empty=.8, raised=1, filled=0, unrest=1, grip=1, pitch=-7, alive=.4), pose(3.35, FLUNG, OUT_, empty=1, raised=1, filled=.10, unrest=1, grip=1, pitch=3), pose(3.95, FLUNG, EVEN, empty=1, filled=.72, unrest=1, grip=.0),
        pose(4.30, FLUNG, EVEN, empty=1, filled=1, unrest=1), pose(4.55, FLUNG, empty=1, unrest=1), pose(4.65, FLUNG, IN, empty=1, unrest=0, pitch=2), pose(5.05, FLUNG, empty=1, pitch=4, eyes=0),
        pose(5.12, FLUNG, empty=1, pitch=4, eyes=0, look=STARE), pose(5.65, FLUNG, IN, empty=1, pitch=5, eyes=1.5), pose(6.05, FLUNG, empty=1, pitch=-7, eyes=1.2),
        pose(6.35, FLUNG, IN, empty=1, eyes=1.8, gape=1, mouths=M(1), pitch=13, look=OPEN), pose(7.4, FLUNG, empty=1, eyes=1.4, gape=1, mouths=M(1), pitch=9), pose(8.1, empty=1, look=STARE),
        events=[(.45, SLIDE), (1.72, ASSEMBLE)]),
    # Vinto: smettono di guardarti una alla volta; resta quella in ritardo; si volta, e cadono tutte.
    "die": move(8.0, pose(0), pose(.7, TALL, alive=.5), pose(3.6, ASK, EVEN, turned=1, late_turned=-1, alive=.35), pose(4.9, ASK, turned=1, late_turned=-1, alive=.1), pose(5.5, ASK, turned=1, eyes=.5, alive=0),
        pose(6.0, ASK, turned=1, eyes=.1, alive=0), pose(6.7, ASK, turned=1, eyes=.02, alive=0), pose(7.6, FLUNG, IN, turned=1, eyes=0, alive=0, empty=1), pose(8.0, FLUNG, turned=1, eyes=0, alive=0, empty=1),
        events=[(6.0, DROP), (6.25, LIMP)], holds=True),
    # --- Nella tana (solo il corpo: il volto grande lì non si vede mai). Il colpo finisce sempre con la testa a terra. ---
    "waits": move(1.0, pose(0, WAIT), holds=True),
    # Quella in ritardo smette di guardarti, e poi ci ripensa.
    "glance": move(2.8, pose(0, WAIT), pose(.6, WAIT, late_turned=1), pose(1.7, WAIT, late_turned=1), pose(2.1, WAIT), pose(2.8, WAIT), next="waits"),
    "ready_plunge": move(.7, pose(0, HANG, alive=.6), holds=True),
    "plunge": move(2.3, pose(0, WAIT), pose(.5, HANG), pose(.72, WIND, press=.3, alive=.2), pose(.95, CRASH, IN, press=.6, mouths=M(.3), eyes=1.4, alive=0),
        pose(1.35, CRASH, press=.6, alive=.3), pose(2.3, WAIT), hits=[.95], next="waits"),
    "ready_scythe": move(.7, pose(0, COCKED, alive=.6), holds=True),
    "scythe": move(2.5, pose(0, WAIT), pose(.5, COCKED), pose(.9, SCRAPE, IN, mouths=M(.5), alive=.2), pose(1.6, SCRAPE, press=.4, alive=.3), pose(2.5, WAIT), hits=[.9], next="waits"),
    # Come la Voltata, ma l'aria la butta per terra: di schiena la risucchiano, poi si voltano e gliela soffiano addosso.
    "ready_breath": move(.8, pose(0, HANG, turned=1, press=.5, alive=.5), holds=True),
    "breath": move(2.7, pose(0, WAIT), pose(.6, HANG, turned=1), pose(.95, WIND, turned=1, press=1, bulge=(.80, .40), alive=.2), pose(1.2, CRASH, IN, turned=0, mouths=M(1), eyes=1.3),
        pose(1.75, CRASH, mouths=M(.8), alive=.5), pose(2.7, WAIT), hits=[1.2], next="waits"),
    # La testa resta a terra: si dimena, con le facce che ti guardano da lì.
    "pressed": move(1.0, pose(0, CRASH, press=.6, alive=.8, mouths=M(.12)), holds=True),
    # Si infuria: si alza più che può e si spalancano tutte, senza una voce.
    "chorus": move(2.2, pose(0, WAIT), pose(.45, BACK, press=.6, eyes=.4, alive=.1), pose(.8, HOWL, OUT_, mouths=M(1), eyes=1.8, alive=.4), pose(1.7, HOWL, mouths=M(1), eyes=1.8, alive=1), pose(2.2, WAIT, mouths=M(.2)), lag=.08, next="waits"),
    "asleep": move(2.0, pose(0, CURLED, turned=1, eyes=.15, alive=.35), holds=True),
    "wake": move(1.7, pose(0, CURLED, turned=1, eyes=.15, alive=.35), pose(.75, HOWL, turned=1, eyes=.15, alive=.6), pose(1.1, HOWL, turned=0, eyes=1.6, alive=.1), pose(1.7, WAIT), lag=.08, next="waits"),
    # --- Nelle scene della tana (tools/choir_scene.py). Tutte di spalle: se ne volta una, un attimo dopo tutte. ---
    "one": move(1.6, pose(0, CURLED, turned=1, eyes=.15, alive=.35), pose(.75, CURLED, turned=1, eyes=.15, alive=.2), pose(1.1, CURLED, IN, turned=1, late_turned=-1, eyes=1.2, alive=.2), pose(1.6, CURLED, turned=1, late_turned=-1, eyes=1.2, alive=.35), holds=True),
    "all": move(2.0, pose(0, CURLED, turned=1, late_turned=-1, eyes=1.2, alive=.2), pose(.7, CURLED, turned=1, late_turned=-1, eyes=1.2, alive=.1), pose(.95, CURLED, IN, late_turned=-1, eyes=1.4, alive=0), pose(2.0, CURLED, late_turned=-1, eyes=1.4, alive=.1), holds=True),
    # Non erano tante persone: si alza una cosa sola.
    "unfolds": move(2.6, pose(0, CURLED, eyes=1.4, alive=.1), pose(1.5, WAIT, eyes=1.4, alive=.3), pose(2.1, BACK, press=.4, eyes=1.4, alive=.3), pose(2.6, HOWL, OUT_, mouths=M(.6), eyes=1.8, alive=.6), holds=True, lag=.1),
    # Gli gira attorno a bocca aperta, senza prenderlo.
    "rings": move(2.4, pose(0, RING, inward=1, press=.2, mouths=M(.4, .2, 0), alive=.15), pose(1.1, RING, inward=1, press=.2, mouths=M(.7, .4, 0), alive=.15), pose(2.4, GRIP, inward=1, press=.2, mouths=M(1, .8, .1), alive=.15), holds=True),
    # A terra, ma le facce sono di nuovo su, ferme, tutte verso chi guarda. Poi si tira su da lì.
    "lies": move(1.0, pose(0, SPREAD, eyes=1.5, alive=0, empty=0.73, press=0.61), holds=True),
    "gets_up": move(3.0, pose(0, SPREAD, eyes=1.5, alive=0, empty=0.73, press=0.61), pose(1.5, TALL, eyes=.6, empty=0, alive=.3), pose(2.4, TALL, eyes=1, alive=.6), pose(3.0), lag=.1),
    # --- Col volto grande: ogni momento ha il suo volto (look). -------------------------------------
    # Per un momento gli occhi non ci sono più, poi tornano.
    "twitch_face": move(2.6, pose(0), pose(.5, look=BLIND), pose(1.5, look=BLIND, pitch=3), pose(2.6)),
    "loom_face": move(.7, pose(0, face=F(0, .1, .22), pitch=13, aimed=.7, look=STARE), holds=True),
    "ready_embrace_face": move(.7, pose(0, face=F(0, .35, .20), pitch=-9, aimed=.85, gape=.3, mouths=M(.2), look=OPEN), holds=True),
    "ready_canon_face": move(.7, pose(0, face=F(0, 0, -.06), pitch=-7, aimed=.6, mouths=M(.1), look=STARE), holds=True),
    "ready_turn_face": move(.7, pose(0, aimed=.3, pitch=-4, turned=1), holds=True),
    "ready_stare_face": move(1.6, pose(0, face=F(0, .1, .06), pitch=8, aimed=.7, eyes=.25, look=BLIND), pose(1.6, face=F(0, .1, .06), pitch=10, aimed=.7, eyes=.25, lit=.4), holds=True),
    "ready_voice_face": move(.8, pose(0, pitch=-8, aimed=.7, gape=.6, mouths=M(1), look=LOOSE), holds=True),
    # L'Abbraccio diventa un morso: si butta avanti a bocca aperta, la chiude su di lui, e quando torna su ti fissa.
    "embrace_face": move(2.8, pose(0, look=OPEN), pose(.6, face=F(0, .35, -.05), pitch=-13, aimed=.8, gape=1, mouths=M(.5)), pose(1.08, [], IN, face=F(0, .42, .70), pitch=30, aimed=1, gape=1, mouths=M(1)),
        pose(1.2, [], IN, face=F(0, .25, .78), pitch=36, aimed=1, gape=0, mouths=M(0)), pose(1.7, face=F(0, .25, .77), pitch=35, aimed=1, look=STARE), pose(2.3, face=F(0, .1, .20), pitch=4, aimed=.7), pose(2.8), hits=[1.2]),
    # Inspira a denti stretti, e poi tre voci: la mandibola cade ogni volta di più.
    "canon_face": move(2.9, pose(0, look=STARE), pose(.45, face=F(0, 0, -.08), pitch=-9, aimed=.6), pose(.9, [], IN, face=F(0, 0, .02), pitch=3, aimed=.7, gape=.5, mouths=(1, 0, 0), look=OPEN), pose(1.18, pitch=-3, aimed=.7, gape=.05, mouths=(.4, 0, 0)),
        pose(1.35, [], IN, face=F(0, 0, .05), pitch=6, aimed=.7, gape=.75, mouths=(.5, 1, 0)), pose(1.63, pitch=-2, aimed=.7, gape=.2, mouths=(.4, .4, 0)), pose(1.8, [], IN, face=F(0, 0, .09), pitch=11, aimed=.7, gape=1, mouths=M(1)),
        pose(2.3, face=F(0, 0, .06), pitch=8, aimed=.7, gape=.8, mouths=M(.8)), pose(2.9), hits=[.9, 1.35, 1.8]),
    # Di schiena era una faccia; quando si rigira è un'altra.
    "turn_face": move(2.6, pose(0), pose(.45, turned=1, pitch=-3), pose(1.0, face=F(0, 0, -.07), turned=1, pitch=-10, look=OPEN), pose(1.2, [], IN, face=F(0, 0, .06), turned=0, pitch=12, mouths=M(1), gape=.5),
        pose(1.9, face=F(0, 0, .04), pitch=8, mouths=M(.6), gape=.2), pose(2.6), hits=[1.2]),
    "stare_face": move(3.0, pose(0, look=BLIND), pose(.5, face=F(0, .1, .06), pitch=8, aimed=.7, eyes=.05), pose(.7, face=F(0, .1, .06), pitch=8, aimed=.7, eyes=.05), pose(1.4, [], EVEN, face=F(0, .1, .06), pitch=10, aimed=.7, eyes=.05, lit=.8, look=STARE),
        pose(1.5, [], IN, face=F(0, .1, .12), pitch=15, aimed=.8, eyes=1.9, lit=1), pose(2.3, face=F(0, .1, .12), pitch=15, aimed=.8, eyes=1.9, lit=1), pose(3.0), hits=[1.5]),
    # Urla con la mascella sganciata, poi zittisce di colpo, e parla solo quella in ritardo.
    "voice_face": move(4.0, pose(0, look=LOOSE), pose(.6, pitch=-8, aimed=.6, gape=.6, mouths=M(.6)), pose(1.6, pitch=-9, aimed=.6, gape=1, mouths=M(1), eyes=.5), pose(1.85, [], IN, pitch=-6, aimed=.7, gape=0, eyes=.1, look=STARE), pose(2.35, face=F(0, 0, .16), pitch=15, aimed=.9, eyes=.1),
        pose(2.5, [], IN, face=F(0, 0, .18), pitch=17, aimed=.9, eyes=1.5, late_mouth=1), pose(3.1, face=F(0, 0, .16), pitch=15, aimed=.9, late_mouth=.7), pose(4.0), hits=[2.5]),
    "hit_face": move(1.1, pose(0, look=LOOSE), pose(.12, [], OUT_, face=F(0, 0, -.06), pitch=-10, mouths=M(.4), gape=.4), pose(.7, pitch=-2), pose(1.1)),
    # Le facce cadono e il cappuccio resta su, vuoto; poi cede all'indietro.
    "fall_face": move(2.4, pose(0), pose(.22, pitch=-3, eyes=.4), pose(.30, pitch=-3, eyes=.1), pose(1.25, pitch=1, eyes=.1), pose(2.05, [], IN, eyes=.1, raised=.12), pose(2.4, eyes=.1, raised=.10), events=[(.22, DROP)], next="down_face"),
    "down_face": move(1.0, pose(0, eyes=.1, raised=.10), holds=True),
    "rise_face": move(3.4, pose(0, eyes=.1, raised=.10, look=BLIND), pose(1.0, eyes=.1, turned=1), pose(2.7, eyes=.1, turned=1), pose(3.05, eyes=1, look=STARE), pose(3.4), events=[(.5, GATHER)]),
    "die_face": move(8.6, pose(0, look=LOOSE), pose(.7, pitch=-2), pose(4.0, [], EVEN, turned=1, late_turned=-1, pitch=2), pose(5.4, turned=1, late_turned=-1, pitch=3), pose(6.0, turned=1, eyes=.5, pitch=3), pose(6.5, turned=1, eyes=.1, pitch=3), pose(7.3, turned=1, eyes=.02, pitch=4),
        pose(8.2, [], IN, turned=1, eyes=0, raised=.12), pose(8.6, turned=1, eyes=0, raised=.08), events=[(6.5, DROP)], holds=True),
}

NUMBERS = ("inward", "turned", "late_turned", "late_mouth", "eyes", "lit", "alive", "empty", "press", "pitch", "aimed", "gape", "raised", "filled", "unrest", "grip")


def check():
    wrong = []
    for name, m in MOVES.items():
        times = [k["at"] for k in m["keys"]]
        if times != sorted(set(times)) or times[0] != 0 or times[-1] > m["seconds"]:
            wrong.append("%s: le pose non sono in fila nel tempo" % name)
        for h in m["hits"] + [e[0] for e in m["events"]]:
            if not 0 <= h < m["seconds"]:
                wrong.append("%s: un colpo fuori dal movimento" % name)
        if m["next"] and m["next"] not in MOVES:
            wrong.append("%s: poi va in %s, che non c'è" % (name, m["next"]))
        if not m["holds"] and not m["next"] and name != "split":
            last = m["keys"][-1]
            if last["neck"] or any(last.get(n, d) != d for n, d in (("turned", 0), ("empty", 0), ("raised", 1), ("gape", 0), ("lit", 0))):
                wrong.append("%s: non finisce a riposo, e ci tornerebbe di scatto" % name)
        for k in m["keys"]:
            odd = set(k) - set(NUMBERS) - {"at", "neck", "pace", "mouths", "bulge", "face", "look"}
            if odd:
                wrong.append("%s: non so cosa sono %s" % (name, odd))
    if MOVES["gets_up"]["seconds"] != MOVES["rise"]["seconds"]:
        wrong.append("gets_up: dura diverso da rise, e il duello conta quello")
    for name in ("embrace", "canon", "turn", "stare", "voice"):
        for full in (name, name + "_face"):
            if "ready_" + full not in MOVES or not MOVES[full]["hits"]:
                wrong.append("%s: manca l'agguato o il colpo" % full)
            if MOVES[full]["hits"] != MOVES[name]["hits"] and full != "embrace_face":
                wrong.append("%s: arriva a un tempo diverso da quello del corpo" % full)
    return wrong


def write():
    lines = ['[gd_resource type="Resource" script_class="ChoirMovesData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/choir_moves_data.gd" id="1"]',
             '[ext_resource type="Script" path="res://scripts/resources/choir_move.gd" id="2"]', '[ext_resource type="Script" path="res://scripts/resources/choir_pose.gd" id="3"]', ""]
    g = lambda x: "%.5g" % float(x)
    row = lambda kind, a: "%s(%s)" % (kind, ", ".join(g(x) for x in a))
    names = []
    for name, m in MOVES.items():
        ids = []; look = -1
        for i, k in enumerate(m["keys"]):
            ids.append("%s_%d" % (name, i)); lines += ['[sub_resource type="Resource" id="%s"]' % ids[-1], 'script = ExtResource("3")', "at = " + g(k["at"])]
            if k["pace"]:
                lines.append("pace = %d" % k["pace"])
            if k["neck"]:
                lines += ["neck = " + row("PackedVector3Array", [c for p in k["neck"] for c in p[1:]]), "frames = " + row("PackedInt32Array", [p[0] for p in k["neck"]])]
            look = k.get("look", look if i < len(m["keys"]) - 1 or m["holds"] or m["next"] else -1)
            if look >= 0:
                lines.append("look = %d" % look)
            lines += ["%s = %s" % (n, g(k[n])) for n in NUMBERS if n in k]
            lines += ["%s = %s" % (n, row(kind, k[n])) for n, kind in (("mouths", "Vector3"), ("bulge", "Vector2"), ("face", "Vector3")) if n in k]
            lines.append("")
        lines += ['[sub_resource type="Resource" id="%s"]' % name, 'script = ExtResource("2")', 'id = &"%s"' % name, "seconds = " + g(m["seconds"])]
        if m["holds"]:
            lines.append("holds = true")
        if m["next"]:
            lines.append('next = &"%s"' % m["next"])
        if m["hits"]:
            lines.append("hits = " + row("PackedFloat32Array", m["hits"]))
        if m["events"]:
            lines += ["event_at = " + row("PackedFloat32Array", [e[0] for e in m["events"]]), "events = " + row("PackedInt32Array", [e[1] for e in m["events"]])]
        if m["lag"]:
            lines.append("lag = " + g(m["lag"]))
        lines += ['keys = Array[ExtResource("3")]([%s])' % ", ".join('SubResource("%s")' % i for i in ids), ""]
        names.append('SubResource("%s")' % name)
    lines += ["[resource]", 'script = ExtResource("1")', 'moves = Array[ExtResource("2")]([%s])' % ", ".join(names)]
    with open(OUT, "w") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    wrong = check()
    for line in wrong:
        print("[NO]", line)
    if wrong:
        raise SystemExit("Non scrivo niente.")
    print("%d movimenti, controlli passati." % len(MOVES))
    if "--check" not in sys.argv:
        write()
        print("Scritto in data/config/choir_moves.tres.")
