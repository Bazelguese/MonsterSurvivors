#!/usr/bin/env python3
# Le impronte delle linee, quattro per riga (docs/superpowers/plans/2026-12-28-tracce-q2-scegli-il-primo-compagno.md):
# un quadretto per linea, lungo un passo, con dentro le due zampe (o la bava, le gocce, le piume). Si va
# verso l'alto e i quadretti si mettono in fila uno dopo l'altro. R = tono (contorno scuro, pieno, chiaro),
# A = forma: il colore lo mette lo shader. L'ordine è quello di print_lines in data/config/zones_solo.tres.
# Si lancia dalla radice: python3 tools/track_prints.py [--preview <file.png>], poi si importa.
import math, sys
import numpy as np
from PIL import Image, ImageDraw

C = 64  # lato di un quadretto, in pixel
S = 8  # si disegna più grande e poi si riduce
OUT = "art/moor/prints.png"


class Pen:
    """Disegna in coordinate del quadretto; flip = la zampa destra è la sinistra allo specchio."""
    def __init__(self):
        self.body = Image.new("L", (C * S, C * S * 3), 0)
        self.lit = Image.new("L", (C * S, C * S * 3), 0)
        self.at = (32.0, 32.0); self.flip = 1; self.turn = 0.0; self.size = 1.0

    def foot(self, x, y, flip=1, turn=0.0, size=1.0):
        self.at = (x, y); self.flip = flip; self.turn = math.radians(turn); self.size = size

    def spot(self, x, y):
        x, y = x * self.size, y * self.size
        x, y = x * math.cos(self.turn) - y * math.sin(self.turn), x * math.sin(self.turn) + y * math.cos(self.turn)
        return ((self.at[0] + x * self.flip) * S, (self.at[1] + y + C) * S)

    def oval(self, x, y, rx, ry, turn=0.0, lit=False):
        a = math.radians(turn)
        ring = [(math.cos(t) * rx, math.sin(t) * ry) for t in np.linspace(0, math.tau, 40)]
        self.shape([(x + p * math.cos(a) - q * math.sin(a), y + p * math.sin(a) + q * math.cos(a)) for p, q in ring], lit)

    def shape(self, points, lit=False):
        ImageDraw.Draw(self.lit if lit else self.body).polygon([self.spot(*p) for p in points], fill=255)

    # Un dito o un'unghia: largo wa in a, wb in b.
    def bar(self, a, b, wa, wb, lit=False):
        dx, dy = b[0] - a[0], b[1] - a[1]; far = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / far / 2, dx / far / 2
        self.shape([(a[0] + nx * wa, a[1] + ny * wa), (b[0] + nx * wb, b[1] + ny * wb), (b[0] - nx * wb, b[1] - ny * wb), (a[0] - nx * wa, a[1] - ny * wa)], lit)

    def cell(self):
        def small(im):
            # Quello che esce da un'estremità rientra dall'altra: in fila non si vede il taglio.
            big = np.asarray(im.resize((C, C * 3), Image.BOX), float) / 255
            return np.maximum.reduce([big[:C], big[C:2 * C], big[2 * C:]]) > 0.5
        body, lit = small(self.body), small(self.lit)
        ring = body.copy()
        for dy, dx in [(0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)]:
            ring |= np.roll(np.roll(body, dy, 0), dx, 1)
        out = np.zeros((C, C, 4), np.uint8)
        out[ring] = (0, 0, 0, 255); out[body] = (150, 0, 0, 255); out[body & lit] = (255, 0, 0, 255)
        return out


# Le due zampe di un passo: la sinistra indietro, la destra avanti.
def pair(draw, wide=12.0, turn=0.0, size=1.0):
    pen = Pen()
    for side, y in ((-1, 48), (1, 16)):
        pen.foot(32 + side * wide, y, side, turn, size)
        draw(pen)
    return pen


# Furetto: una zampina con quattro dita tonde e un'unghietta per dito.
def ferret(pen):
    pen.oval(0, 5, 6.2, 5.0); pen.oval(0, 5, 3.4, 2.4, lit=True)
    for x, y in ((-7, -1), (-2.6, -5), (2.6, -5), (7, -1)):
        pen.oval(x, y, 2.4, 3.0); pen.bar((x * 1.05, y - 4.0), (x * 1.15, y - 6.6), 1.8, 0.8)


# Talpa: una pala larga con cinque unghioni aperti.
def mole(pen):
    pen.oval(0, 6, 8.6, 5.4); pen.oval(0, 6, 5.0, 2.6, lit=True)
    for k in range(5):
        a = math.radians(-58 + k * 29)
        pen.bar((math.sin(a) * 6, 4 - math.cos(a) * 4), (math.sin(a) * 16, 4 - math.cos(a) * 15), 4.0, 1.2)


# Tartaruga: la suola squadrata di una zampa di ferro, con tre placche e il bullone.
def turtle(pen):
    pen.shape([(-8, -2), (8, -2), (8, 9), (5, 12), (-5, 12), (-8, 9)])
    pen.oval(0, 5, 2.6, 2.6, lit=True)
    for x in (-6, 0, 6):
        pen.shape([(x - 2.3, -11), (x + 2.3, -11), (x + 2.3, -4), (x - 2.3, -4)])


# Tasso: un cuscinetto largo, cinque dita in fila e cinque graffi staccati.
def badger(pen):
    pen.shape([(-9, 11), (-9, 4), (-4, 1), (4, 1), (9, 4), (9, 11), (4, 9), (-4, 9)])
    for k in range(5):
        x = -9.6 + k * 4.8; y = -2.4 - 2.0 * (1 - abs(k - 2) / 2)
        pen.oval(x, y, 2.0, 2.2); pen.bar((x, y - 4.6), (x * 1.12, y - 12.0), 1.9, 0.9, )
    pen.oval(0, 5, 4.6, 1.8, lit=True)


