"""Martin pescatore, stadio 1: un pulcino a cui il becco pesa troppo. E' lungo quanto lui, e comanda: lo trascina giu' quando sta fermo,
se lo tira dietro quando cammina, si pianta in terra e bisogna strapparlo via. Le alette non servono a niente e lui le sbatte lo stesso.
Fermo: il becco cala piano, tocca, e lui lo tira su di botto. Colpisce: lo butta indietro e lo lascia cadere come un'ascia; resta
piantato, tira, tira, e finisce seduto. Piomba: un dardo, coi piedi per aria. Soffia: uno starnuto che spara gli aghi. Posa: scava un
buco. Chiama: come i pulcini nel nido, becco al cielo e alette che tremano. Incita: prova a volare. Colpito: il collo fa la molla.
Schiva: il limbo. Cade: gli gira la testa, e il collo va giu' lungo per terra."""

import numpy as np

from rig_four import TAU
from rig_martin import book, gait, rise
from rig_moves import wave

SOIL = -180.0      # quanto scende la punta del becco per toccare terra


def flap(start, end, high, step=0.055, low=4.0):
    """Le alette a vuoto, svelte."""
    words, t, up = [f"{start}:0"], start + step, True
    while t < end:
        words.append(f"{t:.3f}:{high if up else low}")
        t, up = t + step, not up
    return " ".join(words + [f"{end + 0.06:.3f}:0"])


