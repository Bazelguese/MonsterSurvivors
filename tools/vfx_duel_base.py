"""L'attacco base nel duello, per il forno: un colpo per mostro, e il suo raggio (il frutto Susinferno).

Sono piu' piccoli e corti dei colpi delle mosse (tools/vfx_duel.py, di cui usano gli attrezzi e le
regole): stanno dentro la meta' dell'altezza del boss e durano mezzo secondo. I frutti li
raddoppiano, li ingrandiscono e li tingono: per questo ognuno sta attorno a x = 0 e non riempie il
corpo. BASE_HITS, in fondo, dice di chi sono e come reagisce il boss; li scrive nei dati
tools/link_duel_hits.py (anticipi) insieme a tools/fruits.py (schede).
"""

import math

import numpy as np

from vfx_core import *  # noqa: F401,F403 - gli strumenti di disegno
from vfx_duel import CHEST, Hit, clamp01, gash, jaws, join, lightning, pop, spray
from vfx_duel_far import HOT, local, mix, stream
from vfx_lines import arc, capsule, crag, star


class Base(Hit):
    """La base: breve, col lampo piccolo."""

    SECONDS = 0.5
    BITE = 0.1
    FADE = 0.18
    ROOTED = False  # esce da terra


class StabHit(Base):
    """Furetto: una stoccata di fuoco entra nel petto e lascia una vampata."""

    PREVIEW = "fire"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = clamp01(self.t / self.BITE) ** 1.5
        tail = clamp01((u - 0.05) / 0.16)
        stream(frame, (-58, CHEST + 9), (16, CHEST - 3), 4.0, 11.0, head, tail, -2.0, HOT, 1.2, self.t * 40.0, alpha)
        if u >= 0.0:
            for k, (x, y) in enumerate(((6, 6), (15, -3), (-2, -5))):
                size = 7.5 * (1.0 - clamp01(u / 0.36)) ** 0.7 * (1.0 if k == 0 else 0.7)
                if size > 0.8:
                    flame(frame, x, CHEST + y, size, u * 2.6 + k * 0.3, 1.0)
        pop(frame, 9, CHEST - 2, u, 14, 26.0)

    @staticmethod
    def particles():
        return spray(2101, 16, 8, 54, (40, 130), (-20, 120), StabHit.BITE, side=40)


class SplashHit(Base):
    """Medusa: un'onda si arriccia attorno al boss e gli si chiude addosso."""

    PREVIEW = "water"
    BITE = 0.12

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        shut = ease_out(clamp01(self.t / self.BITE))
        radius = 42.0 - 22.0 * shut + 8.0 * ease_out(clamp01(u / 0.3))
        fat = 17.0 * (1.0 - 0.7 * clamp01(u / 0.34))
        turn = math.pi * (0.62 - 0.5 * shut) + u * 3.4
        dist, angle = frame.polar(0, CHEST, 1.0)
        for way in (0.0, math.pi):
            # Ogni braccio e' un'onda: sottile in coda, gonfia in testa, con la cresta che si arriccia.
            along = np.mod(angle - turn - way, math.tau) / 2.7
            there = along <= 1.0
            wide = fat * np.clip(along, 0.0, 1.0) ** 1.4
            depth = radius + 2.0 * np.sin(along * 14.0 - self.t * 30.0) * np.clip(along, 0.0, 1.0) - dist
            for share, step in ((1.0, 2), (0.74, 3), (0.5, 4), (0.27, 6)):
                frame.fill(there & (depth >= -1.0) & (depth <= wide * share), step, MAIN, alpha)
            frame.fill(there & (np.abs(depth) <= 1.3) & (along > 0.25), 7, MAIN, alpha)
            tip = turn + way + 2.7
            for k, (back, inner, size) in enumerate(((0.0, 0.3, 0.44), (-0.16, 0.05, 0.3), (0.1, 0.62, 0.26))):
                near = radius - fat * inner
                frame.disc(math.cos(tip + back) * near, CHEST + math.sin(tip + back) * near, fat * size, 7 if k else 6, MAIN, alpha)
        pop(frame, 0, CHEST, u, 13, 28.0)

    @staticmethod
    def particles():
        return spray(2102, 22, 0, 52, (50, 130), (10, 150), SplashHit.BITE, life=(0.3, 0.5), size=(1, 2))