# Lemure: una mano, dita lunghe coi polpastrelli e il pollice di lato.
def lemur(pen):
    pen.oval(0, 7, 5.6, 5.2); pen.oval(0, 7, 3.0, 2.6, lit=True)
    for tip in ((-8.4, -7), (-3.0, -11), (3.0, -10), (7.6, -5)):
        pen.bar((tip[0] * 0.42, 5), tip, 2.8, 2.4); pen.oval(*tip, 2.3, 2.3)
    pen.bar((-3, 9), (-11.4, 5), 3.0, 2.6); pen.oval(-11.4, 5, 2.4, 2.4)


# Medusa: niente zampe, le gocce che lascia: una pozzetta e gli schizzi.
def jelly():
    pen = Pen()
    for x, y, r in ((24, 46, 8.5), (41, 17, 7.0)):
        pen.foot(x, y)
        pen.oval(0, 0, r, r * 0.86); pen.oval(-r * 0.25, -r * 0.25, r * 0.42, r * 0.3, lit=True)
    for x, y, r in ((40, 40, 3.2), (24, 24, 3.6), (47, 53, 2.4), (16, 60, 2.6), (30, 7, 2.6), (51, 30, 2.2)):
        pen.foot(x, y); pen.oval(0, 0, r, r)
        pen.shape([(-r * 0.8, 0.4), (0, r * 2.3), (r * 0.8, 0.4)])
    return pen


# Colibrì: niente zampe, due piume cadute.
def bird():
    pen = Pen()
    for x, y, turn, size in ((22, 47, -28, 1.0), (42, 17, 34, 0.86)):
        pen.foot(x, y, 1, turn, size)
        pen.shape([(0, -15), (4.6, -8), (5.6, 0), (4.0, 7), (0, 10), (-4.0, 7), (-5.6, 0), (-4.6, -8)])
        pen.bar((0, 9), (0, 16), 1.9, 1.4)
        pen.bar((0, -11), (0, 9), 1.8, 1.8, lit=True)
        # Le barbe: tacche nel bordo.
        for side, yy in ((1, -3), (1, 4), (-1, 0)):
            box = [(side * 7.0, yy - 1.6), (side * 2.4, yy + 1.8), (side * 7.0, yy + 1.4)]
            ImageDraw.Draw(pen.body).polygon([pen.spot(*p) for p in box], fill=0)
    return pen


# Lumaca: la bava, un nastro che serpeggia senza interrompersi, coi riflessi.
def snail():
    pen = Pen(); pen.foot(0, 0)
    mid = lambda y: 32 + 6.0 * math.sin(math.tau * y / C)
    ys = np.arange(-C, C * 2 + 1, 1.0)
    wide = lambda y: 8.4 + 1.6 * math.sin(math.tau * 2 * y / C + 1.0)
    pen.shape([(mid(y) - wide(y), y) for y in ys] + [(mid(y) + wide(y), y) for y in ys[::-1]])
    for y0, side, long in ((8, -3.6, 15), (30, 3.2, 10), (44, -2.6, 13)):
        for y in np.arange(y0, y0 + long, 0.5):
            pen.oval(mid(y) + side, y, 1.5, 1.5, lit=True)
    return pen


# Falena: la larva, due file di piedini fitti che si stringono e si allargano a gobbe, e in mezzo le gocce di cera della candela.
def moth():
    pen = Pen()
    for k in range(8):
        y = 4 + k * 8; wide = 10.5 + 2.6 * math.sin(math.tau * k / 8)
        for side in (-1, 1):
            pen.foot(32 + side * wide, y + side, side); pen.oval(0, 0, 3.0, 2.3, 24)
    for x, y, r in ((31, 14, 4.4), (35, 45, 3.6), (28, 56, 2.0)):
        pen.foot(x, y); pen.oval(0, 0, r, r); pen.oval(-r * 0.2, -r * 0.2, r * 0.5, r * 0.45, lit=True)
    return pen


# Scarabeo: sei zampe a uncino, tre per volta, e in mezzo la riga del guscio che striscia.
def scarab():
    pen = Pen()
    for k, (side, y) in enumerate(((-1, 10), (1, 20), (-1, 30), (1, 42), (-1, 52), (1, 62))):
        pen.foot(32 + side * (13 if k % 3 else 10.5), y, side)
        pen.bar((-3.5, 3.5), (5.5, -1.5), 4.4, 3.2); pen.bar((5, -1), (8.5, -8), 3.2, 1.0); pen.bar((4, 0), (10.5, 1.5), 2.6, 0.9)
        pen.oval(-1.5, 2.2, 1.8, 1.3, 24, lit=True)
    for y0, long in ((4, 13), (25, 9), (42, 14)):
        pen.foot(32, y0); pen.bar((0, 0), (0, long), 2.6, 1.6)
    return pen


# Barracuda: non tocca terra, gli anelli della corrente bruciano il suolo e uno scatto li lega.
def pike():
    pen = Pen()
    for x, y, r in ((28, 48, 9.5), (37, 16, 8.0)):
        pen.foot(x, y); pen.oval(0, 0, r, r * 0.8)
        ImageDraw.Draw(pen.body).polygon([pen.spot(math.cos(t) * (r - 3.4), math.sin(t) * (r * 0.8 - 3.4)) for t in np.linspace(0, math.tau, 40)], fill=0)
        for t in (-2.4, -1.9, -1.4):
            pen.oval(math.cos(t) * (r - 1.7), math.sin(t) * (r * 0.8 - 1.7), 1.6, 1.4, lit=True)
    pen.foot(0, 0)
    for a, b in (((30, 39), (38, 33)), ((38, 33), (29, 30)), ((29, 30), (35, 24)), ((41, 8), (33, 4)), ((33, 4), (36, -2)), ((36, -2), (28, -8))):
        pen.bar(a, b, 2.8, 1.8)
    return pen


