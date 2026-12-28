"""I tempi delle due animazioni, uguali per immagine e suono."""
import json, numpy as np
RATE = 60
def keys(t, *kv):
    """Valori a tappe, passaggi morbidi."""
    out = np.full_like(t, kv[0][1], dtype=float)
    for (a, x), (b, y) in zip(kv, kv[1:]): s = np.clip((t - a) / max(b - a, 1e-6), 0, 1); s = s * s * (3 - 2 * s); out = np.where(t >= a, x + (y - x) * s, out)
    return out
G_END = 43.0; t = np.arange(int(G_END * RATE) + 60) / RATE
speed = keys(t, (0, .62), (9.5, .62), (10.2, .30), (14.6, .30), (15.6, .62), (18.3, .62), (19.6, 4.2), (20.4, 4.2), (21.3, 1.0), (26.4, 1.0), (26.75, 0), (28.7, 0), (29.8, -4.6), (33.6, -4.6), (35.2, -.6), (36.0, .55), (38.6, .42), (40.4, 0), (50, 0))
spin = np.cumsum(speed) / RATE; spin += -spin[int(22.6 * RATE)]
if __name__ == "__main__":
    for i in range(8): print(i, round(float((np.degrees(2 * np.pi * i / 8 + spin[int(10.4 * RATE)]) + 180) % 360 - 180)), end=" | ")
    json.dump(dict(spin=[round(float(x), 5) for x in spin], speed=[round(float(x), 5) for x in speed]), open("times.json", "w"))