class NeedlesHit(Base):
    """Colibri': tre aghi di vento si piantano uno dopo l'altro, ognuno con il suo sbuffo."""

    PREVIEW = "water"
    AIMS = ((-4, CHEST - 13), (7, CHEST + 9), (3, CHEST - 2))
    BEATS = (0.07, 0.14)

    def draw(self, frame):
        for n, aim in enumerate(self.AIMS):
            u = self.after(0.07 * n)
            v = clamp01(1.0 + u / 0.07)
            alpha = 1.0 - clamp01((u - 0.16) / 0.12)
            if v <= 0.0 or alpha <= 0.0:
                continue
            x, y = mix((-74, aim[1] + 5), aim, v)
            shiver = 1.4 * math.sin(u * 90.0) * math.exp(-u * 12.0) if u > 0.0 else 0.0
            capsule(frame, x - 21, y + 1.6 + shiver, x + 3, y, 2.6, 3, MAIN, alpha)
            capsule(frame, x - 17, y + 1.2 + shiver, x + 5, y, 1.3, 7, MAIN, alpha)
            if u < 0.0:
                frame.line(x - 46, y + 3, x - 24, y + 1.6, 4, MAIN, 0.8)
            elif u < 0.2:
                grow = ease_out(u / 0.2)
                for share, step in ((1.0, 3), (0.5, 6)):
                    frame.fill(np.abs(np.hypot((frame.px - x) / 0.5, frame.py - y) - (4 + 13 * grow)) <= 2.2 * share * (1.0 - grow) + 0.3, step, MAIN, 1.0 - grow)
            pop(frame, x, y, u, 9, 20.0, 0.09)

    @staticmethod
    def particles():
        return join(*[spray(2103 + n, 6, x, -y, (30, 90), (-20, 90), 0.1 + 0.07 * n, side=30) for n, (x, y) in enumerate(NeedlesHit.AIMS)])


class SpikeHit(Base):
    """Talpa: uno spuntone di roccia gli esce da sotto i piedi, con due schegge ai lati."""

    PREVIEW = "earth"
    SECONDS = 0.6
    ROOTED = True

    def draw(self, frame):
        u, alpha = self.after(), 1.0 - clamp01((self.t - 0.46) / 0.12)
        drop = clamp01((u - 0.24) / 0.22) ** 2
        for x, high, wide, lean, late in ((-15, 27, 11, -7, 0.03), (16, 31, 12, 8, 0.045), (0, 60, 19, 3, 0.0)):
            grown = ease_out(clamp01((self.t - late - 0.01) / 0.08))
            shake = 1.0 * math.sin(self.t * 95.0) if 0.0 < u < 0.14 else 0.0
            crag(frame, x + shake, 6, high * grown * (1.0 - drop), wide, lean, alpha)
        pop(frame, 3, -52, u, 14, 26.0)

    @staticmethod
    def particles():
        return spray(2106, 24, 0, 6, (30, 110), (70, 200), 0.04, kind=GRIT, steps=(3, 4, 5, 6), size=(1, 2), life=(0.35, 0.6))


class LashHit(Base):
    """Lumaca: una frustata di rovi gli passa di traverso sul petto e ci lascia le spine."""

    PREVIEW = "nature"

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        head = ease_out(clamp01((self.t - 0.01) / (self.BITE + 0.03)))
        tail = clamp01((u - 0.12) / 0.24) ** 2
        a, b, bend = (-46, CHEST - 13), (32, CHEST + 29), -13.0
        dx, dy = b[0] - a[0], b[1] - a[1]
        size = math.hypot(dx, dy)

        def at(v, off=0.0):
            side = bend * 4.0 * v * (1.0 - v) + 2.0 * math.sin(v * 17.0 - self.t * 14.0) + off
            return a[0] + dx * v - dy / size * side, a[1] + dy * v + dx / size * side

        count = 26
        spots = [k / count for k in range(count + 1) if tail <= k / count <= head]
        for half, step in ((4.6, 1), (3.6, 3), (1.6, 5)):
            for v, w in zip(spots, spots[1:]):
                x0, y0 = at(v)
                x1, y1 = at(w)
                capsule(frame, x0, y0, x1, y1, half * (0.55 + 0.45 * math.sin(math.pi * min(v + 0.12, 1.0))), step, MAIN, alpha)
        for k, v in enumerate(spots[1:-1:3]):
            way = 1.0 if k % 2 else -1.0
            x0, y0 = at(v - 0.022, 2.4 * way)
            x1, y1 = at(v + 0.022, 2.4 * way)
            x2, y2 = at(v + 0.03, 11.0 * way)
            frame.tri(x0, y0, x1, y1, x2, y2, 7, MAIN, alpha)
        pop(frame, -4, CHEST + 9, u, 13, 26.0)

    @staticmethod
    def particles():
        return spray(2107, 18, 0, 52, (40, 120), (-40, 110), LashHit.BITE, side=36, kind=GRIT, steps=(3, 5, 6), size=(1, 2))