# Sfinge: la zampa larga di un leone, senza unghie, con la sabbia che ne cade.
def sphinx(pen):
    pen.shape([(-8, 12), (-9.5, 6), (-5, 0), (5, 0), (9.5, 6), (8, 12), (3, 10), (-3, 10)]); pen.oval(0, 5, 4.8, 2.4, lit=True)
    for x, y in ((-10.5, -3.5), (-3.9, -8), (3.9, -8), (10.5, -3.5)):
        pen.oval(x, y, 3.1, 3.9)
    for x, y, r in ((15, 8, 1.4), (13.5, 13, 1.0), (-14, 12, 1.2)):
        pen.oval(x, y, r, r)


# Squalo: picchia a terra col martello che ha in testa: la forma a T coi bordi tondi, e le crepe.
def shark():
    pen = Pen()
    for x, y, turn in ((25, 47, -9), (40, 16, 8)):
        pen.foot(x, y, 1, turn, 0.9)
        pen.bar((-12, -6), (12, -6), 6.4, 6.4); pen.bar((0, -6), (0, 8), 7.0, 4.2)
        pen.bar((-9, -6.6), (9, -6.6), 2.2, 2.2, lit=True)
        for a, b in (((15, -10), (20, -14)), ((-15, -10), (-20, -13)), ((-6, 3), (-12, 7)), ((6, 2), (12, 8))):
            pen.bar(a, b, 2.0, 0.8)
    return pen


# Lombrico: il corpo ad anelli che striscia a onde: una fila di anelli stretti, e ogni tanto uno acceso.
def worm():
    pen = Pen()
    for k in range(-1, 12):
        y = 3 + k * 6.4; x = 32 + 8.0 * math.sin(math.tau * k / 10)
        lean = 26 * math.cos(math.tau * k / 10)
        pen.foot(x, y, 1, lean)
        pen.bar((-7.0, 0), (7.0, 0), 4.2, 4.2)
        if k % 5 == 2:
            pen.bar((-5.4, -0.4), (5.4, -0.4), 1.9, 1.9, lit=True)
    return pen


# Coniglio: un balzo: le due zampe davanti una dietro l'altra, e più avanti le due lunghe di dietro.
def rabbit():
    pen = Pen()
    for x, y in ((29, 58), (36, 47)):
        pen.foot(x, y); pen.oval(0, 0, 3.6, 4.4); pen.oval(0, 0.8, 1.5, 1.7, lit=True)
    for side in (-1, 1):
        pen.foot(32 + side * 10.5, 21 + side * 1.5, side, 7)
        pen.shape([(-3.6, 12), (-4.6, 4), (-5.2, -8), (-3, -13), (3, -13), (5.2, -8), (4.6, 4), (3.6, 12)])
        pen.bar((0, 8), (0, -3), 2.8, 3.4, lit=True)
        for x in (-3.4, 0, 3.4):
            pen.bar((x, -12.5), (x * 1.15, -17), 1.7, 0.7)
    return pen


# Leone: zampa tonda e piena, coi quattro polpastrelli, e un seme di soffione caduto di lato.
def lion(pen):
    pen.shape([(-7, 10), (-8.6, 4), (-4, -1.5), (0, 0.5), (4, -1.5), (8.6, 4), (7, 10), (0, 8)])
    for x, y in ((-9.4, -5), (-3.4, -9.4), (3.4, -9.4), (9.4, -5)):
        pen.oval(x, y, 2.9, 3.3)
    pen.oval(0, 4.4, 3.4, 1.8, lit=True)
    pen.bar((10.6, 18), (12, 11), 1.3, 1.1)
    for tip in ((8.6, 7.4), (11.6, 5.6), (14.6, 6.6), (16.4, 9.4)):
        pen.bar((12, 11), tip, 0.9, 1.1)
    pen.oval(10.4, 19, 1.5, 1.9)


# Montone: lo zoccolo spaccato in due, con le due unghie di dietro.
def ram(pen):
    for side in (-1, 1):
        pen.shape([(side * 0.9, 8), (side * 1.4, -9), (side * 5.0, -5.5), (side * 7.2, 2), (side * 5.6, 8.6)])
        pen.bar((side * 3.4, 4), (side * 3.2, -3), 1.8, 1.2, lit=True)
        pen.oval(side * 4.4, 12.6, 1.7, 2.1)


# Scorpione: tre puntine per lato, una fila dopo l'altra, e in mezzo la riga della coda che struscia.
def scorpion():
    pen = Pen()
    for row, y in enumerate((8, 24, 40, 56)):
        for side in (-1, 1):
            for k, far in enumerate((9.5, 14.0, 18.5)):
                pen.foot(32 + side * far, y + (k - 1) * 3.4 + (4 if side > 0 else 0), side, 24)
                pen.bar((0, 2.6), (0.5, -2.6), 2.6, 1.0)
    for k in range(5):
        pen.foot(32, k * 12.8 + 6.4)
        pen.bar((0, 4.2), (0, -4.2), 2.6, 2.6); pen.bar((0, 2), (0, -2), 1.0, 1.0, lit=True)
    return pen


# Pipistrello: tre artigli lunghi e curvi, staccati, e il segno del polso dell'ala.
def bat(pen):
    for x, lean in ((-5.6, -3.4), (0, 0), (5.6, 3.4)):
        pen.bar((x, 3), (x + lean * 0.6, -5), 3.4, 2.6); pen.bar((x + lean * 0.6, -5), (x + lean * 0.3, -12), 2.6, 0.7)
    pen.oval(0, 7.6, 3.6, 2.8); pen.oval(0, 7.6, 1.8, 1.2, lit=True)


# Axolotl: una manina molle con quattro dita a palletta, e in mezzo la riga ondulata della coda.
def axolotl():
    pen = pair(lambda p: (p.oval(0, 5, 4.6, 3.6), p.oval(0, 5, 2.4, 1.6, lit=True),
                          [(p.bar((x * 0.4, 3), (x, y), 2.4, 2.2), p.oval(x, y, 2.2, 2.2)) for x, y in ((-7.4, 1), (-3.2, -4.6), (2.6, -5.4), (7.4, -1.6))]), 17.5, 12)
    pen.foot(32, 0)
    points = [(math.sin(k / 16 * math.tau) * 3.6, k * 4.0) for k in range(17)]
    for a, b in zip(points, points[1:]):
        pen.bar(a, b, 3.0, 3.0)
    return pen


