"""L'istrice delle saette: il temporale che cammina. Non ha fretta e non fa numeri: sta basso come un lupo, e la carica gli sale addosso
dalla coda alla testa, saetta dopo saetta, finche' non scoppia davanti al muso. La cresta e' un'onda: si corica quando prende la rincorsa e si
rompe in avanti quando colpisce. Quando e' stanco o sviene si vede dalla luce: le saette si spengono, piombo."""

import numpy as np

from rig_four import TAU, book, curve, follow, gait, layers, rise
from rig_moves import wave
from rig_quills import even, grounded, lines_of


def clips(r, recipe):
    made, do = book(r)
    names = recipe.NAMES
    crest = [s for s in recipe.SPINES if s.name not in ("q1", "q4")]      # q1 e q4 sono appese alle vicine: le seguono
    up = names[::-1]                                                       # la carica sale: dalla coda alla testa
    # Le figure della cresta: coricata sulla schiena, l'onda che si rompe in avanti, dritta come un parafulmine, afflosciata.
    def figure(*at):
        made = lines_of(crest, lambda s, k: at[crest.index(s)])
        made.update(q1=-0.42 * made["q2"], q4=0.0)
        return {n: made[n] for n in names}
    FLAT = figure(36, 30, 25, 21, 17, 15, 11, 7)
    WAVE = figure(142, 128, 116, 104, 94, 86, 68, 50)
    TALL = figure(101, 90, 84, 75, 69, 64, 50, 38)
    LIMP = figure(15, 20, 4, 5, 3, 0, -5, -8)
    LIMP["q1"] = 5.0

    def lit(kind, times):
        """times = {saetta: [(da, a), ...]}: quando si vede il suo disegno di ricambio (hot = accesa, cold = spenta)."""
        out = {}
        for n, spans in times.items():
            line = ["0:0"] if spans[0][0] > 0 else []
            for a, b in spans:
                line += ([f"{a:.3f}:0", f"{a + 0.004:.3f}:1"] if a > 0 else ["0:1"]) + [f"{b:.3f}:1", f"{b + 0.004:.3f}:0"]
            out[f"show_{kind}_{n}_lungo"] = " ".join(line)
        return out

    def charge(start, step=0.03, stay=0.06, order=None):
        """La carica che sale: ogni saetta si accende un attimo dopo quella prima."""
        return {n: (start + step * i, start + step * i + stay) for i, n in enumerate(order or up)}

    def lights(kind, *many):
        """Piu' cariche, o lampi {saetta: (da, a)}, nello stesso movimento."""
        times = {}
        for one in many:
            for n, span in one.items():
                times.setdefault(n, []).append(span)
        return lit(kind, {n: sorted(v) for n, v in times.items()})

    every = lambda a, b, which=names: {n: (a, b) for n in which}

    def pose(fig, how, lag=0.0, which=None):
        """how = quanto la cresta e' messe in quella figura; lag > 0: comincia la coda, il muso arriva dopo."""
        return follow({n: fig[n] for n in (which or up)}, how, lag)

    def crackle(force, turns):
        """Il fremito delle saette nei momenti che girano in tondo: ognuna col suo."""
        return {n: (lambda p, i=i: force * np.sin(TAU * (turns + i % 3) * p + 2.1 * i)) for i, n in enumerate(names)}

    def jolt(line, force=6.0):
        """Un colpetto di corrente: una si', una no, da parti opposte."""
        return {n: " ".join(f"{w.split(':')[0]}:{float(w.split(':')[1]) * force * (1 if i % 2 else -1):.2f}" for w in line.split()) for i, n in enumerate(names)}

    def shift(title, **feet):
        """Nel disegno due zampe stanno piu' avanti o piu' indietro delle altre: camminando si rimettono sotto."""
        for foot, much in feet.items():
            made[title]["tracks"][f"{foot}.x"] = made[title]["tracks"][f"{foot}.x"] + much

    # Fermo: il temporale lontano. Respira piano; una carica gli sale addosso e muore sulla punta davanti; lui gira le orecchie e aspetta il tuono; poi un'altra, piu' svelta.
    do("fermo", 6.0, loop=True, y=wave(1.1, 0.0, 2), chest_lungo=wave(0.016, 0.06, 2), head="0:0 .9:0 1.7:3 2.3:3 2.7:-4 3.9:-4 4.5:1 5.1:0 6:0", reach="0:0 1.7:3 2.4:3 2.8:-2 3.9:-2 4.6:0 6:0",
       **layers(crackle(0.5, 3), follow({n: 1.0 for n in up}, ".9:0 1.0:5 1.12:-2 1.3:0", 0.09), follow({n: 1.0 for n in up}, "4.2:0 4.27:-4 4.36:1.5 4.5:0", 0.05)), **lights("hot", charge(0.93, 0.09, 0.11), {"q1": (1.98, 2.05), "q2": (1.98, 2.05)}, charge(4.2, 0.05, 0.08), {"q7": (5.4, 5.47)}),
       lid="0:0 2.02:0 2.07:1 2.15:0 4.72:0 4.77:1 4.85:0 6:0", ear_near="0:0 2.3:0 2.45:-22 3.7:-22 3.9:0 6:0", ear_far="0:0 2.5:0 2.62:18 3.6:18 3.8:0 6:0", tail1=wave(4.0, 0.1, 1), tail2=wave(6.0, 0.25, 1))
    # Va: passo di lupo. Testa bassa, le spalle che salgono una alla volta; a ogni zampa davanti che tocca, un lampo nella cresta.
    s = 1.12
    made["cammina"] = gait(r, s, (0.25, 0.75, 0.0, 0.5), 0.66, 46.0, (17.0, 13.0), curl=(30.0, 16.0), late=0.7, y=lambda p: -5.0 + 1.6 * np.sin(TAU * (2 * p + 0.1)) + 1.0 * np.sin(TAU * p), x=wave(1.2, 0.3, 2), roll=lambda p: 1.0 + 1.4 * np.sin(TAU * p) + 0.8 * np.sin(TAU * (3 * p + 0.2)), chest=wave(3.2, 0.2, 2, 1.0), hips=wave(2.8, 0.42, 2), head=wave(2.6, 0.5, 2, 6.0), reach=wave(2.5, 0.1, 2, 5.0), nod=4.0, tail1=wave(7.0, 0.3, 1, -6.0), tail2=wave(10.0, 0.42, 1), **layers(pose(FLAT, lambda p: 0.16 + 0.07 * np.sin(TAU * (2 * p + 0.1)), 0.02), crackle(0.8, 5)), **lights("hot", charge(0.04, 0.022, 0.05, up[:5]), {"q5": (0.3, 0.36), "q3": (0.3, 0.36)}, charge(0.6, 0.022, 0.05, up[:5]), {"q6": (0.86, 0.92), "q2": (0.86, 0.92)}), ear_near=wave(5.0, 0.35, 2, -8.0), ear_far=wave(5.0, 0.4, 2, 6.0))
    shift("cammina", ff=-12.0, hn=14.0)
    # Corre: trotto lungo e basso, la cresta stesa all'indietro che frusta, le scintille che scappano via dalla coda.
    # Incede: da élite: la cresta tutta ritta come un'onda che non si rompe, il muso raso terra; a ogni passo la carica gli sale addosso.
    made["incede"] = gait(r, 0.84, (0.25, 0.75, 0.0, 0.5), 0.56, 68.0, (22.0, 17.0), curl=(36.0, 22.0), late=0.7, y=lambda p: -6.0 + 2.6 * np.sin(TAU * (2 * p + 0.1)), x=wave(1.4, 0.3, 2), roll=lambda p: 1.0 + 1.8 * np.sin(TAU * p), chest=wave(4.0, 0.2, 2, 2.0), hips=wave(3.6, 0.42, 2), head=wave(3.0, 0.5, 2, 9.0), reach=wave(3.0, 0.1, 2, 8.0), nod=5.0, tail1=wave(8.0, 0.3, 1, 2.0), tail2=wave(12.0, 0.42, 1, 4.0), **layers(pose(WAVE, wave(0.12, 0.1, 2, 0.42), 0.02), crackle(1.2, 5)), **lights("hot", charge(0.03, 0.03, 0.05), charge(0.45, 0.03, 0.05)), ear_near=wave(5.0, 0.35, 2, -14.0), ear_far=wave(5.0, 0.4, 2, 10.0), lid=0.2)
    shift("incede", ff=-13.0, hn=16.0)
    made["corre"] = gait(r, 0.5, (0.0, 0.5, 0.5, 0.0), 0.44, 72.0, (24.0, 20.0), curl=(44.0, 28.0), late=0.7, y=lambda p: -1.0 + 4.6 * np.sin(TAU * (2 * p - 0.1)), x=lambda p: 3.0 + 1.6 * np.sin(TAU * (p + 0.35)) + 1.2 * np.sin(TAU * (3 * p)), roll=lambda p: 3.0 + 1.6 * np.sin(TAU * (p + 0.25)) + 1.4 * np.sin(TAU * (2 * p + 0.6)), chest=wave(3.0, 0.15, 2, 2.0), hips=wave(3.4, 0.42, 2), head=lambda p: 3.0 + 2.4 * np.sin(TAU * (2 * p + 0.35)) + 1.6 * np.sin(TAU * p), reach=6.0, tail1=wave(7.0, 0.3, 2, 14.0), tail2=wave(11.0, 0.42, 2, 6.0), **layers(pose(FLAT, lambda p: 0.44 + 0.12 * np.sin(TAU * (2 * p + 0.15)), 0.02), crackle(1.2, 5)), **lights("hot", charge(0.02, 0.04, 0.05)), ear_near=wave(6.0, 0.3, 2, -24.0), ear_far=wave(6.0, 0.35, 2, 20.0))
    shift("corre", ff=-14.0, hn=18.0)
    # Galoppa: a balzi, e la cresta e' il mare: raccolto l'onda si alza e si piega in avanti, disteso si corica tutta.
    made["galoppa"] = gait(r, 0.5, (0.42, 0.54, 0.0, 0.1), 0.3, 92.0, (32.0, 28.0), curl=(58.0, 40.0), late=0.7, lift=lambda p: 10.0 * np.maximum(np.sin(TAU * (p - 0.2)), 0), y=lambda p: 7.0 + 9.0 * np.sin(TAU * (p - 0.14)), x=wave(3.0, 0.7, 1, 4.0), roll=lambda p: 2.0 + 9.0 * np.sin(TAU * (p - 0.2)), chest=wave(8.0, 0.75, 1), hips=wave(9.0, 0.3, 1), head=lambda p: 2.0 - 9.0 * np.sin(TAU * (p - 0.24)), reach=wave(5.0, 0.9, 1, 5.0), tail1=wave(13.0, 0.05, 1, 14.0), tail2=wave(15.0, 0.92, 1, 6.0), **layers(pose(FLAT, lambda p: 0.36 + 0.36 * np.sin(TAU * (p + 0.02)), 0.02), crackle(1.2, 4)), **lights("hot", charge(0.06, 0.018, 0.06), every(0.35, 0.4, ["q9", "q10", "q8"])), ear_near=wave(8.0, 0.0, 1, -26.0), ear_far=wave(8.0, 0.05, 1, 22.0))
    shift("galoppa", ff=-14.0, hn=18.0)
    # Colpisce: l'incornata. Scivola indietro col muso a filo d'erba mentre la carica sale, poi strappa verso l'alto con tutta la cresta: scoppia li'.
    do("morde", x=".14:-8 .32:-22 .37:-23 .46:28 .56:32 .74:12 .94:0", y=".14:-7 .32:-20 .38:-21 .46:-2 .54:10 .66:4 .76:-4 .94:0", rear=".38:0 .46:6 .55:19 .64:15 .78:0", head=".12:8 .32:20 .39:24 .46:-6 .53:-32 .64:-26 .8:5 1.0:0", nod=".14:5 .32:12 .39:13 .46:2 .54:0", reach=".32:-6 .38:-6 .46:12 .56:10 .78:0", chest=".32:6 .38:7 .47:-9 .58:-9 .78:2 .94:0", hips=".32:-6 .47:6 .6:4 .78:0", fn_x=".1:0 .3:10 .42:10 .52:40 .66:34 .8:0", fn_y=".4:0 .46:10 .54:44 .62:36 .74:0", fn_g=".44:0 .54:-34 .64:-20 .74:0", ff_x=".1:0 .3:-6 .42:-6 .52:14 .66:12 .8:0", ff_y=".42:0 .48:10 .56:26 .64:18 .74:0", ff_g=".46:0 .56:-26 .74:0", hn_x=".36:0 .46:12 .8:12 .94:0", hn_y=".36:0 .41:9 .46:0 .8:0 .87:8 .94:0",
       **layers(pose(FLAT, ".1:0 .3:.62 .39:.66 .45:.1 .5:0", 0.002), pose(WAVE, ".38:0 .47:.92 .54:.5 .62:-.1 .74:.1 .86:0", 0.004), jolt("0.44:0 .48:1 .53:-1 .58:.7 .63:-.4 .7:0")), **lights("hot", charge(0.1, 0.03, 0.055), every(0.445, 0.53)), lid=".3:0 .36:.3 .44:.3 .5:0", tail1=".3:-14 .46:20 .6:12 .8:0", tail2=".3:-16 .48:26 .62:8 .84:0", ear_near=".3:-30 .4:-30 .52:8 .7:0", ear_far=".3:24 .4:24 .52:-6 .7:0")
    # Piomba: cade come cade un fulmine: su a zig e zag, e in cima si ferma un istante, spento; poi giu' dritto, tutto acceso.
    do("piomba", y=".12:-8 .26:-22 .31:-22 .39:22 .43:26 .5:56 .54:60 .61:80 .635:78 .68:-10 .73:-15 .9:4 1.08:0", x=".26:-12 .31:-12 .39:16 .43:16 .5:-8 .54:-8 .6:10 .68:12 .95:10 1.25:0", roll=".26:-4 .34:-16 .41:4 .5:-10 .6:12 .68:3 .8:-2 1.0:0", squash=".28:.05 .36:-.05 .6:0 .68:.09 .8:-.02 .95:0", front=".31:0 .37:1 .6:1 .68:0", back=".32:0 .38:1 .6:1 .68:0", fn_x=".33:0 .42:16 .5:-12 .6:12 .68:20 .98:20 1.12:0", fn_y=".4:0 .5:10 .6:0 .98:0 1.05:10 1.12:0", ff_x=".33:0 .42:-8 .5:12 .6:4 .68:10 1.04:10 1.18:0", ff_y=".4:0 .5:14 .6:0 1.04:0 1.11:10 1.18:0", hn_x=".34:0 .42:-14 .5:8 .6:-10 .68:-12 1.0:-12 1.16:0", hf_x=".34:0 .42:-14 .5:10 .6:-8 .68:-14 1.06:-14 1.2:0", chest=".26:6 .38:-10 .5:6 .6:8 .68:4 .9:0", hips=".26:-6 .38:9 .5:-6 .6:-8 .68:-4 .9:0", head=".26:14 .36:-14 .46:4 .54:-6 .62:18 .69:16 .84:-6 1.05:0", reach=".26:-5 .68:4 .9:0",
       **layers(pose(FLAT, ".1:0 .26:.6 .31:.6 .39:-.1 .45:.4 .5:-.1 .56:.3 .62:.75 .67:.6 .69:0", 0.002), pose(TALL, ".66:0 .7:1.35 .8:1.0 .96:-.15 1.1:0", 0.002), jolt(".68:0 .71:1.6 .76:-1.4 .81:1.1 .87:-.7 .94:0")), **lights("hot", charge(0.08, 0.02, 0.06), every(0.335, 0.41), every(0.635, 0.76), every(0.8, 0.83)), **lights("cold", every(0.555, 0.625)), lid=".2:.3 .32:0", tail1=".26:-10 .4:-24 .5:14 .6:30 .69:-12 .84:6 1.0:0", tail2=".26:-12 .42:-26 .52:22 .62:26 .7:-18 .86:8 1.05:0", ear_near=".3:-20 .4:-30 .62:16 .7:-14 .9:0", ear_far=".3:16 .4:26 .62:-14 .7:12 .9:0")
    # Soffia: li scaglia. Si pianta, e le saette partono a mitraglia dalla coda alla testa, ognuna gli da' il suo contraccolpo; l'ultima e' la piu' lunga. Resta spelacchiato, e la cresta gli ricresce a scatti.
    out = {n: 0.12 + 0.024 * i for i, n in enumerate(up)}
    back_in = {n: 0.5 + 0.036 * i for i, n in enumerate(names)}
    fired = {}
    for n in names:
        a, b = out[n], back_in[n]
        fired.update(even([n], f"0:0 {a:.3f}:0 {a + 0.03:.3f}:-0.985 {b:.3f}:-0.985 {b + 0.05:.3f}:-0.5 {b + 0.08:.3f}:-0.55 {b + 0.13:.3f}:0.1 {b + 0.19:.3f}:0"))
    do("soffia", x=[".08:3 .12:4 .34:-9 .4:-15 .56:-11 .74:0", ".12~.36:0:2.6:.05"], y=".08:-5 .12:-9 .34:-12 .4:-3 .52:-5 .74:0", head=[".1:12 .3:15 .345:17 .4:-15 .52:-7 .7:0", ".12~.36:0:2.4:.05"], reach=".12:7 .34:6 .4:-8 .56:-4 .74:0", chest=".12:5 .34:5 .41:-7 .56:-2 .74:0", hips=[".12:-4 .34:-2 .42:4 .6:0", ".12~.36:0:2.0:.05"], fn_x=".04:0 .11:16 .64:16 .78:0", fn_y=".04:0 .08:8 .11:0 .64:0 .71:9 .78:0", hn_x=".04:0 .12:-12 .7:-12 .84:0", hn_y=".04:0 .08:7 .12:0 .7:0 .77:8 .84:0", hf_x=".06:0 .14:-14 .76:-14 .9:0", hf_y=".06:0 .1:7 .14:0 .76:0 .83:8 .9:0",
       **layers(pose(WAVE, ".03:0 .12:.72 .36:.8 .42:0", 0.0), fired), **lights("hot", {n: (max(out[n] - 0.05, 0.02), out[n] - 0.004) for n in names}, {n: (back_in[n] + 0.2, back_in[n] + 0.24) for n in names}), lid=".1:.3 .3:.3 .34:0 .5:0 .55:1 .62:1 .68:0", tail1=".12:-10 .3:-12 .4:18 .56:6 .76:0", tail2=".12:-12 .3:-16 .42:24 .58:4 .8:0", ear_near=".12:-26 .34:-28 .42:10 .6:0", ear_far=".12:22 .34:24 .42:-8 .6:0")
    # Posa: la messa a terra. Pianta nel suolo le saette davanti, la carica gli scende tutta di li', e rialza la testa con quelle spente.
    do("posa", x=".12:-5 .24:-6 .34:12 .62:10 .84:0", y=".12:5 .24:6 .34:-14 .4:-12 .62:-13 .84:0", kneel=".22:0 .34:7 .62:7 .8:0", roll=".12:-5 .24:-1 .34:-6 .42:2 .5:-3 .62:0", head=".12:-12 .24:-14 .34:14 .42:11 .6:13 .74:-9 .92:0", nod=".24:0 .34:8 .62:8 .76:0", chest=".22:-4 .34:6 .62:5 .8:0", hips=".34:-5 .62:-4 .8:0", fn_x=".22:0 .33:12 .7:12 .84:0", fn_y=".22:0 .28:12 .33:0 .7:0 .77:9 .84:0",
       **layers(pose({n: WAVE[n] * (1.32 if n in ("q2", "q3") else 1.0) for n in names}, ".1:-.12 .22:-.25 .34:1.0 .62:.96 .76:-.1 .92:0", 0.003), jolt(".34:0 .37:.8 .41:-.8 .46:.6 .51:-.6 .56:.3 .62:0", 4.0)), **lights("hot", every(0.335, 0.37), charge(0.36, 0.024, 0.05)), **lights("cold", {n: (0.42 + 0.024 * i, 0.86 + 0.018 * i) for i, n in enumerate(up)}), lid=".3:0 .35:1 .42:1 .47:.3 .62:.3 .7:0", tail1=".22:-8 .35:22 .6:14 .8:0", tail2=".22:-10 .37:26 .6:10 .84:0", ear_near=".22:8 .35:-26 .62:-20 .8:0", ear_far=".22:-6 .35:20 .62:16 .8:0")
    # Chiama: ulula. Il muso va su piano, la cresta gli cade sulle spalle, e a ogni onda dell'ululato una fila di lampi gli corre addosso.
    do("chiama", y=".14:-6 .34:0 .9:1 1.12:-2 1.28:0", x=".14:4 .36:-7 .9:-7 1.12:0", rear=".16:-3 .36:9 .92:9 1.12:0", chest=".16:5 .36:-9 .92:-10 1.12:0", hips=".36:5 .92:5 1.12:0", head=".14:13 .36:-24 .5:-29 .66:-26 .78:-30 .92:-27 1.08:4 1.26:0", reach=".14:0 .36:5 .92:6 1.1:0", nod=".36:-5 .92:-5 1.1:0", chest_largo=".16:0 .34:.08 .6:.05 .9:0", hn_x=".16:0 .32:10 .96:10 1.12:0", hf_x=".16:0 .34:8 1.0:8 1.16:0",
       **layers(pose(FLAT, ".12:-.12 .36:.42 .5:.5 .66:.4 .78:.52 .92:.44 1.1:-.06 1.24:0", 0.006), jolt(".4:0 .46:.6 .54:-.6 .62:.6 .7:-.6 .78:.6 .86:-.5 .94:0", 2.5)), **lights("hot", charge(0.36, 0.02, 0.05), charge(0.6, 0.02, 0.05), every(0.86, 0.92)), lid=".22:0 .34:1 .92:1 1.0:0", tail1=".14:8 .36:-16 .92:-16 1.12:0", tail2=".14:8 .38:-14 .92:-14 1.14:0", ear_near=".14:6 .36:-30 .92:-30 1.1:0", ear_far=".14:-4 .36:26 .92:26 1.1:0")
    # Incita: passa la corrente. Un'onda gli attraversa la schiena dal sedere al muso, esce dalla saetta piu' avanti e tocca il compagno; lui resta al buio, e si riaccende a poco a poco.
    do("incita", x=".2:-6 .42:4 .56:15 .82:14 1.1:0", y=[".2:-4 .56:-4 .82:-4 1.1:0"], dive=".16:0 .28:5 .42:0", kneel=".4:0 .56:5 .82:5 1.05:0", hips=".12:0 .24:-9 .36:5 .5:0", body_lungo=".22:0 .34:.05 .46:0", chest=".28:0 .4:-9 .52:6 .82:4 1.05:0", head=".2:8 .44:-10 .57:8 .82:8 1.0:12 1.2:5 1.4:0", reach=".3:-4 .57:11 .82:10 1.05:0", nod=".9:0 1.05:6 1.25:4 1.42:0", ff_x=".34:0 .5:12 .9:12 1.06:0", ff_y=".34:0 .42:10 .5:0 .9:0 .98:9 1.06:0",
       **layers(follow({n: 1.0 for n in up}, ".16:0 .24:-13 .33:9 .42:0", 0.028), {"q2": ".42:0 .56:38 .82:36 1.0:0", "q1": ".42:0 .57:-26 .82:-24 1.0:0", "q3": ".42:0 .56:18 .82:17 1.0:0"}, {n: f".84:0 1.0:{FLAT[n] * 0.4:.1f} 1.2:{FLAT[n] * 0.34:.1f} 1.42:0" for n in names if n not in ("q1", "q2")}, {"q1": ".57:0 .6:4 .64:-4 .68:4 .72:-4 .78:0"}), **lights("hot", charge(0.14, 0.04, 0.07), {"q1": (0.55, 0.7), "q2": (0.55, 0.64)}, charge(1.24, 0.016, 0.04)), **lights("cold", {n: (0.24 + 0.04 * i if n != "q1" else 0.72, 1.24 + 0.016 * i) for i, n in enumerate(up)}), lid=".5:0 .58:.3 .8:.3 .92:1 1.16:1 1.24:0", tail1=".12:18 .26:-8 .5:6 1.0:-6 1.4:0", tail2=".12:20 .28:-12 .5:6 1.0:-8 1.4:0", ear_near=".3:0 .56:12 .84:8 1.0:-20 1.3:0", ear_far=".3:0 .56:-10 .84:-6 1.0:16 1.3:0")
    # Colpito: il corto circuito. Le saette saltano a casaccio, accese e spente; le zampe davanti cedono, e lui si rimette in piedi scrollando la corrente.
    rnd = [0, 7, 3, 9, 5, 1, 8, 4, 2, 6]
    do("colpito", 1.05, x="^.06:-20 .2:-15 .36:-19 .6:-14 .88:0", y=".06:3 .16:-6 .28:-17 .5:-17 .7:2 .88:0", kneel=".08:0 .26:9 .5:9 .68:0", roll="^.06:-10 .18:4 .3:0", head=["^.05:-24 .16:10 .3:18 .5:20 .68:-6 .94:0", ".66~.9:0:7:.06"], reach="^.05:-7 .2:-2 .5:-4 .7:0", chest="^.05:-9 .18:7 .3:2 .5:3 .7:0", hips="^.05:7 .18:-5 .34:0", fn_x=".06:0 .16:-12 .58:-12 .72:0", fn_y=".06:0 .11:14 .16:0 .58:0 .65:10 .72:0", ff_x=".08:0 .22:-20 .64:-20 .8:0", ff_y=".08:0 .15:10 .22:0 .64:0 .72:10 .8:0", hn_x=".03:0 .1:-14 .7:-14 .86:0", hn_y=".03:0 .07:9 .1:0 .7:0 .78:8 .86:0",
       **layers({n: f"^.05:{(-30 if i % 2 else 22) * (0.6 + 0.05 * rnd[i]):.1f} .13:{(20 if i % 2 else -24) * (0.5 + 0.04 * rnd[i]):.1f} .22:{(-10 if i % 2 else 9)} .34:{FLAT[n] * 0.4:.1f} .56:{FLAT[n] * 0.44:.1f} .7:-3 .84:0" for i, n in enumerate(names)}, {n: [".66:0", f".66~.92:0:{5 if i % 2 else -5}:.06"] for i, n in enumerate(names)}), **lights("hot", every(0.02, 0.065), {n: (0.12 + 0.028 * rnd[i], 0.16 + 0.028 * rnd[i]) for i, n in enumerate(names)}, charge(0.72, 0.016, 0.05)), **lights("cold", {n: (0.075, 0.115 + 0.028 * rnd[i]) for i, n in enumerate(names)}, {n: (0.18 + 0.028 * rnd[i], 0.62 + 0.016 * i) for i, n in enumerate(up)}), lid="^.03:1 .2:1 .28:.35 .5:.35 .56:1 .64:1 .7:0", tail1="^.05:-22 .2:14 .4:-10 .7:4 .9:0", tail2="^.05:-26 .22:18 .42:-14 .74:6 .94:0", ear_near="^.05:18 .2:-26 .56:-26 .76:0", ear_far="^.05:-14 .2:22 .56:22 .76:0")
    # Schiva: non si vede partire: un lampo ed e' gia' da un'altra parte, di traverso, raso terra; poi torna su piano.
    do("schiva", x=".03:3 .1:-27 .16:-18 .22:-31 .34:-29 .5:0", y=".03:-4 .1:-23 .2:-21 .34:-20 .46:2 .54:0", roll=".1:7 .16:-5 .22:5 .34:2 .5:0", head=".03:6 .1:-9 .17:7 .24:-3 .4:-3 .52:0", reach=".1:8 .2:-7 .34:-5 .5:0", nod=".1:5 .34:4 .5:0", chest=".1:-5 .18:4 .3:0", fn_x=".03:0 .1:-14 .2:-22 .36:-22 .5:0", fn_y=".03:0 .07:10 .11:0 .17:5 .21:0 .36:0 .43:10 .5:0", ff_x=".03:0 .11:-20 .22:-32 .34:-32 .47:0", ff_y=".03:0 .07:6 .12:0 .17:8 .22:0 .34:0 .41:9 .47:0", hn_x=".02:0 .09:-20 .2:-28 .35:-28 .49:0", hn_y=".02:0 .06:9 .1:0 .15:6 .2:0 .35:0 .42:8 .49:0", hf_x=".02:0 .1:-18 .22:-26 .37:-26 .51:0", hf_y=".02:0 .06:7 .11:0 .16:7 .22:0 .37:0 .44:8 .51:0",
       **layers(pose(FLAT, ".02:0 .09:-.35 .13:.9 .2:.7 .34:.72 .46:-.08 .54:0", 0.0), jolt(".1:0 .13:1 .17:-1 .22:.7 .28:0", 5.0)), **lights("hot", every(0.025, 0.11), every(0.165, 0.21)), lid=".09:0 .12:.35 .32:.35 .4:0", tail1=".1:24 .22:-8 .36:-6 .5:0", tail2=".1:30 .24:-14 .38:-8 .52:0", ear_near=".09:-30 .34:-28 .48:0", ear_far=".09:26 .34:24 .48:0")
    # Balza: il salto della volpe nella neve: su inarcato, muso in giu', e ricade prima davanti e poi dietro.
    do("balza", y="0:-14 .06:4 .17:42 .23:45 .34:14 .42:-10 .5:-5 .6:0", x="0:-4 .2:3 .42:6 .55:3 .66:0", roll="0:-14 .08:-24 .2:0 .3:22 .4:15 .48:-4 .56:2 .66:0", front="0:0 .02:0 .08:1 .36:1 .42:0", back="0:0 .06:0 .12:1 .42:1 .49:0", fn_x="0:0 .12:8 .24:-6 .36:12 .42:10 .54:10 .64:0", ff_x="0:0 .12:-6 .24:-18 .36:4 .42:2 .58:2 .67:0", hn_x="0:0 .12:-14 .3:-6 .48:8 .56:8 .66:0", hf_x="0:0 .12:-18 .3:-10 .48:6 .58:6 .68:0", chest="0:5 .12:-9 .22:9 .4:4 .54:0", hips="0:-5 .12:8 .22:-9 .42:-3 .54:0", head="0:8 .1:-12 .2:12 .32:18 .43:12 .54:-3 .66:0", **layers(pose(FLAT, "0:.15 .1:.8 .2:.3 .28:-.1 .4:0", 0.002), pose(WAVE, ".2:0 .34:.45 .42:.62 .5:.05 .56:.12 .66:0", 0.003)), **lights("hot", charge(0.02, 0.012, 0.05), every(0.42, 0.48)), lid="0:0 .4:0 .44:1 .52:0", tail1="0:-8 .12:-22 .24:24 .4:16 .5:-8 .64:0", tail2="0:-10 .14:-26 .26:30 .42:16 .52:-12 .66:0", ear_near="0:0 .1:-26 .3:16 .43:-14 .6:0", ear_far="0:0 .1:22 .3:-14 .43:12 .6:0")
    # Cade: va via la luce. Le saette si spengono dalla coda alla testa, una ci riprova; prima cede dietro, poi davanti, e il muso arriva a terra per ultimo.
    gone = {n: 0.1 + 0.026 * i for i, n in enumerate(up)}
    droop = {n: f"{gone[n]:.3f}:0 {gone[n] + 0.05:.3f}:{-LIMP[n] * 0.12:.1f} {gone[n] + 0.24:.3f}:{LIMP[n] * 1.1:.1f} {gone[n] + 0.33:.3f}:{LIMP[n] * 0.9:.1f} {gone[n] + 0.4:.3f}:{LIMP[n]:.1f} .8:{LIMP[n]:.1f} .85:{LIMP[n] * 0.93:.1f} .92:{LIMP[n]:.1f} 1.0:{LIMP[n]:.1f}" for n in names}
    do("cade", x="^.05:-8 .2:-3 .42:-10 .7:0 .82:3 1.0:3", y="^.05:3 .2:-3 .38:-17 .5:-19 .66:-34 .74:-38 .8:-36 1.0:-37", rear=".22:0 .38:9 .5:8 .66:0", roll="^.05:-5 .16:2 .3:0 .7:3 1.0:2", chest=".4:-3 .54:5 .7:3 1.0:3", hips=".3:0 .44:-5 .7:-2 1.0:-2", head="^.05:-14 .18:7 .32:-9 .44:-3 .58:12 .72:-7 .8:4 .87:1 1.0:1", reach=".4:0 .72:6 1.0:6", nod=".5:0 .72:4 .79:9 .85:7 1.0:8", fn_x=".44:0 .6:20 .72:36 1.0:37", fn_y=".44:0 .52:10 .6:0", ff_x=".48:0 .62:8 .74:20 1.0:21", ff_y=".48:0 .55:8 .62:0", hn_x=".22:0 .36:14 .5:14 .68:-10 1.0:-12", hf_x=".22:0 .4:10 .5:10 .7:-22 1.0:-24", **droop, **lights("hot", every(0.02, 0.06), {"q3": (0.52, 0.56), "q2": (0.52, 0.55)}), **lights("cold", {n: (gone[n], 9.0) if n not in ("q3", "q2") else (gone[n], 0.516) for n in names}, {"q3": (0.564, 9.0), "q2": (0.554, 9.0)}), lid="^.04:1 .14:0 .3:.35 .5:.35 .62:1 1.0:1", tail1="^.05:-12 .2:10 .44:16 .72:20 .8:12 1.0:14", tail2="^.05:-16 .22:12 .46:18 .74:-14 .82:-22 1.0:-20", ear_near="^.05:14 .2:-10 .6:-22 .8:-40 1.0:-38", ear_far="^.05:-10 .2:8 .6:-18 .8:-44 1.0:-42")
    # Si rialza: nel buio si accende una saetta sola, sulla coda, e muore. Di nuovo. Alla terza la carica sale, e dove passa la cresta si rizza e lui con lei.
    alight = {n: 0.62 + 0.05 * i for i, n in enumerate(up)}
    made["si_rialza"] = rise(r, made["cade"], 1.8, (0.66, 1.2), lid=".42:0 .5:-.65 .62:0 .74:-.7 .86:-.6 1.1:0", head=".56:0 .8:-12 1.0:6 1.24:-8 1.44:0", chest=".7:0 .92:-6 1.2:4 1.36:0", y=".7:0 .9:4 1.14:-4 1.34:3 1.5:0", **layers({n: f"{alight[n]:.2f}:0 {alight[n] + 0.08:.2f}:{-LIMP[n] * 0.75 + 5:.1f} {alight[n] + 0.17:.2f}:{-LIMP[n] * 0.6:.1f} 1.2:0" for n in names}, {n: ["1.38:0", f"1.38~1.62:0:{5 if i % 2 else -5}:.06"] for i, n in enumerate(names)}), tail1=[".14:0 .2:8 .3:0 .38:9 .5:0", "1.4~1.66:0:9:.09"], ear_near=".4:0 .5:16 .7:8 1.0:0", fn_y=".84:0 .94:8 1.04:0", hn_y="1.0:0 1.1:8 1.2:0")
    # Le luci di quando si rialza: spente finche' non ci passa la carica.
    for title, how in lights("cold", {n: (0.0, alight[n]) for n in names if n != "q10"}, {"q10": (0.0, 0.16)}, {"q10": (0.22, 0.36)}, {"q10": (0.44, alight["q10"])}).items():
        made["si_rialza"]["tracks"][title.replace("_lungo", ".lungo")] = curve(1.8, how, False)
    for title, how in lights("hot", {"q10": (0.17, 0.21)}, {"q10": (0.37, 0.43)}, {n: (alight[n] + 0.005, alight[n] + 0.08) for n in names}, every(1.42, 1.47)).items():
        made["si_rialza"]["tracks"][title.replace("_lungo", ".lungo")] = curve(1.8, how, False)
    # Stanco: la batteria scarica. Ansima; a ogni respiro la carica prova a salire e si ferma sempre a mezza schiena.
    s = 3.6
    low = {"q1", "q2", "q3", "q4", "q5"}
    tries = [charge(0.3, 0.09, 0.12, up[:5]), charge(2.05, 0.09, 0.12, up[:3])]
    hot = {}
    for one in tries:
        for n, span in one.items():
            hot.setdefault(n, []).append(span)
    dark = {n: [(0.0, s)] for n in names}
    for n, spans in hot.items():
        cuts, a = [], 0.0
        for b, c in spans:
            cuts.append((a, b - 0.004))
            a = c + 0.004
        dark[n] = cuts + [(a, s)]
    for n in low:
        dark[n] = [(0.0, s)] if n not in ("q3", "q2") else [(0.0, 0.9), (0.98, 1.04), (1.1, s)]
    do("stanco", s, loop=True, y=wave(2.8, 0.0, 2, -12.0), x=-3.0, kneel=3.0, chest=wave(2.4, 0.05, 2, 4.0), hips=wave(1.6, 0.3, 2, -2.0), head=lambda p: 14.0 + 3.0 * np.sin(TAU * (2 * p + 0.12)) + 1.4 * np.sin(TAU * p), nod=wave(2.5, 0.05, 2, 9.0), roll=wave(1.4, 0.4, 1), fn_x=8.0, ff_x=-8.0, hn_x=6.0, **layers(pose(FLAT, wave(0.035, 0.0, 2, 0.6), 0.03), {n: f"0:0 {0.3 + 0.09 * i:.2f}:0 {0.36 + 0.09 * i:.2f}:7 {0.5 + 0.09 * i:.2f}:-2 {0.65 + 0.09 * i:.2f}:0 3.6:0" for i, n in enumerate(up[:5])}), **lit("cold", dark), lid="0:.35 .8:.35 .9:0 1.15:0 1.3:.35 2.6:.35 2.7:1 3.1:1 3.3:.35 3.6:.35", tail1=-14.0, tail2=wave(3.0, 0.2, 2, -16.0), ear_near=wave(3.0, 0.1, 2, -30.0), ear_far=wave(3.0, 0.15, 2, 24.0))
    # Impaurito: ha paura del tuono, lui. Schiacciato a terra, coda sotto, le luci che vanno e vengono.
    flick = {n: [(0.05 + 0.06 * rnd[i], 0.11 + 0.06 * rnd[i])] for i, n in enumerate(names)}
    do("teme", 0.8, loop=True, y=lambda p: -21.0 + 0.7 * np.sin(TAU * 8 * p), x=lambda p: -10.0 + 0.8 * np.sin(TAU * 8 * p + 1.0) + 1.5 * np.sin(TAU * p), dive=-3.0, chest=4.0, hips=-6.0, head=lambda p: 9.0 + 0.9 * np.sin(TAU * 8 * p + 2.0), reach=-11.0, nod=8.0, fn_x=2.0, ff_x=-8.0, hn_x=14.0, hf_x=8.0, **layers(pose(FLAT, 0.86), crackle(1.6, 7)), **lit("cold", flick), lid="0:0 .52:0 .56:1 .64:0 .8:0", tail1=-26.0, tail2=lambda p: -34.0 + 3.0 * np.sin(TAU * 8 * p), ear_near=-38.0, ear_far=32.0)
    # Pronto: gira attorno alla preda senza muoversi: il peso passa da una spalla all'altra, raso terra, e la carica gli corre addosso sempre piu' svelta.
    do("pronto", 1.2, loop=True, y=wave(1.8, 0.0, 2, -11.0), x=lambda p: 2.0 + 3.6 * np.sin(TAU * p) + 1.4 * np.sin(TAU * (3 * p + 0.3)), roll=lambda p: 1.0 + 1.5 * np.sin(TAU * (p + 0.3)) + 1.0 * np.sin(TAU * (2 * p + 0.1)), chest=wave(4.0, 0.1, 1, 3.0), hips=wave(4.0, 0.6, 1, -2.0), head=lambda p: 5.0 - 3.0 * np.sin(TAU * (p + 0.1)) + 1.0 * np.sin(TAU * 3 * p), reach=wave(3.0, 0.2, 1, 8.0), nod=6.0, fn_x=8.0, fn_y=lambda p: 12.0 * np.maximum(np.sin(TAU * (p - 0.05)), 0.0) ** 2, ff_y=lambda p: 12.0 * np.maximum(np.sin(TAU * (p + 0.45)), 0.0) ** 2, ff_x=-4.0, hn_x=8.0, **layers(pose(WAVE, wave(0.08, 0.15, 1, 0.3), 0.02), crackle(1.6, 6)), **lights("hot", charge(0.03, 0.045, 0.07), charge(0.62, 0.03, 0.05), every(1.02, 1.06)), lid=0.28, tail1=wave(5.0, 0.4, 1, 8.0), tail2=wave(9.0, 0.5, 1, 4.0), ear_near=10.0, ear_far=-8.0)
    # Contento: per un attimo e' un cucciolone: l'inchino del lupo che vuole giocare, sedere in aria, e la cresta che fa le luci della festa.
    do("esulta", dive=".04:0 .15:20 .24:16 .32:21 .42:16 .56:0", y=".04:3 .15:-21 .24:-16 .32:-22 .42:-15 .5:5 .6:0", x=".16:-5 .42:-5 .58:0", head=".06:4 .16:-22 .24:-15 .32:-24 .42:-16 .58:0", fn_x=".03:0 .13:30 .44:30 .56:0", fn_y=".03:0 .08:12 .13:0 .44:0 .5:14 .56:0", ff_x=".04:0 .14:16 .42:16 .54:0", ff_y=".04:0 .09:10 .14:0 .42:0 .48:12 .54:0", hips=[".16:-4 .42:-4 .56:0", ".14~.46:0:4:.09"], **layers(pose(TALL, ".06:-.1 .16:.8 .24:.4 .32:.85 .44:.5 .58:0", 0.003)), **lights("hot", *[every(0.12 + 0.07 * k, 0.17 + 0.07 * k, names[k % 2::2]) for k in range(5)]), lid=".12:0 .18:1 .38:1 .44:0", tail1=[".14:26 .44:26 .6:0", ".12~.5:0:14:.09"], tail2=[".16:14 .44:14 .62:0", ".14~.52:0:18:.09"], ear_near=".14:12 .22:-8 .3:12 .4:-6 .54:0", ear_far=".14:-10 .22:6 .3:-10 .4:5 .54:0")
    # Vinto: si impenna sotto il suo fulmine: cresta dritta, tutta bianca, le zampe che battono l'aria; e quando ricade e' il tuono.
    do("trionfa", y=".12:-10 .28:16 .58:18 .66:-10 .71:-13 .86:3 1.02:0", rear=".12:-5 .29:32 .5:34 .58:32 .66:0", x=".12:4 .29:-6 .58:-6 .68:6 .95:0", front=".16:0 .26:1 .58:1 .66:0", chest=".12:4 .29:-8 .58:-7 .67:7 .84:0", hips=".29:6 .58:6 .67:-4 .84:0", head=".12:12 .29:-18 .44:-24 .57:-18 .67:16 .78:-14 .94:-10 1.06:0", reach=".12:0 .3:4 .66:4 .8:0", fn_x=".18:0 .3:14 .38:4 .46:16 .56:8 .67:8 .9:8 1.02:0", fn_y=".18:0 .3:10 .38:-6 .46:12 .56:0 .66:0 .9:0 .96:8 1.02:0", fn_g=".2:0 .3:-26 .38:8 .46:-28 .58:0", ff_x=".18:0 .3:-14 .38:-2 .46:-14 .56:-8 .67:-8 .84:-8 .96:0", ff_y=".18:0 .3:-4 .38:14 .46:-4 .56:6 .66:0 .84:0 .9:8 .96:0", ff_g=".2:0 .3:8 .38:-28 .46:8 .58:0", squash=".6:0 .67:.07 .78:-.02 .9:0",
       **layers(pose(FLAT, ".04:0 .12:.4 .2:.3 .28:0", 0.0), pose(TALL, ".14:0 .3:1.15 .57:1.1 .66:-.2 .72:1.5 .84:.9 1.02:0", 0.003), jolt(".3:0 .35:1 .4:-1 .45:1 .5:-1 .55:.8 .6:0", 3.0), jolt(".66:0 .7:1.6 .75:-1.4 .8:1 .86:-.5 .92:0", 5.0)), **lights("hot", charge(0.06, 0.016, 0.05), every(0.3, 0.37), every(0.4, 0.44), every(0.47, 0.57), every(0.655, 0.76), every(0.8, 0.84)), lid=".26:0 .32:.3 .56:.3 .66:0 .78:0 .84:1 .96:1 1.02:0", tail1=".12:10 .3:-20 .58:-16 .68:24 .86:6 1.04:0", tail2=".12:10 .3:-22 .58:-12 .7:30 .88:4 1.06:0", ear_near=".12:-10 .3:-24 .58:-20 .68:16 .84:0", ear_far=".12:8 .3:20 .58:18 .68:-12 .84:0")
    # Sussulta: la scossa se la prende da solo: schizza in su a zampe rigide, tutto acceso; poi le saette si calmano a caso.
    do("sussulta", y="^.05:16 .1:18 .17:-8 .26:0", x="^.05:-6 .3:-7 .5:0", squash="^.05:-.05 .17:.05 .28:0", front="0:0 .02:1 .13:1 .17:0", back="0:0 .02:1 .13:1 .17:0", fn_x="^.05:8 .15:6 .4:6 .52:0", ff_x="^.05:-10 .15:-8 .44:-8 .56:0", hn_x="^.05:-8 .15:-6 .4:-6 .52:0", head="^.05:-12 .17:7 .28:-6 .42:-4 .56:0", reach="^.05:-7 .3:-4 .5:0", chest="^.05:-6 .17:4 .3:0", hips="^.05:6 .17:-4 .3:0", **{n: f"^.04:{TALL[n] * 1.5 + (7 if i % 2 else -7):.1f} .11:{TALL[n] * 1.2 - (7 if i % 2 else -7):.1f} {0.17 + 0.03 * rnd[i]:.3f}:{TALL[n]:.1f} {0.22 + 0.03 * rnd[i]:.3f}:-4 {0.29 + 0.03 * rnd[i]:.3f}:0" for i, n in enumerate(names)}, **lights("hot", every(0.012, 0.12), {n: (0.16 + 0.03 * rnd[i], 0.2 + 0.03 * rnd[i]) for i, n in enumerate(names)}), lid=".16:0 .2:1 .27:0", tail1="^.05:24 .17:-8 .32:4 .5:0", tail2="^.05:30 .18:-14 .34:6 .54:0", ear_near="^.05:14 .24:12 .44:0", ear_far="^.05:-12 .24:-10 .44:0")
    return grounded(made, recipe, recipe.EDGES, 3.0, {"cade": "0:0 .56:0 .72:1 1.0:1", "si_rialza": "0:1 .6:1 1.0:0 1.8:0"}, 1.0)