class ZapHit(Base):
    """Lemure: una scintilla gli salta addosso e gli corre su tutto il petto."""

    PREVIEW = "water"
    BEATS = (0.12,)

    def draw(self, frame):
        u = self.after()
        shape = int(self.t * 24.0)
        if u < 0.0:
            x, y = mix((-70, CHEST + 12), (0, CHEST), clamp01(1.0 + u / self.BITE))
            lightning(frame, 40 + shape, x - 28, y + 6, x, y, 5.0, 4, 1.9)
            frame.disc(x, y, 5.0, 5)
            frame.disc(x, y, 3.0, 7)
            frame.glow(x, y, 18.0, 0.6)
            return
        alpha = self.shown()
        left = 1.0 - clamp01(u / 0.34)
        for k in range(5):
            a = k * math.tau / 5 + 0.7 + (shape % 3) * 0.35
            reach = (20.0 + 9.0 * ((k + shape) % 2)) * (0.5 + 0.5 * left)
            lightning(frame, 60 + shape * 7 + k, 0, CHEST, math.cos(a) * reach, CHEST + math.sin(a) * reach, 5.0, 4, 1.7 * left + 0.4, alpha)
        frame.disc(0, CHEST, 6.0 * left, 7, MAIN, alpha)
        frame.glow(0, CHEST, 30.0, 0.5 * left)
        pop(frame, 0, CHEST, u, 15, 28.0)

    @staticmethod
    def particles():
        return join(spray(2108, 14, 0, 52, (60, 150), (-60, 120), ZapHit.BITE), spray(2109, 8, 0, 52, (50, 120), (-40, 100), ZapHit.BITE + 0.12))


class BiteHit(Base):
    """Tartaruga: due file di denti si chiudono di scatto e danno uno strattone."""

    PREVIEW = "plain"
    BITE = 0.12

    def draw(self, frame):
        u, alpha = self.after(), self.shown()
        shut = clamp01(self.t / self.BITE) ** 2
        tug = 4.0 * math.sin(u * 40.0) * clamp01(1.0 - u / 0.2) if u > 0.0 else 0.0
        jaws(frame, tug, CHEST, 29.0 * ease_out(self.t / 0.07), 11.0, 21.0 * (1.0 - shut), alpha)
        pop(frame, 0, CHEST, u, 15, 26.0)

    @staticmethod
    def particles():
        return spray(2110, 18, 0, 52, (50, 140), (-20, 130), BiteHit.BITE, ramp=GREY)


class ClawsHit(Base):
    """Tasso: due graffiate a mezzaluna, di tre artigli, si incrociano sul petto."""

    PREVIEW = "plain"
    BITE = 0.07
    BEATS = (0.13,)

    def draw(self, frame):
        for n, way in enumerate((1.0, -1.0)):
            u = self.after(0.13 * n)
            head = ease_out(clamp01((u + self.BITE) / 0.08))
            alpha = 1.0 - clamp01((u - 0.16) / 0.12)
            if head <= 0.0 or alpha <= 0.0:
                continue
            for k in range(3):
                off = (k - 1) * 9.0
                gash(frame, way * (-23 + off), CHEST - 23 + abs(off) * 0.4, way * (17 + off), CHEST + 23 - abs(off) * 0.4, 7.5, -8.0 * way, head, clamp01((u - 0.08) / 0.2) ** 2, alpha)
            pop(frame, 0, CHEST, u, 11, 24.0, 0.09)

    @staticmethod
    def particles():
        return join(spray(2111, 12, 0, 52, (40, 120), (-50, 110), 0.07, side=30), spray(2112, 12, 0, 52, (40, 120), (-50, 110), 0.2, side=-30))


# ---------------------------------------------------------------------------
# I raggi (Susinferno): accesi per mezzo secondo, dal mostro fino al petto
# ---------------------------------------------------------------------------

class BaseBeam(Base):
    """Arriva, resta acceso e si spegne assottigliandosi. Il boss lo sente a scatti."""

    SECONDS = 0.7
    BITE = 0.08
    BEATS = (0.14, 0.28, 0.42)
    FROM, TO = -68.0, 12.0

    def lit(self, frame):
        """Fin dove e' arrivato, e quanto e' largo adesso (0-1)."""
        head = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
        return (frame.px >= self.FROM) & (frame.px <= head), 1.0 - clamp01((self.t - self.SECONDS + 0.14) / 0.12)

    def tail(self, frame):
        """La coda si affila: il raggio arriva dalla squadra, non comincia a mezz'aria con un taglio."""
        return np.clip((frame.px - self.FROM) / 46.0, 0.0, 1.0) ** 0.6

    def tip(self, frame):
        for late in (0.0,) + self.BEATS:
            pop(frame, self.TO, CHEST, self.after(late), 12 if late == 0.0 else 8, 24.0, 0.11)

    @classmethod
    def particles(cls):
        return join(*[spray(2120 + n, 7, cls.TO, 52, (40, 120), (-40, 110), cls.BITE + late, side=-20) for n, late in enumerate((0.0,) + cls.BEATS)])