# Cavalluccio: non poggia: lascia gocce a coppie e, ogni tanto, il ricciolo della coda che sfiora terra.
def seahorse():
    pen = Pen()
    pen.foot(32, 20)
    curl = [(math.cos(a) * (9.4 - a * 1.18), math.sin(a) * (9.4 - a * 1.18)) for a in np.linspace(0.0, 6.6, 26)]
    for k, (a, b) in enumerate(zip(curl, curl[1:])):
        pen.bar(a, b, 3.4 - k * 0.05, 3.4 - k * 0.05)
    for x, y, size in ((20, 44, 1.0), (43, 40, 0.8), (27, 57, 0.95), (45, 54, 1.0)):
        pen.foot(x, y, size=size)
        pen.shape([(0, -7), (3.4, 0.6), (2.6, 3.6), (0, 4.8), (-2.6, 3.6), (-3.4, 0.6)]); pen.oval(-0.8, 1.6, 1.1, 1.5, lit=True)
    return pen


# Cervo: lo zoccolo a cuore, due mezze lune strette e lunghe che si toccano in punta, coi due speroni dietro.
def deer(pen):
    for side in (-1, 1):
        pen.shape([(side * 0.8, 9), (side * 0.7, -4), (side * 1.4, -13), (side * 4.2, -8), (side * 6.0, 0), (side * 5.0, 7.4), (side * 2.8, 9.8)])
        pen.bar((side * 3.0, 5), (side * 2.4, -7), 1.6, 0.8, lit=True)
        pen.oval(side * 3.6, 14.0, 1.3, 1.9)


# Scoiattolo volante: atterra a salti: le due manine vicine in mezzo, e davanti i piedoni lunghi, aperti, a cinque dita.
def squirrel():
    pen = Pen()
    for start in (0, 32):
        for side in (-1, 1):
            pen.foot(32 + side * 5.4, start + 23, side, 6, 0.62)
            pen.oval(0, 3, 4.4, 4.2)
            for x, y in ((-4.6, -4.4), (-1.6, -7.4), (2.0, -7.4), (5.0, -4.4)):
                pen.bar((x * 0.5, 0), (x, y), 2.8, 1.5)
            pen.foot(32 + side * 14.5, start + 11, side, 16, 0.74)
            pen.oval(0, 5.4, 4.0, 6.6); pen.oval(0, 6.4, 1.8, 3.6, lit=True)
            for x, y in ((-6.4, -4.0), (-3.4, -8.6), (0, -10.4), (3.4, -8.6), (6.4, -4.0)):
                pen.bar((x * 0.45, 0), (x, y), 2.8, 1.5)
    return pen


# Clamidosauro: corre su due zampe: tre dita lunghissime e sottili a ventaglio, un dito corto di lato e il tallone stretto.
def frilled(pen):
    pen.oval(0, 8.4, 2.6, 4.2); pen.oval(0, 8.4, 1.1, 2.4, lit=True)
    for x, y in ((-8.4, -5.2), (-0.6, -13.4), (7.4, -7.6)):
        pen.bar((x * 0.12, 5.4), (x * 0.62, y * 0.55), 3.4, 2.4); pen.bar((x * 0.62, y * 0.55), (x, y), 2.4, 0.8)
    pen.bar((1.4, 8.4), (6.6, 6.8), 2.4, 0.9)


# Elefante d'argilla: un tondo pesante e largo, col bordo schiacciato in fuori, e quattro unghie davanti.
def elephant(pen):
    pen.oval(0, 0, 11.6, 12.6); pen.oval(0, 1.2, 7.4, 8.2, lit=True)
    for x, y in ((-7.6, -9.6), (-2.7, -12.8), (2.7, -12.8), (7.6, -9.6)):
        pen.oval(x, y, 2.5, 2.2)


# Pesce palla: non tocca terra: gocce cadute in tondo, come attorno a una palla bagnata, e in mezzo il graffio delle punte.
def puffer():
    pen = Pen()
    for x, y, wide in ((24, 46, 1.0), (41, 15, 0.86)):
        pen.foot(x, y, 1, 0, wide)
        for k in range(9):
            turn = math.tau * k / 9 + 0.3
            far = 9.4 + 1.6 * (k % 2)
            pen.bar((math.sin(turn) * far * 0.72, -math.cos(turn) * far * 0.72), (math.sin(turn) * far, -math.cos(turn) * far), 2.6, 1.0)
        pen.oval(0, 0, 3.4, 2.6); pen.oval(-0.8, -0.6, 1.4, 1.0, lit=True)
    return pen


# Upupa: la zampa dell'uccello che cammina: tre dita davanti, sottili, e uno lungo dietro.
def hoopoe(pen):
    for x, y, wide in ((-7.6, -7.0, 2.3), (0, -11.6, 2.5), (7.2, -7.4, 2.3), (0.8, 9.4, 2.0)):
        pen.bar((0, 0), (x, y), wide, 1.0)
    pen.oval(0, 0, 2.6, 2.6)


# Formica: sei zampette in fila, tre per lato, due unghie l'una, e in mezzo le gocce dell'odore che lascia.
def ant():
    pen = Pen()
    for start in (0, 32):
        for side in (-1, 1):
            for y, out, turn in ((5, 13.0, -24), (15, 17.5, 8), (25, 14.5, 34)):
                pen.foot(32 + side * out, start + y + (3 if side > 0 else 0), side, turn, 0.9)
                pen.bar((0, 3.6), (0, -1.6), 2.6, 2.0)
                for x in (-2.6, 2.6):
                    pen.bar((0, -1.2), (x, -5.2), 1.8, 0.8)
        pen.foot(32, start + 10); pen.oval(0, 0, 2.6, 2.6); pen.oval(-0.6, -0.6, 1.1, 1.1, lit=True)
    return pen


