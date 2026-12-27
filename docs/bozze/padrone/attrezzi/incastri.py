"""Un pezzo che spunta attraverso un altro. Un punto della pelle ha torto se è all'aperto ma, andando verso
l'interno del collo, incontra la stoffa che dovrebbe stargli sopra. Poi: la maschera e i lacci dentro la bestia."""
import sys
from testa import *
bad_all = 0
for n, fn in (("calma", calma), ("aperta", aperta)):
    hd, f, d = fn(); v = mesh(hd, LO, HI, .012)[0]; o, M, _ = d.frame; ops, bl = d.done(); q = (v - o) @ M; r = np.hypot(q[:, 0], q[:, 2]); muso = (v - hd.frame[0]) @ hd.frame[1] / hd.frame[2]; k = (muso[:, 2] < -.12) & (np.abs(q[:, 1]) < .45) & (r < .8) & (r > .05); p = v[k]; inn = -np.c_[q[k][:, 0], 0 * r[k], q[k][:, 2]] / r[k][:, None] @ M.T; free = many(p, ops, bl, 0, 2)[0] > .004; hit = np.zeros(len(p), bool)
    for s in np.arange(.01, .30, .012): hit |= many(p + inn * s, ops, bl, 0, 2)[1][:, 0] < -.004
    bad = free & hit; mv = mesh(f, LO, HI, .012)[0]; ho, hb = hd.done(); a = many(mv, ho, hb, 0, 5)[0]; mt = many(mv, *f.done(), 0, 4)[1].argmin(1); st = many(mv, ops, bl, 0, 2)[0]
    R = [("collo che spunta dalla sciarpa", int(bad.sum())), ("maschera dentro la bestia", int(((a < -.004) & (mt == 0)).sum())), ("lacci dentro la testa", int(((a < -.012) & (mt == 1)).sum())), ("maschera dentro la stoffa", int(((st < -.006) & (mt == 0)).sum()))]; bad_all += sum(x for _, x in R); print(n, R, "peggio", round(float(-min(a[mt == 0].min(), 0)), 3), p[bad][:2].round(2).tolist(), mv[(a < -.004) & (mt == 0)].mean(0).round(2) if R[1][1] else "")
print("ok" if not bad_all else "[NO]", bad_all)