class RayHit(BaseBeam):
    """Furetto: una lama di fuoco continua, coi bordi che ribollono."""

    PREVIEW = "fire"
    WIDE = 9.0

    def draw(self, frame):
        inside, left = self.lit(frame)
        along = frame.px / 13.0 - self.t * 26.0
        half = (self.WIDE + 1.5 * np.sin(along * 2.0) + np.sin(along * 3.3 + 1.0)) * left * self.tail(frame)
        for share, step in ((1.0, 2), (0.76, 4), (0.5, 6), (0.24, 7)):
            frame.fill(inside & (np.abs(frame.py - CHEST) <= half * share), step)
        frame.glow(self.TO, CHEST, 26.0, 0.4 * left)
        self.tip(frame)


class JetHit(RayHit):
    """Medusa: un getto d'acqua spesso, con la schiuma dove batte."""

    PREVIEW = "water"
    WIDE = 11.0

    def draw(self, frame):
        super().draw(frame)
        inside, left = self.lit(frame)
        for k in range(3):
            swirl = CHEST + 7.0 * self.tail(frame) * np.sin(frame.px / 9.0 - self.t * 30.0 + k * 2.1)
            frame.fill(inside & (np.abs(frame.py - swirl) <= 0.9 * left), 7)
        for k in range(6):
            a = k * 1.05 + self.t * 9.0
            frame.disc(self.TO + 6 + math.cos(a) * 7, CHEST + math.sin(a) * 13, (3.5 + math.sin(self.t * 40.0 + k)) * left, 6 if k % 2 else 7)


class GaleHit(BaseBeam):
    """Colibri': un filo di vento teso, con gli anelli che ci corrono sopra."""

    PREVIEW = "water"

    def draw(self, frame):
        inside, left = self.lit(frame)
        for half, step in ((3.4, 3), (2.0, 5), (0.9, 7)):
            frame.fill(inside & (np.abs(frame.py - CHEST) <= half * left * self.tail(frame)), step)
        for k in range(5):
            x = self.FROM + ((k * 20.0 + self.t * 190.0) % (self.TO - self.FROM))
            dist = np.hypot((frame.px - x) / 0.42, frame.py - CHEST)
            frame.fill(inside & (np.abs(dist - 9.0 * clamp01((x - self.FROM) / 46.0)) <= 1.3 * left), 5)
        self.tip(frame)


class CrestHit(BaseBeam):
    """Talpa: una cresta di pietra si alza dal terreno fino al boss e resta in piedi."""

    PREVIEW = "earth"

    def draw(self, frame):
        left = 1.0 - clamp01((self.t - self.SECONDS + 0.2) / 0.18) ** 2
        for k in range(8):
            x = -62.0 + k * 9.5
            grown = ease_out(clamp01((self.t - k * 0.009) / 0.06))
            high = (17.0 + k * 5.0 + 3.0 * math.sin(self.t * 34.0 + k * 1.9)) * grown * left
            crag(frame, x, 6 + (k % 2) * 2, high, 15.0 + k * 0.7, 5.0)
        self.tip(frame)

    @classmethod
    def particles(cls):
        return join(*[spray(2140 + n, 8, 4, 10, (30, 100), (60, 170), cls.BITE + late, kind=GRIT, steps=(3, 4, 5), size=(1, 2)) for n, late in enumerate((0.0,) + cls.BEATS)])


class TendrilHit(BaseBeam):
    """Lumaca: due tralci intrecciati, coperti di spine, che si avvitano verso il boss."""

    PREVIEW = "nature"

    def draw(self, frame):
        inside, left = self.lit(frame)
        turn = frame.px / 10.0 - self.t * 20.0
        for shift, dark, light in ((math.pi, 1, 3), (0.0, 3, 5)):
            far = np.abs(frame.py - CHEST - 6.0 * left * self.tail(frame) * np.sin(turn + shift)) / np.maximum(self.tail(frame), 0.05)
            frame.fill(inside & (far <= 4.0 * left), dark)
            frame.fill(inside & (far <= 2.4 * left), light)
            frame.fill(inside & (far <= 0.8 * left), light + 1)
        for k in range(9):
            x = self.FROM + ((k * 11.0 + self.t * 200.0) % (self.TO - self.FROM))
            way = 1.0 if k % 2 else -1.0
            grown = left * clamp01((x - self.FROM) / 46.0)
            if self.t > self.BITE and grown > 0.1:
                frame.tri(x - 3, CHEST + way * 6 * grown, x + 3, CHEST + way * 6 * grown, x + 3, CHEST + way * (6 + 9 * grown), 7)
        self.tip(frame)