# Cuculo: due dita avanti e due indietro, come tutti i cuculi: una croce storta, larga.
def cuckoo(pen):
    for x, y, wide in ((-5.4, -9.6, 2.7), (4.6, -10.4, 2.7), (-6.6, 7.2, 2.4), (6.0, 6.4, 2.4)):
        pen.bar((0, 0), (x, y), wide, 1.1)
    pen.oval(0, 0, 3.4, 3.4); pen.oval(-0.6, -0.8, 1.6, 1.3, lit=True)


# Martin pescatore: tre dita corte e unite per metà, e davanti il puntino del becco che tocca terra.
def kingfisher(pen):
    pen.shape([(-3.6, -4.6), (0, -6.2), (3.6, -4.6), (2.2, 3.4), (-2.2, 3.4)])
    for x, y in ((-5.4, -9.2), (0, -11.4), (5.4, -9.2)):
        pen.bar((x * 0.6, -4.4), (x, y), 2.2, 0.9)
    pen.bar((0, 2.4), (0, 8.2), 1.8, 0.8)


# Istrice: zampe tonde con cinque unghie, e accanto gli aculei caduti.
def porcupine():
    pen = Pen()
    for x, y, side in ((22, 14, -1), (42, 30, 1), (22, 46, -1), (42, 62, 1)):
        pen.foot(x, y, side, 4 * side, 0.86)
        pen.oval(0, 1.4, 5.6, 5.0); pen.oval(0, 2.0, 3.0, 2.6, lit=True)
        for k in range(5):
            turn = math.radians(-60 + 30 * k)
            pen.bar((math.sin(turn) * 5.0, -math.cos(turn) * 4.4), (math.sin(turn) * 8.8, -math.cos(turn) * 8.4), 1.7, 0.7)
    for x, y, turn in ((10, 32, 28), (54, 12, -20), (54, 48, 34)):
        pen.foot(x, y, 1, turn); pen.bar((0, 6.4), (0, -6.4), 1.7, 0.6)
    return pen


# Lucciola: sei puntini di zampe leggere, e una goccia di luce ogni due passi: una piena, una vuota.
def firefly():
    pen = Pen()
    for start in (0, 32):
        for side in (-1, 1):
            for y, out in ((6, 10.5), (15, 14.0), (24, 11.0)):
                pen.foot(32 + side * out, start + y + (3 if side > 0 else 0), side, 14 * side, 0.9)
                pen.bar((0, 2.6), (0, -2.6), 2.2, 1.0)
        pen.foot(32, start + 17); pen.oval(0, 0, 5.0, 5.0)
        if start == 0:
            pen.oval(0, 0, 3.0, 3.0, lit=True)
    return pen


# Ghepardo: quattro dita lunghe con le unghie che non rientrano mai, e dietro lo strappo della corsa.
def cheetah(pen):
    pen.oval(0, 2.6, 4.6, 3.8)
    for x, y, turn in ((-6.2, -3.6, -22), (-2.3, -6.8, -7), (2.3, -6.8, 7), (6.2, -3.6, 22)):
        pen.oval(x, y, 1.9, 2.9, turn)
        a = math.radians(turn); pen.bar((x + math.sin(a) * 2.6, y - math.cos(a) * 2.6), (x + math.sin(a) * 5.8, y - math.cos(a) * 5.8), 1.5, 0.6)
    pen.bar((0, 7.4), (0, 14.0), 3.2, 0.8)


# Rana: una mano larga con quattro dita a pallina, e fra una e l'altra il cerchio di dove si è seduta.
def frog():
    pen = Pen()
    for x, y, side in ((14, 14, -1), (50, 14, 1)):
        pen.foot(x, y, side, 16, 0.9)
        pen.oval(0, 3.0, 3.6, 3.2)
        for turn in (-54, -18, 18, 54):
            a = math.radians(turn); tip = (math.sin(a) * 9.4, 2.0 - math.cos(a) * 9.4)
            pen.bar((0, 2.0), tip, 1.7, 1.3); pen.oval(tip[0], tip[1], 1.9, 1.9)
    pen.foot(32, 44)
    for turn in range(0, 360, 30):
        a = math.radians(turn); b = math.radians(turn + 19)
        pen.bar((math.cos(a) * 13, math.sin(a) * 9), (math.cos(b) * 13, math.sin(b) * 9), 2.4, 2.4)
    pen.oval(0, 0, 3.4, 2.4)
    return pen


# Gipeto: tre dita con gli artigli e lo sperone, e ogni due passi un ossicino lasciato lì.
def vulture():
    pen = Pen()
    for x, y, side in ((22, 46, -1), (42, 14, 1)):
        pen.foot(x, y, side, 0, 0.95)
        for turn in (-34, 0, 34):
            a = math.radians(turn); tip = (math.sin(a) * 9.6, -math.cos(a) * 9.6)
            pen.bar((0, 1.0), tip, 3.0, 2.0); pen.bar(tip, (tip[0] * 1.42, tip[1] * 1.42), 1.7, 0.5)
        pen.bar((0, 0), (0, 7.6), 2.6, 0.9)
    pen.foot(46, 42, 1, 34, 0.9); pen.bar((0, 6.0), (0, -6.0), 2.2, 2.2)
    for y in (-6.6, 6.6):
        for x in (-1.8, 1.8):
            pen.oval(x, y, 2.1, 2.1)
    return pen


# Bruco: tante paia di piedini tondi vicini, e un filo di seta che corre in mezzo a onda.
def grub():
    pen = Pen()
    for k in range(5):
        for side in (-1, 1):
            pen.foot(32 + side * 8.5, 7 + k * 12.6, side); pen.oval(0, 0, 3.0, 2.5); pen.oval(-0.5, -0.4, 1.2, 0.9, lit=True)
    pen.foot(0, 0)
    spots = [(32 + math.sin(math.tau * k / 16) * 3.4, k * 4.0) for k in range(17)]
    for a, b in zip(spots, spots[1:]):
        pen.bar(a, b, 1.3, 1.3)
    return pen


