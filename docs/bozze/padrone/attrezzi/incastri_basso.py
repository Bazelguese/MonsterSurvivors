"""Sul modello leggero, quello che si vede: niente della bestia deve bucare maschera, cappuccio, sciarpa.
Dal cuore della testa (o del collo) verso ogni punto della pelle: se prima si incontra una copertura piena, quel punto spunta."""
import sys
from basso import *
def load(n):
    a = np.fromfile("out/%s.bin" % n, "<f4").reshape(-1, 3).astype(float); m = len(a) // 2; f = np.fromfile("out/%s.tri" % n, "<i4").reshape(-1, 3); uv = np.fromfile("out/%s.uv" % n, "<f4").reshape(-1, 2); return a[:m], f, uv, np.asarray(Image.open("out/%s.png" % n))
def crossed(A, B, m, room=.985):
    v, f, uv, im = m; p, e1, e2 = v[f[:, 0]], v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]; out = np.zeros(len(A), bool)
    for i in range(len(A)):
        d = B[i] - A[i]; h = np.cross(d, e2); a = (e1 * h).sum(1); a = np.where(np.abs(a) < 1e-12, 1e-12, a); s = A[i] - p; u = (s * h).sum(1) / a; q = np.cross(s, e1); w = (q @ d) / a; t = (e2 * q).sum(1) / a; k = np.nonzero((u >= 0) & (w >= 0) & (u + w <= 1) & (t > 0) & (t < room))[0]
        n = 0
        for j in k:
            x = uv[f[j, 0]] * (1 - u[j] - w[j]) + uv[f[j, 1]] * u[j] + uv[f[j, 2]] * w[j]; px = im[min(int(x[1] * im.shape[0]), im.shape[0] - 1), min(int(x[0] * im.shape[1]), im.shape[1] - 1), 3]
            if not 220 < px < 240: n += 1
        out[i] = n > 1      # una sola = e' nello spessore, non spunta
    return out
hd = calma()[0]; at, R, sz = hd.frame; v, f, _, _ = load("calmab_bestia"); lui_, veste_ = load("calmab_lui"), load("calmab_veste"); P = np.concatenate([v, v[f].mean(1)]); L = (P - at) @ R / sz
head = (L[:, 2] > -.12) & (L[:, 1] > -.42); core = np.where(head[:, None], at + (np.c_[0 * L[:, 0], .02 + 0 * L[:, 0], np.clip(L[:, 2], -.1, .9)]) @ R.T * sz, 0); neck = curve([at + R @ V(0, -.05, -.02), V(0, at[1] - .14, -.26), V(0, -.36, -.30), V(0, -.74, -.35), V(0, -1.12, -.42)], 80); near = np.linalg.norm(P[:, None] - neck[None], axis=2).argmin(1); core = np.where(head[:, None], core, neck[near]); tot = 0
d = calma()[2]; ops, bl = d.done(); inside = many(P, ops, bl, 0, 3)[0] < -.012; front = head & (L[:, 2] > .25); print('muso affondato nella stoffa', int((inside & front).sum()), np.round(P[inside & front][:5], 2).tolist()); tot += int((inside & front).sum())
# il muso che esce dal buco della bocca e la gola davanti sono fatti per stare fuori: si guarda solo cio' che la stoffa deve coprire
wq = (P - O_) @ rot(-5, 0, ROLL) / K_; snout = head & (L[:, 2] > .28)
jaw = P[:, 2] > .05      # sta davanti alla stoffa, non ci passa: lo dice la riga sopra
for n, m in (("maschera", lui_), ("stoffa", veste_)):
    b = crossed(core, P, m) & ~(snout & (n == 'maschera')) & ~((jaw | (many(P, ops, bl, 0, 3)[0] < 0)) & (n == 'stoffa'))      # dentro la stoffa della sciarpa non si vede; tot += b.sum(); print("bestia che buca la", n, int(b.sum()), "" if not b.any() else np.unique(np.round(P[b], 1), axis=0)[:9].tolist(), "" if not b.any() else "per esempio (testa): " + str(np.round(L[b][:8], 2).tolist()))
print("ok" if not tot else "[NO]", int(tot))
