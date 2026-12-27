"""Tarassaleone: il ruggito e' tutto quello che fa. Il corpo sta piantato come una quercia e quello che si muove e' l'aria: il petto
si riempie, la testa va indietro, e quando la bocca si apre la criniera parte prima di lui. Cammina pesante, senza guardare
dove mette le zampe, col vento che gli va dietro."""

import numpy as np

from rig_four import TAU, book, gait, rise
from rig_lion_seed import mane
from rig_moves import wave

SHUT = -34.0      # quanto gira la mascella per chiudersi (nel disegno e' spalancata)


def mouth(text):
    """La bocca: 0 = chiusa, 1 = come nel disegno (si parte e si finisce socchiusi, 0.3)."""
    at0 = "0:-14 " if not text.startswith("0:") else ""
    return at0 + " ".join(f"{w.split(':')[0]}:{SHUT * (1 - float(w.split(':')[1])):.3g}" for w in text.split())


def blow(made, folded=("cade", "stanco", "teme")):
    """Il vento non smette mai: un'onda corre lungo le scie, dalla criniera alla coda. Quando ruggisce si allungano; a terra calano."""
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = len(t["body.x"])
        u = np.linspace(0, 1, n)
        times = max(int(round(s * 1.5)), 1)
        size = {"corre": 0.10, "galoppa": 0.18, "cammina": 0.04, "stanco": -0.35, "teme": -0.4}.get(title, 0.0)
        if title in ("soffia", "chiama"):
            size = np.interp(u, [0, 0.27, 0.36, 0.65, 1], [0, -0.2, 0.32, 0.22, 0])
        elif title == "trionfa":
            size = np.interp(u, [0, 0.2, 0.32, 0.6, 1], [0, -0.15, 0.3, 0.2, 0.08])
        elif title == "cade":
            size = np.interp(u, [0, 0.1, 0.8, 1], [0, 0.1, -0.6, -0.6])
        elif title == "si_rialza":
            size = np.interp(u, [0, 0.5, 0.75, 1], [-0.6, -0.4, 0.15, 0])
        calm = 0.5 if title in folded else 1.0
        for bone, much, late in (("wa", 5.0, 0.1), ("wb1", 4.0, 0.0), ("wb2", 9.0, 0.22), ("wc1", 2.5, 0.0), ("wc2", 6.0, 0.18), ("wc3", 10.0, 0.36), ("wl", 5.0, 0.4)):
            t[f"{bone}.giro"] = calm * much * np.sin(TAU * (times * u - late))
            t[f"{bone}.largo"] = size + 0.05 * calm * np.sin(TAU * (times * u - late - 0.2))
            t[f"{bone}.lungo"] = np.minimum(1.1 * size, 0.0) * np.ones(n)
    return made