# Grillo: due piedini davanti vicini, e dietro le zampone del salto, lunghe e piegate a V, coi loro uncini.
def cricket():
    pen = Pen()
    for side in (-1, 1):
        pen.foot(32 + side * 5, 14, side); pen.oval(0, 0, 1.9, 3.0)
        pen.foot(32 + side * 9, 24, side, -10); pen.bar((0, 3.0), (1.5, -3.5), 2.0, 1.2)
        pen.foot(32 + side * 12, 46, side)
        pen.bar((-3.5, -7.0), (3.5, 3.0), 3.4, 2.4); pen.bar((3.5, 3.0), (-1.0, 10.0), 2.4, 1.4)
        for y in (-3.0, 1.0):
            pen.bar((y * 0.7 + 0.5, y), (y * 0.7 + 4.6, y - 1.8), 1.5, 0.5)
    return pen


# Canocchia: tante zampette a trattino, e in mezzo, ogni tanto, il cerchio di un pugno nell'acqua.
def mantis():
    pen = Pen()
    for k in range(4):
        for side in (-1, 1):
            pen.foot(32 + side * 13, 8 + k * 16, side, 24); pen.bar((-3.6, 0), (3.6, 0), 2.4, 1.0)
    pen.foot(32, 32)
    for turn in range(0, 360, 45):
        a = math.radians(turn + 8); b = math.radians(turn + 38)
        pen.bar((math.cos(a) * 7.5, math.sin(a) * 7.5), (math.cos(b) * 7.5, math.sin(b) * 7.5), 2.2, 2.2)
    pen.oval(0, 0, 2.8, 2.8); pen.oval(-0.8, -0.8, 1.2, 1.2, lit=True)
    return pen


# Casuario: tre dita grosse da dinosauro, quella dentro con un'unghia lunga come un coltello.
def cassowary(pen):
    pen.oval(0, 5.5, 4.4, 4.0)
    for x, y, far in ((-7.2, -3.4, 7.0), (0.0, -7.4, 4.2), (6.8, -2.6, 4.0)):
        pen.bar((0, 4.0), (x, y), 4.8, 3.8); pen.oval(x, y, 2.3, 2.5)
        a = math.atan2(y - 4.0, x); pen.bar((x, y), (x + math.cos(a) * far, y + math.sin(a) * far), 2.4, 0.5)


# Diavolo spinoso: zampe tozze a stella con cinque punte, e in mezzo la riga a puntini della coda.
def devil():
    pen = Pen()
    for x, y, side in ((15, 46, -1), (49, 14, 1)):
        pen.foot(x, y, side, 12, 0.95); pen.oval(0, 1.0, 4.8, 4.4); pen.oval(0, 1.4, 2.4, 2.0, lit=True)
        for turn in (-84, -42, 0, 42, 84):
            a = math.radians(turn); pen.bar((math.sin(a) * 3.6, 1.0 - math.cos(a) * 3.6), (math.sin(a) * 9.4, 1.0 - math.cos(a) * 9.4), 3.0, 0.6)
    pen.foot(32, 0)
    for k in range(8):
        pen.bar((-1.6 + (k % 2) * 1.6, 2.0 + k * 8.0), (0.0 + (k % 2) * 1.6, 5.4 + k * 8.0), 1.8, 1.4)
    return pen


# Cactus: piedi di radice con quattro dita aperte, e di fianco il puntino di spine di un figlio che rotola.
def cactus():
    pen = Pen()
    for x, y, side in ((18, 44, -1), (44, 16, 1)):
        pen.foot(x, y, side, 8); pen.oval(0, 3.0, 4.2, 3.6)
        for turn, far in ((-62, 8.0), (-22, 10.5), (18, 10.0), (58, 8.0)):
            a = math.radians(turn); pen.bar((math.sin(a) * 2.6, 2.0 - math.cos(a) * 2.6), (math.sin(a) * far, 2.0 - math.cos(a) * far), 3.0, 1.2)
    for x, y in ((46, 50), (52, 42), (45, 38)):
        pen.foot(x, y); pen.oval(0, 0, 1.6, 1.6)
    return pen


# Calamaro volante: tocca terra solo ogni tanto: un ciuffo di quattro riccioli, e due virgole d'aria ai lati.
def squid():
    pen = Pen()
    pen.foot(32, 40)
    for x in (-9.0, -3.2, 3.2, 9.0):
        s = 1 if x > 0 else -1
        pen.bar((x * 0.4, -5.0), (x, 3.0), 3.4, 2.6); pen.bar((x, 3.0), (x + s * 3.0, 6.0), 2.6, 1.4); pen.bar((x + s * 3.0, 6.0), (x + s * 4.4, 3.6), 1.4, 1.0)
    pen.foot(32, 12)
    for s in (-1, 1):
        pen.bar((s * 6.0, 4.0), (s * 14.0, -1.0), 2.2, 1.6); pen.bar((s * 14.0, -1.0), (s * 21.0, -9.0), 1.6, 0.5)
    return pen


# Rana pescatrice: la pancia che sfiora il terreno, le due pinne, e davanti il segno a zigzag dell'esca.
def angler():
    pen = Pen()
    pen.foot(32, 44); pen.oval(0, 0, 6.0, 8.0); pen.oval(0, 1.0, 3.0, 4.6, lit=True)
    for s in (-1, 1):
        pen.bar((s * 7.0, -1.0), (s * 14.0, 6.0), 4.4, 1.4)
    pen.foot(32, 18)
    for a, b in (((-7.0, 8.0), (-1.0, 3.0)), ((-1.0, 3.0), (-4.0, -1.0)), ((-4.0, -1.0), (4.0, -8.0))):
        pen.bar(a, b, 2.6, 1.8)
    pen.oval(5.2, -9.4, 2.6, 2.6, lit=True)
    return pen


# Chitone: striscia sul piede largo: una pista piena coi bordi a scaglie, e in mezzo i graffi della lingua.
def chiton():
    pen = Pen()
    for k in range(5):
        y = 4 + k * 13.0
        for s in (-1, 1):
            pen.foot(32 + s * 11.5, y, s, 12); pen.oval(0, 0, 4.2, 5.4); pen.bar((-2.0, 3.4), (3.0, 3.4), 1.4, 1.0, lit=True)
        pen.foot(32, y + 5)
        for x in (-3.6, 0.0, 3.6):
            pen.bar((x, -3.0), (x, 3.0), 1.5, 0.9)
    return pen