def clips(r):
    """I movimenti, e i momenti in cui la punta del becco e' in terra."""
    made, do = book(r)
    holds = []
    stick = lambda title, much, **where: holds.append((title, dict(much=much, what="tip", **where)))
    quiver = lambda much, times: lambda p: much * np.sin(TAU * times * p)
    # Fermo: il becco pesa. Cala, cala, lo riprende un poco, cala ancora... tocca terra, toc. Occhi sgranati, e su di botto, troppo.
    do("fermo", 6.0, loop=True, lean="0:0 .7:3 1.6:18 1.85:12 3.2:40 3.36:41 3.46:37 3.6:42 3.72:44 3.98:-24 4.2:-13 4.45:9 4.7:-3 5.0:0", curl="0:0 1.6:8 1.85:5 3.2:30 3.72:32 3.96:-14 4.2:-6 4.45:4 4.8:0", look="0:0 .7:3 1.6:20 1.85:13 3.2:53 3.36:55 3.45:49 3.58:55 3.72:58 4.0:-30 4.2:-20 4.45:11 4.7:-4 5.0:0",
       kneel="0:0 1.6:3 1.85:2 3.3:9 3.72:11 3.96:-9 4.2:-5 4.5:3 4.8:0", y=["0:0 3.3:-4 3.72:-8 3.95:5 4.15:-4 4.4:0", wave(0.8, 0.0, 3)], stub=["3.7:0 3.8:36 3.88:8 3.96:40 4.05:6 4.13:34 4.22:4 4.45:12 4.6:0", wave(2.0, 0.1, 2)], lid="0:0 .5:0 .55:1 .62:0 1.4:0 1.6:.35 1.8:0 2.3:0 3.1:.72 3.36:.75 3.42:0 4.2:0 4.26:1 4.33:0 5.2:0 5.25:1 5.32:0",
       tail1=wave(4.0, 0.2, 2), quill="3.4:0 3.5:10 3.9:-8 4.1:8 4.4:0", crest="3.36:0 3.46:14 3.9:-14 4.1:12 4.4:0")
    stick("fermo", "0:0 3.0:0 3.3:1 3.72:1 3.84:0", x="3.3:6 3.46:9 3.58:5 3.72:7", y=f"0:{SOIL}")
    # Va: il becco parte e lui gli corre dietro per non restare indietro. A ogni passo la testa scatta avanti e poi il corpo la raggiunge.
    nod = lambda p: np.sin(TAU * 2 * p)
    made["cammina"] = gait(r, 0.72, (0.0, 0.5), 0.6, 33.0, 9.0, curl=16.0, x=4.0, y=lambda p: 2.2 * np.sin(TAU * (2 * p + 0.05)) + 4.0, kneel=lambda p: 5.0 + 2.0 * np.sin(TAU * (2 * p + 0.3)), lean=lambda p: 22.0 + 9.0 * nod(p), fold=lambda p: 12.0 - 11.0 * nod(p + 0.04),
                           look=lambda p: 11.0 + 5.0 * nod(p - 0.12), stub=lambda p: 8.0 + 8.0 * np.sin(TAU * (2 * p + 0.2)), tail1=lambda p: 7.0 * np.sin(TAU * p))
    # Corre: ormai sta cadendo in avanti, e i piedi fanno in tempo per miracolo. Al galoppo il becco e' una lancia che lo porta via a balzi.
    made["corre"] = gait(r, 0.42, (0.0, 0.5), 0.4, 30.0, 13.0, curl=30.0, x=4.0, y=lambda p: 3.5 * np.sin(TAU * (2 * p + 0.6)) + 7.0, kneel=lambda p: 14.0 + 3.0 * np.sin(TAU * (2 * p + 0.1)), lean=lambda p: 40.0 + 6.0 * nod(p + 0.1), look=lambda p: 21.0 + 8.0 * nod(p - 0.05),
                         stub=lambda p: 30.0 + 22.0 * np.sin(TAU * 3 * p), tail1=lambda p: 10.0 + 8.0 * nod(p + 0.2), crest=lambda p: -10.0 + 5.0 * nod(p), lid=0.0)
    made["galoppa"] = gait(r, 0.33, (0.0, 0.5), 0.16, 41.0, 15.0, curl=44.0, x=4.0, y=lambda p: 6.0 * np.sin(TAU * (2 * p + 0.52)) + 9.0, kneel=lambda p: 20.0 + 5.0 * np.sin(TAU * (2 * p + 0.2)), lean=lambda p: 38.0 + 5.0 * nod(p + 0.2), look=lambda p: 9.0 + 7.0 * nod(p + 0.02),
                           stub=lambda p: 52.0 + 26.0 * np.sin(TAU * 4 * p), tail1=lambda p: 18.0 + 8.0 * nod(p + 0.2), crest=lambda p: -16.0 + 6.0 * nod(p), quill=lambda p: -8.0 + 4.0 * nod(p))
    # Colpisce: lo butta indietro, piu' indietro... quasi si ribalta... e lo lascia cadere come un'ascia. Piantato. Tira. Tira. Viene via, e lui a sedere.
    do("morde", lean=".1:10 .3:-62 .38:-68 .46:44 .84:40 .94:-46 1.02:-26 1.12:4", curl=".3:-26 .38:-30 .46:20 .84:8 .93:-14 1.05:0", look=".1:12 .28:-76 .38:-88 .46:66 .54:63 .61:69 .69:62 .77:70 .86:56 .95:-52 1.0:-24 1.1:3", tall=".38:0 .46:.06 .6:.1 .8:.12 .9:0",
       rear=".1:-4 .3:20 .38:24 .46:-20 .55:-14 .6:-2 .66:-12 .74:4 .79:-6 .92:20 1.0:16 1.1:0", x=".1:4 .3:-12 .38:-14 .46:24 .55:22 .62:8 .69:18 .76:2 .84:-6 .92:-20 1.0:-16 1.15:0", y=".1:-5 .3:4 .38:5 .46:-4 .6:-7 .66:-4 .74:-8 .84:4 .93:-12 1.02:-11 1.12:0", hn_y=".28:0 .36:9 .45:0 .84:0 .9:14 .97:0", hn_g=".28:0 .36:26 .45:0 .84:0 .9:-30 .98:-22 1.1:0", hf_y=".84:0 .9:18 .97:3 1.08:0", hf_g=".84:0 .9:-34 .98:-30 1.1:0",
       stub=[".2:20 .36:62 .46:-8 .54:0", flap(0.56, 0.84, 46), ".84:0 .92:60 1.02:10 1.1:0"], lid=".4:0 .47:1 .55:.2 .6:.8 .66:.3 .74:.9 .82:.9 .88:0 .94:0 .98:1 1.04:0", crest=".3:-14 .4:-20 .48:24 .56:-10 .64:6 .88:0 .94:22 1.05:0", quill=".46:0 .5:14 .6:0 .92:16 1.05:0", tail1=".3:-20 .46:24 .6:8 .8:18 .93:-14 1.08:0")
    stick("morde", "0:0 .43:0 .47:1 .85:1 .9:0", x=-12.0, y=SOIL)
    # Piomba: salta col becco davanti, e il becco pesa: si gira a testa in giu' e ci resta piantato, coi piedi che pedalano. Poi viene giu'.
    do("piomba", y=".12:-12 .24:-13 .36:40 .5:112 .6:124 .68:104 .78:110 .88:98 1.0:22 1.08:-13 1.18:-9 1.3:0", x=".24:-10 .5:4 .68:14 .8:18 .88:6 1.05:-8 1.3:0", roll=".12:-4 .24:-12 .4:4 .55:72 .68:104 .8:98 .88:74 1.04:-14 1.14:-16 1.3:0", back=".28:0 .32:1 .98:1 1.04:0", tumble=".3:0 .5:1 .88:1 1.02:0",
       lean=".12:6 .24:-34 .34:-20 .5:22 .68:24 .88:26 1.0:-24 1.1:-36 1.24:6 1.34:0", look=".24:-46 .34:-40 .46:10 .58:72 .68:76 .78:73 .93:66 1.02:4 1.12:-52 1.24:8 1.34:0", tall=".5:0 .64:.12 .88:.06 1.0:0", stub=[".12:20 .24:50 .34:0", flap(0.32, 0.6, 60), flap(0.7, 0.98, 50), "1.0:0 1.1:50 1.25:0"],
       hn_g=".34:0 .5:40 .7:10 .74:40 .8:-10 .86:44 .92:0 1.02:0 1.1:-26 1.25:0", hf_g=".34:0 .5:30 .7:44 .76:-10 .82:44 .88:-6 .96:0 1.1:-30 1.25:0", hn_y=".66:0 .74:9 .8:-6 .86:9 .94:0", hf_y=".66:0 .74:-6 .8:9 .86:-6 .94:0", lid=".5:0 .58:.6 .68:1 .76:.3 .9:.2 1.04:1 1.12:0", crest=".4:-12 .6:-24 .7:20 .8:-6 .95:0 1.1:18 1.25:0", tail1=".5:-14 .7:26 .85:6 1.05:-16 1.25:0", quill=".68:0 .73:16 .85:0")
    stick("piomba", "0:0 .63:0 .69:1 .91:1 .97:0", x=8.0, y=SOIL)
    # Soffia: uno starnuto. Il collo rientra, si gonfia tutto, ci pensa... e ETCI': gli aghi partono, e lui va indietro da solo.
    do("soffia", fold=".1:20 .22:56 .28:58 .34:-6 .5:4 .8:0", lean=".22:-10 .28:-14 .34:44 .42:52 .56:20 .7:-8 .86:4 1.0:0", look=".12:-10 .22:-26 .28:-32 .34:18 .42:36 .56:12 .7:-10 .86:5 1.0:0", jaw=".16:0 .22:10 .28:14 .34:30 .44:24 .52:0", puff=".1:.03 .22:.15 .29:.17 .34:-.05 .44:-.03 .6:.02 .75:0",
       rear=".22:9 .28:12 .34:-16 .44:-12 .6:5 .8:0", x=".22:-4 .28:-6 .34:10 .4:-10 .52:-16 .75:-8 .95:0", y=".22:3 .28:5 .35:-9 .46:4 .54:-4 .7:0", lid=".12:0 .2:.8 .3:1 .5:1 .58:0 .72:0 .76:1 .82:0", quill=[".22:22 .29:28 .34:-18 .5:0", ".5~.8:0:9:.03"], crest=[".22:22 .29:30 .34:-26 .5:0", ".5~.8:0:9:.03"], head=".56~.86:0:4:.035",
       stub=".22:34 .29:40 .34:-10 .42:52 .52:4 .6:20 .72:0", tail1=".22:16 .34:-24 .46:16 .6:-6 .75:0", hn_y=".35:0 .43:9 .5:0", hf_y=".39:0 .47:9 .54:0", hn_x=".35:0 .5:-10 .75:-10 .84:0", hf_x=".39:0 .54:-10 .8:-10 .9:0")
    # Posa: scava. Tre beccate nello stesso punto, poi tira su la testa e guarda il buco con un occhio solo.
    do("posa", lean=".24:36 .68:38 .84:-6 .95:-2 1.08:0", curl=".24:40 .68:42 .84:0", look=".12:20 .24:82 .68:82 .84:26 .96:30 1.1:0", kneel=".24:8 .34:14 .68:14 .84:0", y=".24:2 .34:-9 .42:-1 .5:-9 .58:-1 .66:-9 .84:3 1.0:0", x=".24:-6 .68:-4 .9:0", stub=".24:14 .34:34 .42:8 .5:34 .58:8 .66:34 .8:0", lid=".28:0 .34:1 .42:.2 .5:1 .58:.2 .66:1 .76:0 .92:0 .96:1 1.02:0",
       crest=".3:-8 .36:14 .44:-8 .52:14 .6:-8 .68:14 .8:0", quill=".34:10 .42:0 .5:10 .58:0 .66:10 .78:0", tail1=".34:22 .42:4 .5:22 .58:4 .66:22 .84:-6 1.0:0", head=".84:0 .9:-9 1.0:-7 1.1:0")
    stick("posa", "0:0 .18:0 .26:1 .68:1 .76:0", x=-62.0, y=f".24:{SOIL + 34} .34:{SOIL} .42:{SOIL + 26} .5:{SOIL} .58:{SOIL + 26} .66:{SOIL} .76:{SOIL + 40} 1.1:0")
    # Chiama: ha fame. Becco al cielo, spalancato, piu' alto che puo', in punta di piedi, e le alette che tremano.
    do("chiama", lean=".12:22 .28:-18 .86:-20 1.02:14 1.16:0", fold=".12:28 .26:-4 .86:-4 1.0:12 1.16:0", look=[".12:24 .28:-66 .86:-68 1.02:16 1.16:0", ".34~.84:0:5:.05"], tall=".12:0 .28:.16 .4:.1 .5:.17 .62:.1 .74:.17 .86:.14 1.0:0", jaw=".2:0 .28:30 .37:12 .45:32 .54:12 .62:32 .71:12 .8:32 .9:0", y=".12:-9 .28:9 .4:5 .5:10 .62:5 .74:10 .86:8 1.0:-6 1.15:0", rear=".12:-6 .28:8 .86:8 1.02:-4 1.15:0",
       hn_g=".14:0 .28:16 .86:16 .98:0", hf_g=".14:0 .28:16 .86:16 .98:0", stub=[".16:0 .28:46 .86:46 1.0:0", ".26~.86:0:15:.028"], lid=".2:0 .28:1 .86:1 .96:0", crest=".12:-12 .3:18 .86:16 1.02:-10 1.15:0", quill=[".12:-6 .3:12 .86:12 1.0:0", ".3~.86:0:4:.04"], tail1=".12:12 .3:-18 .86:-16 1.02:8 1.15:0", puff=".28:.04 .86:.04 1.0:0")
    # Incita: guarda che volo! Alette a tutta forza, un salto, resta su un attimo, e ricade a sedere. Contentissimo.
    do("incita", y=".1:-6 .2:-10 .55:-11 .64:22 .76:46 .86:40 .98:-13 1.08:-9 1.2:0", x=".55:-4 .76:6 1.0:0", rear=".2:-6 .55:-9 .66:12 .8:6 .98:14 1.1:10 1.3:0", lean=".2:16 .55:20 .66:-20 .82:-10 .98:26 1.12:-14 1.28:0", fold=".2:30 .55:34 .66:-6 .84:0 .98:20 1.15:0", look=".2:14 .55:18 .68:-36 .84:-20 .98:24 1.12:-26 1.3:-16 1.42:0", back=".57:0 .61:1 .93:1 .97:0",
       stub=[flap(0.18, 0.96, 66, 0.045), ".98:0 1.06:40 1.2:0"], hn_g=".58:0 .68:40 .78:10 .88:36 .97:-20 1.1:-14 1.25:0", hf_g=".58:0 .68:10 .78:40 .88:10 .97:-26 1.1:-18 1.25:0", hn_y=".6:0 .7:-4 .8:6 .92:0", hf_y=".6:0 .7:6 .8:-4 .92:0", lid=".5:0 .54:.7 .64:0 .96:0 1.0:1 1.08:0 1.2:0 1.26:.8 1.36:0", crest=".2:-8 .6:-14 .72:18 .98:-18 1.1:14 1.25:0", tail1=".2:12 .55:16 .7:-22 .98:20 1.1:0", squash=".94:0 1.0:.12 1.1:.02 1.2:0")
    # Colpito: il becco va da una parte, il corpo dall'altra, e il collo in mezzo fa la molla: boing, boing, boing.
    do("colpito", 1.1, lean=".06:-64 .2:46 .34:-34 .48:25 .62:-16 .76:9 .9:-4 1.02:0", curl=".06:-20 .2:24 .34:-16 .48:12 .62:-7 .8:0", look=".07:-54 .22:44 .36:-30 .5:22 .64:-13 .78:8 .92:-3 1.04:0", x=".06:-22 .2:-17 .5:-8 .85:0", rear=".06:22 .2:-10 .34:9 .5:-5 .7:0", y=".06:6 .16:-9 .3:-3 .5:0", hn_y=".05:0 .1:10 .17:0", hn_x=".05:0 .17:-14 .6:-14 .72:0", hf_y=".1:0 .17:12 .24:0", hf_x=".1:0 .24:-14 .74:-14 .86:0", hf_g=".05:0 .12:-20 .24:0",
       lid=".04:1 .3:1 .38:.3 .5:.7 .62:0", stub=".06:70 .2:0 .32:40 .46:0 .6:20 .75:0", crest=".07:34 .2:-26 .34:18 .5:-10 .7:0", quill=".05:24 .2:-10 .36:8 .55:0", tail1=".07:-24 .22:20 .38:-10 .6:0", jaw=".04:20 .16:4 .24:14 .36:0")
    # Schiva: il limbo. Il collo all'indietro, steso, il becco al cielo, e il colpo passa sopra. Tornare su e' la parte difficile.
    do("schiva", lean=".03:6 .13:-88 .26:-92 .34:-70 .43:16 .5:0", curl=".13:-20 .3:-20 .42:4 .5:0", look=".04:8 .13:-84 .26:-92 .34:-60 .44:18 .52:0", rear=".04:-4 .13:26 .3:24 .43:-5 .52:0", x=".13:-11 .3:-11 .46:0", y=".04:-5 .14:-8 .3:-8 .42:2 .52:0", stub=".12:58 .2:20 .28:60 .36:14 .46:0", lid=".08:0 .12:.8 .26:.8 .34:0", hf_g=".06:0 .13:-26 .3:-26 .4:0", hf_y=".06:0 .13:7 .3:7 .4:0", tail1=".12:-12 .3:-8 .46:0", crest=".12:-18 .28:14 .44:0", quill=".12:-10 .3:0")
    # Balza: salta indietro il corpo; il becco non era d'accordo, e arriva dopo.
    do("balza", y="0:-9 .1:20 .22:30 .32:20 .42:-11 .52:-4 .62:0", back=".03:0 .06:1 .38:1 .42:0", rear="0:-10 .12:14 .3:6 .43:16 .56:0", lean="0:10 .12:52 .28:38 .43:-34 .55:12 .64:0", curl="0:6 .12:24 .3:14 .43:-10 .55:0", look="0:14 .12:46 .28:36 .44:-40 .56:12 .65:0", stub=[flap(0.04, 0.4, 60, 0.045), ".43:30 .55:0"], hn_g=".06:0 .16:-24 .3:20 .42:0", hf_g=".06:0 .16:-34 .3:10 .42:0",
       lid=".1:0 .16:.7 .4:.7 .46:1 .54:0", crest="0:8 .12:-20 .3:-6 .45:22 .6:0", tail1="0:10 .14:26 .3:6 .44:-14 .6:0", squash=".4:0 .44:.1 .56:0")
    # Cade: gli gira la testa, un giro largo; gli occhi si chiudono; il collo si piega e se lo porta giu'. Lungo per terra: pancia, collo, becco.
    do("cade", lean=".08:-22 .16:-30 .26:6 .36:30 .5:20 .58:50 .66:43 .76:52 1.0:52", curl=".16:-8 .3:10 .5:0 1.0:0", look=".08:-20 .16:-34 .28:8 .38:30 .48:12 .56:-14 .62:-4 .68:19 .76:15 1.0:15", fold=".1:0 .22:18 .36:4 .5:0", x=".1:-7 .22:-4 .36:-10 .56:-44 1.0:-44", y=".1:3 .24:-3 .4:-6 .56:-16 .63:-9 .7:-13 1.0:-13", roll=".1:-9 .2:-4 .34:12 .56:80 .64:72 .72:76 1.0:76",
       hn_x=".34:0 .5:-34 .6:-62 1.0:-62", hf_x=".34:0 .5:-24 .6:-48 1.0:-48", hn_y=".36:0 .48:14 .58:4 1.0:4", hf_y=".36:0 .48:10 .58:2 1.0:2", hn_g=".36:0 .58:112 .68:96 1.0:98", hf_g=".36:0 .58:96 .68:78 1.0:80", stub=".08:40 .18:8 .28:44 .42:10 .56:50 .66:-24 .8:-18 1.0:-18", lid=".06:.3 .14:.1 .24:.6 .32:.4 .44:1 1.0:1",
       jaw=".1:8 .24:0 .5:14 .58:0 .64:6 .74:1 1.0:1", crest=".1:14 .24:-10 .5:-18 .6:18 .72:-20 1.0:-16", quill=".1:8 .4:0 .58:14 .72:-14 1.0:-14", tail1=".1:-14 .4:12 .58:26 .7:-10 1.0:-8")
    # Si rialza: il collo tira, il becco non viene; ancora; poi ci fa forza sopra come con una leva e si ritrova in piedi, troppo indietro.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.52, 0.94), lean=".12:0 .24:-24 .36:4 .48:-32 .58:0 .8:26 1.02:-36 1.18:14 1.34:-5 1.48:0", look=".12:0 .26:-14 .36:2 .5:-18 .6:0 .82:6 1.05:-40 1.2:14 1.36:-5 1.5:0", y=".12:0 .24:3 .36:0 .48:5 .58:0 1.0:9 1.12:-9 1.26:0", x=".6:0 .8:10 1.04:-8 1.3:0", stub=[flap(0.2, 0.5, 40), flap(0.62, 1.1, 56)], lid=".2:0 .24:-.5 .36:0 .46:-.7 .56:-.2 .66:-.6 .98:0 1.06:0 1.1:1 1.17:0",
                             crest="1.0:0 1.1:22 1.25:-10 1.4:0", tail1=".6:0 .8:16 1.05:-18 1.25:0", hn_y=".56:0 .7:10 .8:0", hf_y=".7:0 .84:12 .94:0")
    # Stanco: il becco puntato in terra, e lui appoggiato sopra come a un bastone. La punta scivola; lui ci riprova.
    do("stanco", 3.4, loop=True, lean=26.0, curl=26.0, look="0:64 1.0:66 2.0:68 2.14:57 2.36:62 2.6:66", kneel="0:9 1.0:11 2.0:13 2.14:20 2.36:7 2.7:8", y=[wave(1.8, 0.0, 2, -7.0), "0:0 2.0:-3 2.14:-9 2.36:2 2.7:0"], x="0:8 2.0:10 2.14:18 2.36:5 2.8:8", puff=wave(0.03, 0.05, 4), stub="0:-10 1.9:-14 2.08:44 2.2:6 2.3:34 2.5:-10", lid="0:.55 1.9:.85 2.06:0 2.4:.1 2.7:.5", jaw=wave(3.0, 0.1, 4, 5.0), crest="0:-14 2.0:-18 2.12:12 2.4:-14", quill="0:-12 2.0:-14 2.12:8 2.4:-12", tail1="0:-10 2.0:-12 2.14:12 2.5:-10")
    stick("stanco", 1.0, x="0:-34 1.95:-32 2.12:-10 2.5:-14 3.0:-34", y=f"0:{SOIL} 2.5:{SOIL} 2.76:{SOIL + 12} 3.0:{SOIL}")
    # Impaurito: tira dentro il collo, tutto, e diventa una palla di aghi col becco. Ogni tanto spunta a guardare. Gli aghi tremano.
    do("teme", 1.6, loop=True, tall="0:-.56 .7:-.56 .8:-.22 1.2:-.24 1.3:-.56", fold=14.0, lean=-10.0, look=[quiver(1.2, 22), "0:8 .7:8 .82:-6 1.2:-4 1.3:8"], **{f"n{i}_largo": -0.16 for i in range(1, 5)}, x=[quiver(1.3, 22), -8.0], y=-10.0, rear=4.0, puff=0.06, quill=[quiver(4.0, 24), 16.0], crest=[quiver(4.0, 24), 20.0], stub=[quiver(3.0, 22), 10.0], lid="0:1 .66:1 .76:0 .98:0 1.02:1 1.07:0 1.22:0 1.32:1", tail1=-10.0)
    # Pronto: becco in resta come una lancia. La punta cala da sola, e lui la rimette dritta a scatti.
    do("pronto", 1.5, loop=True, lean="0:4 .7:8 .8:2 1.3:7", fold=wave(9.0, 0.2, 2, 40.0), look="0:-3 .62:12 .72:-5 1.36:9 1.46:-3", kneel=wave(4.0, 0.0, 2, 6.0), y=wave(3.0, 0.1, 2, -6.0), x=wave(5.0, 0.2, 2, -3.0), stub=["0:22 .6:22 .68:44 .8:20 1.34:22 1.42:44", wave(3.0, 0.0, 3)], quill=10.0, crest="0:10 .62:8 .72:20 .9:10", tail1=wave(8.0, 0.0, 2), lid=0.0)
    # Contento: un saltello col becco che fa la ruota. Vinto: salta, fa mulinare il collo, il becco vince e lo mette a sedere: becco al cielo lo stesso.
    do("esulta", x=".04:0 .15:18 .3:12 .46:0", y=".08:-10 .2:17 .3:14 .42:-9 .52:3 .6:0", back=".1:0 .13:1 .36:1 .4:0", rear=".08:-6 .2:12 .42:-8 .56:0", lean=".08:24 .2:-28 .3:-10 .43:32 .54:-6 .64:0", look=".08:26 .2:-46 .3:-34 .43:36 .54:-8 .64:0", tall=".08:0 .2:.05 .36:0", jaw=".12:0 .2:28 .34:8 .44:0", stub=flap(0.08, 0.5, 62, 0.042), hn_g=".12:0 .2:34 .32:-8 .4:0", hf_g=".12:0 .2:-10 .3:30 .4:0", lid=".16:0 .22:1 .36:1 .46:0", crest=".1:-14 .22:20 .43:-18 .55:0", tail1=".1:14 .22:-20 .43:16 .58:0")
    do("trionfa", y=".08:-10 .2:26 .32:22 .44:-9 .54:-11 .66:34 .78:30 .88:-14 .98:-10 1.08:0", back=".1:0 .13:1 .38:1 .42:0 .56:0 .59:1 .83:1 .87:0", rear=".08:-6 .2:10 .44:-6 .54:-8 .68:14 .88:26 1.0:18 1.1:0", lean=".08:26 .2:-40 .32:-10 .44:46 .54:30 .66:-50 .76:-20 .88:-30 .98:-18 1.09:0", curl=".2:-14 .44:22 .66:-18 .88:0", look=".08:24 .2:-70 .32:-30 .44:52 .54:34 .66:-88 .76:-56 .88:-74 .98:-50 1.09:0", tall=".54:0 .66:.14 .98:.1 1.08:0",
       jaw=".12:0 .2:26 .36:0 .58:0 .66:32 .76:14 .84:32 .96:20 1.05:0", stub=[flap(0.08, 0.42, 62, 0.042), flap(0.5, 1.0, 66, 0.042)], hn_g=".12:0 .2:34 .4:0 .58:0 .68:-10 .78:36 .87:-28 .98:-24 1.08:0", hf_g=".12:0 .26:34 .4:0 .58:0 .68:36 .78:-10 .87:-34 .98:-28 1.08:0", hn_y=".84:0 .9:6 .98:5 1.07:0", hf_y=".84:0 .9:9 .98:8 1.07:0", lid=".14:0 .2:1 .34:1 .42:0 .6:0 .66:1 .96:1 1.04:0", crest=".1:-14 .22:20 .44:-22 .56:-10 .68:24 .88:-14 1.02:8 1.1:0", tail1=".2:-18 .44:18 .66:-22 .88:20 1.05:0")
    # Sussulta: il collo schizza su dritto come un punto esclamativo, e tutti gli aghi in piedi.
    do("sussulta", tall=".05:.2 .16:.17 .3:.05 .44:0", lean=".05:-16 .2:-12 .36:6 .5:0", look=".05:-20 .2:-14 .36:8 .5:0", y=".05:8 .14:-6 .28:0", x=".06:-7 .3:-5 .55:0", hn_y=".02:0 .06:6 .13:0", hf_y=".02:0 .06:6 .13:0", quill=[".04:30 .24:24 .45:0", ".06~.3:0:4:.03"], crest=[".04:34 .24:26 .45:0", ".06~.3:0:4:.03"], stub=".05:66 .16:12 .26:40 .4:0", lid=".08:0 .3:0 .34:1 .4:0", tail1=".06:-26 .22:10 .4:0")
    return made, holds
