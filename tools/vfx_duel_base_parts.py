"""Cio' che hanno in comune i disegni dell'attacco base nel duello (vfx_duel_base.py e
vfx_duel_base_eight.py): il colpo breve e il raggio.
"""

import numpy as np

from vfx_duel import CHEST, Hit, clamp01, join, pop, spray


class Base(Hit):
    """La base: breve, col lampo piccolo."""

    SECONDS = 0.5
    BITE = 0.1
    FADE = 0.18
    ROOTED = False  # esce da terra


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