# Vespa: non cammina: sei puntini dove si è posata un attimo, e in mezzo il buco dell'ago.
def wasp():
    pen = Pen()
    for x, y, s in ((20, 20, -1), (17, 33, -1), (21, 46, -1), (44, 20, 1), (47, 33, 1), (43, 46, 1)):
        pen.foot(x, y, s, 24); pen.bar((0.0, 3.4), (0.0, -3.4), 2.0, 0.8)
    pen.foot(32, 40); pen.oval(0, 0, 4.4, 5.2); pen.oval(0, 0.6, 2.0, 2.6, lit=True)
    pen.bar((0.0, -7.0), (0.0, -14.0), 1.8, 0.6)
    return pen


# Planaria: una scia di bava larga che ondeggia, e di fianco il pezzetto che la segue per conto suo.
def flatworm():
    pen = Pen()
    for k in range(9):
        y = 2 + k * 7.5
        pen.foot(26 + 6.5 * math.sin(k * 0.84), y); pen.oval(0, 0, 7.4, 5.4); pen.oval(-1.5, 0, 2.2, 2.6, lit=True)
    for k in range(5):
        pen.foot(50 + 3.0 * math.sin(k * 1.4), 8 + k * 12.0); pen.oval(0, 0, 3.0, 4.6)
    return pen


# Fregata: non tocca terra: tre penne cadute di taglio, e la brace che le è scappata di gola.
def frigate():
    pen = Pen()
    for x, y, turn in ((18, 18, -34), (46, 32, 28), (22, 50, -20)):
        pen.foot(x, y, 1, turn); pen.bar((0.0, 10.0), (0.0, -10.0), 5.2, 1.6); pen.bar((0.0, 12.0), (0.0, -8.0), 1.2, 0.8, lit=True)
    pen.foot(42, 56); pen.oval(0, 0, 3.6, 3.6); pen.oval(0, 0, 1.6, 1.6, lit=True)
    pen.foot(50, 12); pen.oval(0, 0, 2.6, 2.6)
    return pen


# Ragno palombaro: otto punte a ventaglio, e il cerchio bagnato della bolla che si trascina dietro.
def diver():
    pen = Pen()
    for x, y, turn in ((24, 12, -10), (15, 20, -36), (11, 32, -64), (15, 44, -100)):
        for s in (-1, 1):
            pen.foot(32 + s * (32 - x), y, s, -turn); pen.bar((0.0, 4.4), (0.0, -4.4), 3.0, 0.9)
    for k in range(14):
        a = math.tau * k / 14
        pen.foot(32 + 11.0 * math.cos(a), 47 + 9.0 * math.sin(a)); pen.oval(0, 0, 2.3, 1.9)
    return pen


# Megattera: non cammina: la riva che ha lasciato, tre righe di schiuma una dietro l'altra.
def whale():
    pen = Pen()
    for y, wide in ((12, 26), (33, 20), (54, 26)):
        for k in range(9):
            x = (k - 4) / 4.0
            pen.foot(32 + x * wide, y + 7.0 * x * x); pen.oval(0, 0, 4.0, 2.6); pen.oval(0, -0.6, 2.2, 1.0, lit=True)
    return pen


# Granchio scultore: due file di punte, e le palline di sabbia che si lascia in mezzo, a raggiera.
def sand_crab():
    pen = Pen()
    for y in (8, 24, 40, 56):
        for s in (-1, 1):
            pen.foot(32 + s * 23, y + s * 3, s, 38); pen.bar((0.0, 4.2), (0.0, -4.2), 3.2, 1.0)
    for x, y in ((32, 10), (25, 20), (39, 22), (31, 32), (23, 43), (40, 44), (32, 56)):
        pen.foot(x, y); pen.oval(0, 0, 3.4, 3.4); pen.oval(-0.8, -0.8, 1.4, 1.4, lit=True)
    return pen


# Ratto canguro: due piedi lunghissimi appaiati, e la riga della coda che li tiene in equilibrio.
def jumper():
    pen = Pen()
    for s in (-1, 1):
        pen.foot(32 + s * 10, 24, s, 5); pen.bar((0.0, 15.0), (0.0, -8.0), 5.6, 7.6); pen.oval(0, 15, 2.8, 2.6)
        for x in (-3.0, 0.0, 3.0):
            pen.bar((x, -8.0), (x * 1.5, -15.0), 2.4, 1.0)
        pen.oval(0, 2, 1.6, 7.0, lit=True)
    pen.foot(32, 54); pen.bar((0.0, -9.0), (0.0, 9.0), 1.6, 3.2)
    return pen


# Serpente delle correnti: l'onda del corpo, e accanto il tondo dove ha posato la perla.
def sky_snake():
    pen = Pen()
    for k in range(17):
        y = 1 + k * 3.9
        pen.foot(30 + 13.0 * math.sin(math.tau * y / 64.0), y); pen.oval(0, 0, 4.4, 3.4); pen.oval(0, 0, 1.6, 1.8, lit=True)
    pen.foot(52, 46); pen.oval(0, 0, 5.4, 5.4); pen.oval(-1.2, -1.2, 2.4, 2.4, lit=True)
    return pen


# Geco elettrostatico: quattro palme larghe a dita tonde, e fra l'una e l'altra un più e un meno.
def gecko():
    pen = Pen()
    for x, y, s in ((16, 14, -1), (48, 30, 1), (16, 46, -1), (48, 62, 1)):
        pen.foot(x, y, s, 12); pen.oval(0, 2, 5.0, 4.4)
        for turn in (-70, -35, 0, 35, 70):
            a = math.radians(turn); dx, dy = math.sin(a), -math.cos(a)
            pen.bar((dx * 3.0, 2 + dy * 3.0), (dx * 8.6, 2 + dy * 8.6), 2.0, 1.6); pen.oval(dx * 9.4, 2 + dy * 9.4, 2.4, 2.4)
        pen.oval(0, 2, 2.4, 2.0, lit=True)
    pen.foot(32, 22); pen.bar((-4, 0), (4, 0), 2.2, 2.2); pen.bar((0, -4), (0, 4), 2.2, 2.2)
    pen.foot(32, 54); pen.bar((-4, 0), (4, 0), 2.2, 2.2)
    return pen