def clips(r):
    d = r.down
    made, do = book(r)
    breath = lambda much, times: dict(puff_lungo=wave(much, 0.0, times), puff_largo=wave(0.8 * much, 0.1, times), puff_giro=wave(1.6, 0.3, times, 0.0))
    # Fermo: il petto e' un mantice. Un ringhio gli sale in gola, trema il collare, e lo ringoia.
    do("fermo", 4.6, loop=True, y=wave(1.6, 0.0, 1), body_lungo=wave(0.012, 0.0, 1), head="0:0 1.4:-3 2.4:0 2.7:6 3.5:6 4.0:0", nod="2.4:0 2.7:3 3.5:3 4.0:0", jaw=mouth("0:.3 2.5:.3 2.75:.55 3.4:.6 3.7:.12 4.2:.3"), ruff=lambda p: 3.0 * np.sin(TAU * p) + 3.0 * np.sin(TAU * 40 * p) * ((p > 0.58) & (p < 0.76)), tail=wave(14.0, 0.0, 1, 2.0), tail2=wave(16.0, 0.3, 1), **breath(0.02, 2))
    # Cammina: il peso va tutto da una spalla all'altra e la testa dondola bassa, come i leoni grossi.
    made["cammina"] = gait(r, 1.05, (0.0, 0.5, 0.78, 0.28), 0.68, 36.0, 12.0, curl=(14.0, 12.0), y=lambda p: -1.0 + 2.6 * np.sin(TAU * 2 * (p - 0.05)), dive=wave(2.4, 0.0, 1), head=wave(4.0, 0.2, 2, 5.0), nod=wave(2.5, 0.25, 2, 2.0), jaw=lambda p: SHUT * (0.68 - 0.1 * np.sin(TAU * 2 * p)), ruff=wave(5.0, 0.4, 2), tail=wave(16.0, 0.2, 1, 4.0), tail2=wave(14.0, 0.45, 1), puff_lungo=wave(0.02, 0.3, 2), puff_giro=wave(3.0, 0.45, 2, -3.0))
    # Corre: una carica, muso basso, a bocca aperta; ogni volta che le zampe davanti toccano, si sente.
    made["corre"] = gait(r, 0.52, (0.5, 0.58, 0.0, 0.08), 0.38, 52.0, 16.0, curl=(28.0, 24.0), y=lambda p: 1.0 + 6.0 * np.sin(TAU * (p - 0.2)), dive=lambda p: 2.0 + 7.0 * np.sin(TAU * (p - 0.42)), head=lambda p: 4.0 - 6.0 * np.sin(TAU * (p - 0.36)), reach=5.0, jaw=lambda p: SHUT * (0.45 - 0.35 * np.sin(TAU * (p - 0.3))), ruff=wave(10.0, 0.7, 1, 4.0), tail=wave(10.0, 0.2, 1, 24.0), tail2=wave(12.0, 0.45, 1), puff_lungo=wave(0.05, 0.6, 1, 0.02), puff_giro=wave(5.0, 0.7, 1, -14.0))
    made["galoppa"] = gait(r, 0.33, (0.48, 0.56, 0.0, 0.08), 0.28, 70.0, 18.0, curl=(32.0, 28.0), lift=lambda p: 4.0, y=lambda p: 3.0 + 7.0 * np.sin(TAU * (p - 0.2)), dive=lambda p: 1.0 + 8.0 * np.sin(TAU * (p - 0.44)), head=lambda p: 2.0 - 7.0 * np.sin(TAU * (p - 0.38)), reach=4.0, jaw=lambda p: SHUT * (0.35 - 0.3 * np.sin(TAU * (p - 0.3))), ruff=wave(8.0, 0.7, 1, 8.0), tail=wave(8.0, 0.2, 1, 30.0), tail2=wave(9.0, 0.45, 1), puff_lungo=wave(0.05, 0.6, 1, 0.06), puff_giro=wave(4.0, 0.7, 1, -22.0))
    # Azzanna e non molla: affonda i denti di foglia, scuote due volte la testa, strappa via.
    do("morde", x=".3:-11 .38:-12 .46:15 .74:13 .84:4 1.05:0", dive=".3:5 .38:6 .46:9 .72:8 .84:-1 .95:0", y=".3:-6 .46:-3 .74:-5 .95:0", head=".3:-9 .4:-13 .46:9 .54:-3 .6:13 .67:-3 .74:12 .84:-14 1.0:0", reach=".3:-4 .46:5 .74:4 .86:-3 1.0:0", jaw=mouth("0:.3 .2:.8 .4:1.15 .46:0 .76:0 .86:.7 1.05:.3"), ruff=".3:-12 .48:18 .56:-12 .62:14 .69:-12 .78:12 .88:-14 1.0:0", fn_x=".4:0 .46:8 .76:8 .9:0", fn_y=".4:0 .43:7 .46:0 .78:0 .84:6 .9:0", tail=".3:30 .46:-16 .6:14 .74:-14 .86:28 1.05:0", tail2=".34:20 .5:-20 .64:18 .78:-18 1.0:0", **mane(".3:.05 .47:-.12 .56:.05 .63:-.06 .7:.05 .86:.1 1.0:0", ".3:8 .47:-18 .55:14 .62:-14 .69:14 .78:-10 .88:18 1.05:0"))
    # Piomba: non salta alto, si butta. Le due zampe davanti insieme, e il ruggito mentre tocca.
    do("piomba", y=".22:-9 .3:-8 .42:4 .56:3 .68:-15 .76:-8 .84:-12 1.2:0", rear=".12:0 .3:7 .42:17 .56:10 .66:0", dive=".6:0 .68:9 .9:7 1.18:0", x=".22:-9 .3:-8 .44:5 .68:11 1.0:9 1.35:0", head=".22:6 .42:-8 .56:-10 .69:-3 .8:-8 .98:-6 1.25:0", reach=".56:0 .7:8 .98:6 1.2:0", jaw=mouth("0:.3 .3:.1 .55:.5 .68:1.15 1.0:1.1 1.2:.3"), front=".3:0 .36:1 .6:1 .67:0", back=".3:0 .38:1 .58:1 .66:0", fn_x=f".3:0 .46:26 .6:22 .68:{0.8 * r.splay[0]} .98:{0.8 * r.splay[0]} 1.18:0", ff_x=f".3:0 .46:20 .6:18 .68:{0.8 * r.splay[1]} .98:{0.8 * r.splay[1]} 1.18:0", fn_g=".3:0 .46:-34 .6:-20 .68:0", ff_g=".3:0 .46:-28 .6:-16 .68:0", hn_g=".3:0 .42:28 .6:8 .67:0", hf_g=".3:0 .42:24 .6:8 .67:0", ruff=".42:12 .6:-6 .7:24 .8:-8 .9:12 1.1:0", tail=".26:-12 .44:30 .6:20 .72:-20 .9:14 1.25:0", tail2=".48:20 .74:-22 .95:14 1.25:0", **mane(".28:-.06 .44:-.1 .6:.04 .68:-.14 .76:.2 .98:.14 1.2:0", ".28:8 .44:-22 .6:-10 .69:20 .8:-14 .98:-10 1.2:0"))
    # Il ruggito: si riempie fino a tremare, e la criniera gli parte dalla testa. Le zampe scavano la terra per non andare indietro.
    do("soffia", x=".3:-10 .345:3 .4:-3 .62:-7 .95:0", rear=".3:7 .35:0", dive=".33:0 .37:7 .62:6 .85:0", y=".3:4 .36:-8 .62:-7 .9:0", body_lungo=".3:.05 .33:.055 .38:-.03 .62:-.02 .8:0", head=".12:6 .3:-16 .35:-2 .4:-7 .46:-3 .52:-7 .58:-3 .64:-6 .9:0", reach=".3:-6 .35:4 .62:3 .88:0", jaw=mouth("0:.3 .14:0 .3:0 .345:1.2 .62:1.12 .8:.3"), front=".34:0 .38:.6 .62:.9 .82:0", ruff=".3:-16 .36:22 .42:4 .48:18 .54:4 .6:16 .75:-6 .95:0", tail=".3:34 .36:-22 .6:-16 .82:14 1.05:0", tail2=".3:20 .38:-26 .5:-10 .6:-22 .85:12 1.05:0", **mane(".12:-.05 .3:.13 .33:.15 .39:-.4 .6:-.38 .7:-.18 .76:-.23 .9:.05 1.05:0", ".3:12 .36:-26 .6:-20 .8:4 1.0:0"))
    # Posa: preme il muso a terra e ringhia dentro le radici.
    do("posa", dive=".3:10 .64:10 .95:0", y=".3:-7 .64:-7 .95:0", x=".34:4 .64:4 .95:0", head=".3:6 .36:11 .64:10 .95:0", nod=".34:8 .64:8 .92:0", jaw=mouth("0:.3 .3:.1 .36:.7 .62:.75 .8:.3"), fn_x=".3:11 .66:11 .92:0", ff_x=".3:8 .66:8 .92:0", ruff=".34:16 .4:6 .46:16 .52:6 .58:15 .8:0", tail=".3:26 .64:18 .95:0", tail2=".34:16 .64:-10 .95:0", **mane(".34:-.06 .42:.05 .5:-.03 .58:.05 .8:0", ".34:10 .6:6 .9:0"))
    # Chiama: un ruggito lungo, al cielo, che gonfia la criniera invece di perderla. Lo sentono tutti.
    do("chiama", rear=".1:0 .3:9 .84:9 1.04:0", y=".12:-7 .3:4 .84:4 1.06:-5 1.2:0", x=".12:-3 .3:0 .84:-2 1.1:0", head=".12:14 .28:-20 .4:-24 .5:-20 .6:-24 .7:-20 .84:-22 1.06:6 1.22:0", reach=".12:-5 .3:7 .84:6 1.06:0", jaw=mouth("0:.3 .12:0 .24:.1 .3:1.2 .84:1.12 1.0:.3"), front=".1:0 .22:.25 .84:.25 1.0:0", ruff=".12:12 .3:-20 .44:-12 .56:-20 .7:-12 .84:-18 1.06:14 1.22:0", tail=".12:-12 .3:32 .56:18 .84:32 1.08:0", tail2=".14:-10 .32:22 .58:-8 .84:20 1.1:0", **mane(".12:-.1 .32:.2 .42:.13 .52:.21 .62:.14 .72:.21 .84:.16 1.05:-.05 1.2:0", ".12:8 .3:-10 .84:-8 1.06:10 1.22:0"))
    # Incita: tre ruggiti corti, uno per ciascuno, con una zampata a terra ogni volta.
    stamp = lambda *hits: "0:0 " + " ".join(f"{t - 0.13:.2f}:0 {t - 0.06:.2f}:20 {t:.2f}:0" for t in hits)
    do("incita", y=".2:-3 .55:2 .66:-5 .78:1 .9:-5 1.02:1 1.14:-5 1.35:0", head=".2:7 .55:-10 .66:3 .78:-9 .9:3 1.02:-9 1.14:3 1.35:0", reach=".5:-4 .66:7 .78:-2 .9:7 1.02:-2 1.14:7 1.35:0", jaw=mouth("0:.3 .5:0 .64:1.1 .74:.2 .88:1.1 .98:.2 1.12:1.15 1.3:.3"), fn_y=stamp(0.66, 1.14), ff_y=stamp(0.9), fn_g=".5:0 .6:-20 .66:0 1.0:0 1.08:-20 1.14:0", ff_g=".74:0 .84:-16 .9:0", ruff=".55:-12 .68:16 .79:-12 .92:16 1.03:-12 1.16:16 1.35:0", tail=".4:20 .66:-10 .78:20 .9:-10 1.02:20 1.16:-10 1.4:0", tail2=".7:-14 .82:16 .94:-14 1.06:16 1.2:-12 1.4:0", **mane(".54:.08 .66:-.1 .77:.08 .9:-.1 1.01:.08 1.14:-.12 1.32:0", ".55:4 .68:-12 .78:4 .92:-12 1.02:4 1.16:-12 1.35:0"))
    # Colpito: non arretra quasi. Gira la testa col colpo, la riporta avanti piano, e mostra i denti.
    do("colpito", 0.9, x=".07:-6 .3:-4 .55:2 .8:0", y=".08:-5 .3:-4 .55:-2 .8:0", rear=".07:3 .2:0", head=".06:-20 .2:-14 .34:-10 .5:8 .7:7 .86:0", nod=".5:4 .7:4 .85:0", jaw=mouth("0:.3 .06:1.1 .22:.2 .38:.1 .52:.75 .72:.7 .88:.3"), ruff=".07:-24 .2:10 .34:-4 .5:14 .7:6 .88:0", tail=".07:22 .24:-6 .5:24 .62:-10 .74:18 .88:0", tail2=".1:18 .3:-10 .54:20 .66:-16 .88:0", **mane(".06:.05 .12:-.2 .34:-.12 .5:.1 .7:.07 .88:0", ".07:-26 .22:12 .36:-2 .52:-6 .75:0"))
    # Schiva: abbassa la testa sotto il colpo e gliela fa passare sopra la criniera. Le zampe restano dove sono.
    do("schiva", dive=".12:9 .32:9 .47:0", y=".12:-12 .32:-11 .47:0", head=".1:9 .32:8 .47:0", nod=".12:9 .32:9 .46:0", reach=".12:-3 .32:-3 .46:0", jaw=mouth("0:.3 .1:0 .32:0 .5:.3"), ruff=".12:14 .22:-6 .34:8 .5:0", tail=".12:28 .32:20 .52:0", tail2=".14:18 .34:-12 .54:0", **mane(".1:-.12 .16:-.28 .32:-.2 .42:.06 .54:0", ".1:14 .17:-24 .32:-12 .46:6 .54:0"))
    do("balza", y="0:-10 .12:3 .3:4 .42:-10 .5:-5 .6:-7", rear="0:0 .12:13 .28:0 .4:0", dive=".3:0 .42:6 .56:0", head="0:7 .14:-7 .32:-3 .43:8 .56:-2 .66:0", jaw=mouth("0:.1 .14:.5 .36:.4 .43:.05 .6:.3"), front="0:0 .06:1 .35:1 .42:0", back="0:0 .08:1 .36:1 .42:0", fn_g="0:0 .15:-26 .4:0", ff_g="0:0 .15:-20 .4:0", hn_g="0:0 .14:30 .38:0", hf_g="0:0 .14:26 .38:0", ruff="0:4 .14:-10 .44:20 .54:-6 .66:0", tail="0:0 .16:24 .44:-14 .62:0", tail2="0:0 .2:18 .47:-18 .66:0", **mane("0:-.04 .13:-.08 .3:.06 .44:-.14 .54:.05 .66:0", "0:4 .13:-18 .32:-4 .44:16 .56:-4 .68:0"))
    # Cade a pezzi come un re: un ginocchio, poi l'altro; prova a ruggire ancora, non esce niente; e giu'.
    do("cade", y=f".1:0 .24:-9 .35:-12 .5:-11 .66:{-d} .72:{-d + 3} .78:{-d} 1.0:{-d}", kneel=".1:0 .24:9 .5:8 .66:0", x=".07:-5 .24:2 1.0:3", head=".07:-14 .24:8 .36:4 .48:-15 .56:-13 .74:12 .82:9 .9:12 1.0:12", nod=".56:0 .76:9 1.0:9", jaw=mouth("0:.3 .07:1 .26:.2 .48:.95 .56:.8 .76:.05 1.0:.15"), fn_x=f".1:0 .24:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".18:0 .35:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f".52:0 .66:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".52:0 .66:{r.splay[3]} 1.0:{r.splay[3]}", ruff=".07:-18 .26:16 .48:-10 .77:22 .88:8 1.0:12", tail=".08:26 .3:-8 .5:12 .74:-24 1.0:-24", tail2=".1:18 .34:-14 .52:8 .8:-10 1.0:-6", **mane(".08:-.1 .26:-.02 .48:.1 .6:.04 .78:-.24 .86:-.17 1.0:-.2", ".08:-16 .26:12 .48:-8 .78:14 1.0:9"))
    made["si_rialza"] = rise(r, made["cade"], 1.35, (0.24, 0.66), dive=".2:0 .44:10 .62:9 .84:0", y=".44:-4 .62:-5 .86:3 .96:-3 1.1:0", head=".3:3 .56:4 .82:-12 .96:-14 1.1:0", jaw=".5:0 .76:4 .88:18 1.04:16 1.2:0", ruff=".5:8 .82:-12 .94:14 1.02:4 1.2:0", tail=".44:18 .7:10 .92:26 1.2:0", tail2=".5:14 .76:-10 .96:16 1.2:0", puff_lungo=".5:0 .76:.1 .9:.32 1.04:.22 1.25:0", puff_largo=".5:0 .76:.08 .9:.26 1.04:.18 1.25:0")
    # Stanco ansima a bocca aperta; impaurito (gli costa) arretra ringhiando; pronto gratta la terra come un toro.
    do("stanco", 1.8, loop=True, y=wave(2.6, 0.0, 2, -8.0), body_lungo=wave(0.018, 0.0, 2), head=wave(2.5, 0.1, 2, 9.0), nod=6.0, jaw=lambda p: SHUT * (0.42 - 0.16 * np.sin(TAU * 2 * p)), ruff=wave(5.0, 0.2, 2, 8.0), tail=-18.0, tail2=wave(4.0, 0.0, 1, -8.0), fn_x=6.0, ff_x=4.0, puff_giro=wave(2.0, 0.2, 2, 7.0), puff_lungo=wave(0.03, 0.1, 2, -0.14), puff_largo=wave(0.02, 0.1, 2, -0.1))
    do("teme", 1.3, loop=True, x=lambda p: -8.0 + 0.6 * np.sin(TAU * 13 * p), y=-9.0, rear=2.0, head=lambda p: 7.0 + 0.8 * np.sin(TAU * 13 * p), nod=5.0, reach=-7.0, jaw=lambda p: SHUT * (0.55 - 0.05 * np.sin(TAU * 13 * p)), ruff=lambda p: 12.0 + 3.0 * np.sin(TAU * 13 * p), tail=-26.0, tail2=wave(12.0, 0.0, 2, -8.0), hn_x=-6.0, hf_x=-5.0, puff_giro=-8.0, puff_lungo=-0.12, puff_largo=-0.12)
    do("pronto", 1.4, loop=True, x=wave(1.5, 0.0, 1, -2.0), y=-6.0, dive=wave(1.0, 0.0, 1, 6.0), head=wave(2.0, 0.2, 1, 5.0), nod=4.0, jaw=lambda p: SHUT * (0.32 - 0.06 * np.sin(TAU * 12 * p)), fn_x="0:0 .1:12 .3:10 .62:-14 .8:0", fn_y="0:0 .1:12 .26:2 .3:0 .62:0 .7:8 .8:0", fn_g="0:0 .1:-16 .3:0 .62:14 .72:18 .8:0", ruff=wave(6.0, 0.2, 2, 4.0), tail=wave(24.0, 0.0, 2, 10.0), tail2=wave(20.0, 0.25, 2), puff_giro=wave(2.0, 0.2, 2, -6.0), puff_lungo=wave(0.03, 0.0, 2, 0.09), puff_largo=wave(0.02, 0.0, 2, 0.07))
    # Contento: uno sbuffo, il petto fuori. Vinto: il ruggito piu' lungo che ha, fermo come una statua.
    do("esulta", y=".1:-4 .24:4 .46:3 .58:-2", puff_giro=".1:6 .24:-8 .46:-4 .6:0", head=".1:8 .24:-14 .34:-11 .46:-14 .6:0", jaw=mouth("0:.3 .1:0 .22:1.05 .46:1 .6:.3"), body_lungo=".24:.03 .46:.02 .6:0", front=".14:0 .24:.4 .44:.4 .54:0", ruff=".12:10 .25:-16 .36:-6 .47:-14 .6:0", tail=".24:28 .36:8 .48:24 .62:0", tail2=".26:18 .4:-14 .5:16 .62:0", puff_lungo=".1:-.06 .26:.16 .46:.12 .6:0", puff_largo=".1:-.05 .26:.13 .46:.1 .6:0")
    do("trionfa", x=".18:-7 .34:4 .7:2 .9:0", rear=".18:3 .32:8 .76:8 .9:0", y=".18:-7 .32:4 .76:4 .9:-4 1.02:0", fn_x=".18:0 .3:12 .78:12 .92:4 1.0:0", fn_y=".18:0 .26:26 .33:0 .78:0 .88:8 .98:0", fn_g=".18:0 .26:-24 .33:0", front=".32:0 .36:.2 .76:.2 .86:0", head=".18:15 .32:-18 .42:-23 .52:-18 .62:-23 .74:-19 .92:6 1.05:-3", reach=".18:-6 .32:8 .76:7 .92:0", jaw=mouth("0:.3 .16:0 .26:.1 .32:1.2 .76:1.12 .9:.1 1.05:.3"), body_lungo=".18:.04 .34:-.01 .8:0", ruff=".18:14 .33:-22 .45:-10 .56:-20 .68:-10 .78:-18 .94:16 1.06:4", tail=".18:-14 .34:34 .56:16 .76:32 .96:4 1.05:12", tail2=".2:-12 .36:22 .58:-12 .78:20 1.0:0", **mane(".18:.1 .34:-.24 .5:-.1 .66:.14 .78:.2 .93:-.05 1.05:.04", ".18:12 .34:-24 .6:-12 .78:-8 .94:12 1.05:0"))
    do("sussulta", x=".06:-5 .3:-3 .5:0", y=".06:3 .16:-6 .36:0", head=".06:-12 .2:7 .4:0", jaw=mouth("0:.3 .06:.05 .2:.9 .36:.8 .52:.3"), ruff=".06:-22 .2:14 .4:0", tail=".06:30 .22:-14 .45:0", tail2=".08:20 .26:-16 .5:0", **mane(".05:.2 .16:.12 .32:.05 .5:0", ".06:-14 .2:6 .4:0"))
    return blow(made)