class ArcHit(BaseBeam):
    """Lemure: un arco elettrico acceso, che cambia forma di continuo."""

    PREVIEW = "water"

    def draw(self, frame):
        _inside, left = self.lit(frame)
        shape = int(self.t * 24.0)
        head = self.FROM + (self.TO - self.FROM) * clamp01(self.t / self.BITE)
        if head > self.FROM + 6.0:
            for n, thick in ((0, 3.2), (1, 1.6)):
                lightning(frame, 80 + shape * 3 + n, self.FROM, CHEST, head, CHEST, 8.0 + n * 5.0, 9, thick * left)
        if self.t > self.BITE:
            for k in range(3):
                a = k * 2.1 + shape * 1.3
                lightning(frame, 90 + shape * 5 + k, self.TO, CHEST, self.TO + math.cos(a) * 20, CHEST + math.sin(a) * 20, 4.0, 3, 1.2 * left)
        frame.glow(self.TO, CHEST, 28.0, 0.45 * left)
        self.tip(frame)


class ChewHit(BaseBeam):
    """Tartaruga: la mascella non molla: mastica quattro volte di fila."""

    PREVIEW = "plain"

    def draw(self, frame):
        chew = 1.0
        for late in (0.0,) + self.BEATS:
            chew = min(chew, clamp01(abs(self.after(late)) / 0.07))
        jaws(frame, 1.5 * math.sin(self.t * 70.0), CHEST, 31.0 * ease_out(self.t / 0.06), 12.0, 13.0 * chew, self.shown())
        self.tip(frame)


class FrenzyHit(BaseBeam):
    """Tasso: artigliate a mezzaluna che gli corrono addosso una dietro l'altra."""

    PREVIEW = "plain"

    def draw(self, frame):
        inside, left = self.lit(frame)
        high = np.abs(frame.py - CHEST) / 22.0
        for k in range(9):
            back = self.FROM + k * 17.0 + (self.t * 210.0) % 17.0 - 11.0 * high ** 2 - frame.px
            # Le prime sono piccole: crescono correndo verso il boss.
            size = 0.25 + 0.75 * clamp01((k * 17.0 + (self.t * 210.0) % 17.0) / 60.0)
            tall = np.abs(frame.py - CHEST) / (22.0 * size)
            thin = np.clip(1.0 - tall ** 2, 0.0, 1.0) * size
            there = inside & (tall <= 1.0) & (back >= 0.0)
            for wide, step in ((8.0, 1), (5.0, 3), (3.2, 5), (1.4, 7)):
                frame.fill(there & (back <= wide * thin * left), step)
        self.tip(frame)


# mostro: (foglio, disegno, come reagisce il boss), (foglio, disegno) del raggio
BASE_HITS = {
    "furetto_mascherato": (("base_stab_hit", StabHit, "PUSH"), ("base_ray_hit", RayHit)),
    "medusa_ciclope": (("base_splash_hit", SplashHit, "SQUEEZE"), ("base_jet_hit", JetHit)),
    "colibri_vortice": (("base_needles_hit", NeedlesHit, "PUSH"), ("base_gale_hit", GaleHit)),
    "talpa_geode": (("base_spike_hit", SpikeHit, "TRIP"), ("base_crest_hit", CrestHit)),
    "lumaca_felce": (("base_lash_hit", LashHit, "TWIST"), ("base_tendril_hit", TendrilHit)),
    "lemure": (("base_zap_hit", ZapHit, "SHOCK"), ("base_arc_hit", ArcHit)),
    "tartaruga_cyborg": (("base_bite_hit", BiteHit, "PULL"), ("base_chew_hit", ChewHit)),
    "tasso_occhi": (("base_claws_hit", ClawsHit, "TWIST"), ("base_frenzy_hit", FrenzyHit)),
}


def base_sheets():
    """Come li vuole vfx_duel.tables: nome -> (foglio, disegno, reazione)."""
    out = {}
    for monster, (hit, beam) in BASE_HITS.items():
        out[monster] = hit
        out[monster + " (raggio)"] = (*beam, "SHOCK")
    return out