# Stella canestro: rotola: il tondo del corpo, e attorno i riccioli delle braccia che si srotolano.
def basket_star():
    pen = Pen()
    pen.foot(32, 32); pen.oval(0, 0, 7.0, 7.0); pen.oval(0, 0, 3.0, 3.0, lit=True)
    for k in range(5):
        a = math.tau * k / 5.0 - math.pi / 2
        for n in range(9):
            r = 9.0 + n * 2.0; b = a + 0.10 * n
            pen.oval(math.cos(b) * r, math.sin(b) * r, 2.8 - n * 0.14, 2.8 - n * 0.14)
        b = a + 1.15
        pen.oval(math.cos(b) * 23.0, math.sin(b) * 23.0, 2.0, 2.0); pen.oval(math.cos(b - 0.14) * 20.5, math.sin(b - 0.14) * 20.5, 1.6, 1.6)
    return pen


LINES = [("furetto", lambda: pair(ferret, 9.5, 6)), ("talpa", lambda: pair(mole, 14.0, 14, 0.92)), ("tartaruga", lambda: pair(turtle, 14.0)),
         ("tasso", lambda: pair(badger, 13.5, 5)), ("lemure", lambda: pair(lemur, 13.0, 10)), ("medusa", jelly), ("colibri", bird), ("lumaca", snail),
         ("falena", moth), ("scarabeo", scarab), ("barracuda", pike), ("sfinge", lambda: pair(sphinx, 13.0, 6)),
         ("squalo", shark), ("lombrico", worm), ("coniglio", rabbit), ("leone", lambda: pair(lion, 12.0, 4)),
         ("agnello", lambda: pair(ram, 10.5, 3)), ("scorpione", scorpion), ("pipistrello", lambda: pair(bat, 11.0, 6)), ("axolotl", axolotl),
         ("cavalluccio", seahorse), ("cervo", lambda: pair(deer, 9.0, 3)), ("scoiattolo", squirrel), ("clamidosauro", lambda: pair(frilled, 8.5, 2)),
         ("elefante", lambda: pair(elephant, 14.0, 2)), ("pescepalla", puffer), ("upupa", lambda: pair(hoopoe, 9.0, 8)), ("formica", ant),
         ("cuculo", lambda: pair(cuckoo, 9.0, 6)), ("martin", lambda: pair(kingfisher, 7.5, 3)), ("istrice", porcupine), ("lucciola", firefly),
         ("ghepardo", lambda: pair(cheetah, 6.0, 0)), ("rana", frog), ("gipeto", vulture), ("bruco", grub),
         ("grillo", cricket), ("canocchia", mantis), ("casuario", lambda: pair(cassowary, 10.0, 4)), ("diavolo", devil),
         ("cactus", cactus), ("calamaro", squid), ("rana_pescatrice", angler), ("chitone", chiton),
         ("vespa", wasp), ("planaria", flatworm), ("fregata", frigate), ("ragno", diver),
         ("megattera", whale), ("granchio", sand_crab), ("ratto_canguro", jumper), ("serpente", sky_snake),
         ("geco", gecko), ("stella_canestro", basket_star)]


def main():
    sheet = np.zeros((C * math.ceil(len(LINES) / 4), C * 4, 4), np.uint8)
    for k, (_, draw) in enumerate(LINES):
        sheet[k // 4 * C:k // 4 * C + C, k % 4 * C:k % 4 * C + C] = draw().cell()
    Image.fromarray(sheet).save(OUT)
    if "--preview" in sys.argv:
        big = Image.new("RGB", (len(LINES) * 200, 620), (66, 74, 60))
        tones = [(226, 72, 50), (170, 118, 62), (150, 160, 170), (225, 110, 170), (240, 210, 70), (70, 130, 225), (150, 215, 235), (90, 190, 90), (225, 110, 170), (226, 72, 50), (70, 130, 225), (170, 118, 62), (70, 130, 225), (240, 210, 70), (90, 190, 90), (150, 215, 235), (226, 72, 50), (170, 118, 62), (150, 160, 170), (225, 110, 170), (70, 130, 225), (90, 190, 90), (240, 210, 70), (150, 215, 235), (170, 118, 62), (70, 130, 225), (226, 72, 50), (90, 190, 90), (225, 110, 170), (150, 215, 235), (150, 160, 170), (240, 210, 70), (226, 72, 50), (70, 130, 225), (225, 110, 170), (90, 190, 90), (226, 72, 50), (70, 130, 225), (170, 118, 62), (90, 190, 90), (90, 190, 90), (150, 215, 235), (240, 210, 70), (150, 160, 170), (150, 160, 170), (225, 110, 170), (226, 72, 50), (70, 130, 225), (70, 130, 225), (170, 118, 62), (170, 118, 62), (150, 215, 235), (240, 210, 70), (225, 110, 170)]
        for k in range(len(LINES)):
            cell = sheet[k // 4 * C:k // 4 * C + C, k % 4 * C:k % 4 * C + C].astype(float)
            t = cell[..., :1] / 255; tint = np.array(tones[k], float)
            c = np.where(t < 0.1, tint * 0.22, np.where(t < 0.8, tint, tint * 0.55 + 115))
            im = Image.fromarray(np.dstack([c, cell[..., 3]]).astype(np.uint8)).resize((192, 192), Image.NEAREST)
            for row in range(3):
                big.paste(im, (k * 200 + 4, 610 - 192 * (row + 1)), im)
        big.save(sys.argv[sys.argv.index("--preview") + 1])
    print("scritto", OUT)


if __name__ == "__main__":
    main()
