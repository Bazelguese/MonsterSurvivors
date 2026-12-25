"""Il contorno del canyon: la roccia attorno al campo, fuori da dove ci si ferma.

La camera gira tutto attorno al domatore, quindi la roccia sale quanto la camera permette e
non di piu' (il limite lo calcola eye_ceiling, in map_view.py): subito dietro le pietre un
banco rotto in scalini, poi la parete a gradoni, e dove la camera non arriva piu' le grandi
pareti. A sud l'orlo, la gola con la cascata e la parete di fronte.

Qui stanno le forme e i loro numeri; il forno li usa da map_canyon.py (build), che da' il
posto in un pacco solo (Site). Per cambiare il contorno si cambiano i numeri qui sotto e si
risforna.
"""

import math
from dataclasses import dataclass

import numpy as np

from map_core import noise, smoothstep, soft_steps
from map_view import contour_views


@dataclass
class Site:
    """Dove si disegna il contorno: i punti delle altezze e cio' che del canyon serve."""
    x: np.ndarray
    z: np.ndarray
    plain: np.ndarray  # il fondo senza niente attorno
    to_torrent: np.ndarray  # distanza dal torrente
    outside: np.ndarray  # distanza oltre il bordo (zero dentro)
    box: np.ndarray  # distanza dal riquadro che contiene il campo
    cell: float  # ogni quanto c'e' un'altezza
    border_radius: float  # quanto prima del bordo ci si ferma
    field: float  # lato del campo, circa
    seed: int  # il caso, sempre lo stesso
    sun: tuple  # verso il sole (x, y, z), lungo 1: lo stesso che usa chi disegna il terreno


# ---------------------------------------------------------------------------
# I numeri

# La camera gira tutto attorno al domatore: fuori dal punto in cui ci si ferma la roccia sale
# quanto la camera permette e non di piu' ("roccia vicina", scelta di Davide). Il limite lo
# calcola eye_ceiling (tools/map_view.py), punto per punto, dalle viste vere del gioco: e' la
# regola del controllo "occhio fuori" letta al contrario. Ne esce questo, andando verso fuori:
# pietre alte al petto dove ci si ferma (le mette map_canyon.py: ROCK_LAYOUT), dietro di loro
# un banco rotto dalle frane, poi la parete a gradoni, che sale fin dove arriva la camera piu' lontana,
# e li' le grandi pareti. Le distanze sono dal punto in cui ci si ferma (il bordo sta
# BORDER_RADIUS piu' in la'), le quote sono del mondo dove non e' detto altro.
CEILING_STEPS = 23  # in quante tappe si guarda ogni passaggio fra due viste, per fare il limite
CEILING_SLACK = 0.1  # il terreno resta questo tanto sotto il limite...
# ...e questo, da queste distanze in poi. Li' passa l'occhio che torna dalla raffica, e fino
# al 2026-12-24 chi muoveva il mouse di scatto in quel momento lo portava piu' in basso di
# ogni vista normale: il gioco non lo fa piu', ma il contorno approvato resta fatto cosi'
# (contour_views, in tools/map_view.py). La roccia gli resta sotto con questo spazio in piu'
# del margine: per questo da qui in la' la parete a gradoni quasi smette di salire.
FAR_SLACK, FAR_SLACK_FROM = 1.5, (15.0, 16.0)

# Chi disegna il terreno (shaders/map_terrain.gdshader) tratta in due modi diversi la roccia
# sotto e sopra i 37 gradi: sotto e' "piano", e ci mette un nastro a ogni strato (uno ogni
# mezza unita' di quota: su un pendio al sole, tante righe chiare come le curve di livello di
# una carta); sopra e' "parete", con un tono solo. Per questo qui la roccia e' fatta di
# ripiani piani e di alzate ripide, e le alzate sono poche e alte. Un'alzata sale sempre in
# questo spazio, misurato sul terreno e non in celle: cosi' la sua pendenza e' la stessa per
# tutta la sua lunghezza anche dove corre di sbieco alla griglia delle altezze, e il tono non
# le salta avanti e indietro (erano le file di macchie tonde).
RISER = 0.75
# Prima di tagliarlo a gradoni, il limite si liscia su questa larghezza (senza mai salire):
# la camera lo fa salire a scalini piccolissimi che seguono la griglia, e il filo di una
# cengia che li seguisse sarebbe a dente di sega.
STEP_SMOOTH = 1.0

# Il banco, subito dietro le pietre: uno scalino solo, alto BENCH_HEIGHT sul fondo (meno dove
# il limite non lo permette: sotto il limite lascia BENCH_ROOM, ci stanno le schegge), che
# sui lati in ombra non corre parallelo al bordo. Comincia a salire fra queste due distanze
# oltre il bordo, secondo il posto (a macchie larghe circa cosi').
BENCH_START, BENCH_START_WIDTH = (1.0, 4.2), 11.0
# La sua faccia sale in BENCH_RISER, cioe' pende di 45 gradi. Chi disegna da' a una faccia
# un tono solo secondo quanto guarda il sole, con due soglie (ombra, luce); alta com'e', la
# faccia del banco non puo' essere tanto ripida da starne lontana comunque sia girata, e sul
# lato est sta in mezzo fra le due: resta di mezzo tono finche' guarda fra 49 e 70 gradi dal
# sole, e il bordo li' guarda a 60. Bastava che piegasse un poco a nord o a sud perche'
# passasse all'ombra o alla luce: erano i dischi scuri e le chiazze chiare in mezzo a una
# faccia dritta. (Non era l'ombra degli angoli chiusi della luce cotta.) Percio', dove il
# bordo guarda il sole o lo vede di fianco, la linea dove il banco comincia serpeggia di
# meno: di quanto sopra si tiene solo questa parte (e cosi' di quanto arretra nelle
# rientranze), dove il bordo e' girato verso il sole da tanto a tanto (-1 = gli da' le
# spalle, 0 = lo vede di fianco; la direzione si liscia su BENCH_CALM_SMOOTH unita'). Cosi'
# sul lato est il tono cambia una volta, dove il bordo stesso gira, e dove il banco finisce
# in una frana. Non dappertutto: all'inizio del tratto a sud-est la faccia sta ancora a
# cavallo della soglia della luce, e li' resta una mezzaluna. Il serpeggiare resta tutto
# solo dove il bordo da' le spalle al sole (anche a ovest ci sono tratti che lo vedono di
# fianco, e li' si calma): li' la faccia e' in ombra comunque giri.
BENCH_RISER = 1.65
BENCH_CALM = 0.1
BENCH_CALM_FROM = (-0.35, 0.0)
BENCH_CALM_SMOOTH = 3.0
# E la linea del banco non segue le pieghe piccole del bordo: la distanza dal bordo con cui
# si traccia e' la media entro questa distanza, di qua e di la'. Una piega di pochi gradi,
# lunga tre unita', bastava a portare quel pezzo di faccia dall'altra parte di una soglia.
BENCH_LINE_SMOOTH = 3.0
BENCH_HEIGHT = 1.65
BENCH_ROOM = 0.35
# Nelle rientranze (le stesse della parete a gradoni, piu' sotto) comincia tanto piu' in la'.
# Ogni tanto cosi', lungo il bordo, una frana lo porta via del tutto: dove il rumore letto in
# giro al campo supera BREACH_SHARE.
BAY_PUSH = 2.5
BREACH_EVERY, BREACH_SHARE = 15.0, 0.64
# Dietro il banco, la parete a gradoni: poche cenge larghe a quote fisse, come gli strati
# della roccia, e fra una e l'altra un'alzata alta e ripida. Da questa quota in su, una
# cengia ogni tanto (le alzate si ripetono in giro); la cengia e' larga quanto il limite
# della camera ci mette a salire alla quota dopo, e siccome il fondo, le rientranze e
# l'ondeggiare delle quote cambiano da un posto all'altro, le alzate non corrono parallele:
# si avvicinano, si uniscono e finiscono. Le quote ondeggiano di tanto, su questa larghezza.
TERRACE_FROM = -8.0
TERRACE_RISES = (2.4, 3.0, 2.6, 3.2)
# Comincia dietro il banco, fra queste due distanze: prima, dove il limite e' ancora basso e
# quasi piano, un'alzata si stenderebbe in un pendio largo e dolce, che prende la luce come
# un'asse posata sul ripiano.
WALL_FROM = (6.5, 8.5)
TERRACE_WOBBLE, TERRACE_WOBBLE_WIDTH = 1.0, 38.0
# Rientranze e speroni: la parete non corre parallela al bordo. Nelle rientranze (larghe
# circa cosi') resta piu' bassa di tanto e il ripiano del banco si allunga; piu' in la' le
# recupera, e li' e' piu' ripida. Crescono fra le prime due distanze, si spengono fra le altre.
RECESS, RECESS_WIDTH = 3.0, 19.0
RECESS_SHARE = (0.15, 0.5)  # da che punto a che punto del rumore c'e' la rientranza
RECESS_FROM, RECESS_END = (5.0, 7.5), (11.5, 15.0)
# Le grandi pareti, oltre dove arriva la camera. Il loro piede sta questo tanto oltre la
# portata dell'occhio piu' lontano, e piu' in la' ancora di al piu' tanto, a macchie larghe
# cosi'; di li' la roccia sale in questo spazio fino alla prima quota, poi: (distanza oltre
# il piede, quota rispetto al fondo). Stanno piu' in alto di ogni occhio: nessuno sguardo le
# scavalca.
WALL_GAP = 0.6
BUTTRESS, BUTTRESS_WIDTH = 3.0, 17.0
WALL_RAMP = 2.0
GREAT_WALL = [(WALL_RAMP, 22.5), (6.0, 22.8), (9.0, 30.0), (22.0, 31.0)]
# Negli angoli restano almeno questo tanto fuori dal riquadro che contiene il campo. Il
# motivo era un controllo della vetrina che guardava ogni punto del riquadro; oggi quel
# controllo guarda solo fin dove ci si ferma, e il numero resta perche' la forma del
# contorno e' ferma finche' Davide non l'ha giudicata. Un ridisegno puo' toglierlo.
WALL_BOX_CLEAR = 3.0
# La gola del torrente a nord: fondo piatto fin qui dal torrente, parete piena da qui.
GORGE = (4.0, 8.0)

# A sud: la gola. Fra dove ci si ferma e il vuoto resta un orlo largo almeno LIP (piu' di
# quanto il Focus sposta lo sguardo: se guardasse nel vuoto, la camera scenderebbe con lui).
# La gola e' un canale lungo questa linea, da est a ovest: (x, z, mezza larghezza). Corre
# sotto il lato sud e ai due capi piega verso sud e si chiude stringendosi dentro i gradoni;
# resta tutta piu' a sud del riquadro del campo (lo chiedeva un controllo della vetrina che
# guardava ogni punto del riquadro: oggi guarda solo fin dove ci si ferma, e la gola resta
# dov'e' finche' il contorno non e' giudicato).
LIP = 4.6
SOUTH_GORGE = [
    (76.0, 87.0, 1.4), (73.5, 82.5, 2.4), (69.0, 78.6, 3.4), (63.0, 77.0, 4.2), (56.0, 77.6, 4.8),
    (45.0, 78.6, 5.4), (31.0, 77.6, 5.4), (18.0, 81.2, 5.4), (4.0, 79.6, 5.4), (-7.0, 77.6, 5.2),
    (-20.0, 77.6, 5.2), (-33.0, 80.4, 5.4), (-46.0, 78.0, 5.2), (-56.0, 77.2, 4.6),
    (-62.5, 76.8, 4.0), (-68.0, 78.8, 3.2), (-72.0, 83.0, 2.4), (-74.0, 87.5, 1.4),
]
# Da li' il torrente esce verso sud per una gola sua, stretta, che si chiude oltre la sua fine.
SOUTH_EXIT = [(41.5, 74.0, 3.6), (43.0, 80.0, 3.6), (48.0, 92.0, 3.2), (50.0, 97.0, 2.0)]
# Gli orli serpeggiano di tanto, e quello verso il campo ha delle tacche: profonde al piu'
# tanto, larghe circa cosi'.
GORGE_WOBBLE, GORGE_WOBBLE_WIDTH = 0.6, 9.0
GORGE_NOTCH, GORGE_NOTCH_WIDTH = 0.7, 2.6
GORGE_NOTCH_SHARE = (0.55, 0.85)
SOUTH_DEPTH = 22.0  # quanto sta il fondo della gola sotto il fondo del canyon
# Le sue pareti: (quanto dentro dall'orlo, quanta parte della discesa e' fatta). Dalla parte
# del campo il primo salto e' largo, cosi' l'orlo non fa scalette; la parete di fronte invece
# e' a piombo: cosi' sta tutta in ombra, da qualunque parte giri.
GORGE_CLIFF = [(0.0, 0.0), (1.5, 0.22), (2.0, 0.26), (3.3, 0.92), (4.4, 1.0)]
GORGE_FAR_CLIFF = [(0.0, 0.0), (0.5, 0.72), (1.2, 0.78), (1.9, 1.0)]
# Dove cade il torrente il ciglio e' consumato: la discesa comincia tonda (scende di tanto
# per il quadrato della distanza dall'orlo, fino a questa distanza) e poi va giu' dritta.
# Cosi' fino a tanto dal filo del torrente; a quest'altra distanza la parete e' quella di sempre.
CHUTE_ROUND, CHUTE_ROUND_END = 1.8, 2.2
CHUTE_REACH = (3.6, 5.6)
# L'orlo, fra il campo e la gola: niente banco e niente gradoni, la roccia resta piana fino
# a questa distanza dalla gola (si deve vedere il vuoto), e da li' a quest'altra banco e
# gradoni tornano. Le pietre dove ci si ferma, li', sono basse: al piu' cosi'.
LIP_CLEAR = (9.0, 14.0)
LIP_ROCK_HEIGHT = 1.5


# ---------------------------------------------------------------------------
# Le forme


def ceiling_views(root, screens):
    """Le viste con cui si calcola fin dove puo' salire la roccia: quelle su cui il contorno e'
    stato approvato (contour_views, in map_view.py) su ogni schermo (larghezza, altezza), coi
    passaggi fitti. `root` e' la cartella del gioco."""
    return [view for wide, tall in screens for view in contour_views(root, wide / tall, CEILING_STEPS)]


def tube_depth(x, z, tube):
    """Quanto ogni punto sta dentro un canale (x, z, mezza larghezza), contando dall'orlo
    (negativo fuori); da che parte della sua linea sta (piu' di zero a destra di chi la
    percorre); e quanto e' largo li' il canale, a meta'."""
    depth, side, half = np.full(np.shape(x), -np.inf), np.zeros(np.shape(x)), np.zeros(np.shape(x))
    for (ax, az, a_wide), (bx, bz, b_wide) in zip(tube, tube[1:]):
        dx, dz = bx - ax, bz - az
        t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
        wide = a_wide + (b_wide - a_wide) * t
        here = wide - np.hypot(x - ax - t * dx, z - az - t * dz)
        nearer = here > depth
        side = np.where(nearer, dx * (z - az) - dz * (x - ax), side)
        half = np.where(nearer, wide, half)
        depth = np.maximum(depth, here)
    return depth, side, half


def levels(rises, lowest):
    """Le quote dei ripiani: da `lowest` in su, distanti quanto dice `rises` (a giro)."""
    found = [lowest]
    while found[-1] < GREAT_WALL[-1][1] + 20.0:
        found.append(found[-1] + rises[(len(found) - 1) % len(rises)])
    return np.array(found)


def lower_smooth(table, reach):
    """La tabella lisciata senza mai salire: ogni punto prende il piu' basso dei vicini fino a
    `reach` celle, poi la media degli stessi vicini."""
    span = range(-reach, reach + 1)
    for pick in (np.minimum.reduce, lambda near: np.mean(near, axis=0)):
        around = np.pad(table, reach, mode="edge")
        table = pick([around[reach + down:around.shape[0] - reach + down, reach + across:around.shape[1] - reach + across]
                      for down in span for across in span])
    return table


def edge_distance(field, cell):
    """Quanto dista ogni punto dalla linea dove `field` passa per lo zero, contato con la sua
    pendenza li': piu' di zero dalla parte dove `field` e' positivo."""
    down, across = np.gradient(field, cell)
    return field / np.maximum(np.hypot(down, across), 1e-6)


def stepped(value, rises, lowest, cell):
    """Una tabella di quote portata sui suoi gradoni (da `lowest` in su, alti `rises`, a
    giro): ogni punto scende alla cengia sotto di lui, e sotto il filo di ogni cengia
    l'alzata scende alla cengia prima in RISER unita' di terreno. Mai piu' in alto delle
    quote date."""
    smooth = lower_smooth(value, round(STEP_SMOOTH / cell))
    steps = levels(rises, lowest)
    at = np.clip(np.searchsorted(steps, smooth, side="right") - 1, 0, len(steps) - 2)
    low, high = steps[at], steps[at + 1]
    # Quanto manca al filo della cengia di sopra, contato con la pendenza che ha li' la tabella.
    down, across = np.gradient(smooth, cell)
    short = (high - smooth) / np.maximum(np.hypot(down, across), 1e-6)
    return np.minimum(high - (high - low) * np.clip(short / RISER, 0.0, 1.0), smooth)


def patches(x, z, width, seed):
    """Macchie larghe circa `width`: un numero fra 0 e 1 per ogni punto."""
    return np.clip(0.5 + noise(x, z, width, seed), 0.0, 1.0)


def along_rim(site, every, seed):
    """Un rumore fra 0 e 1 che cambia solo girando attorno al campo, ogni `every` circa lungo
    il bordo: si legge su un cerchio largo quanto il campo, quindi cio' che ne esce va dritto
    verso il centro."""
    x, z = site.x, site.z
    ring = site.field / 2 / np.maximum(np.hypot(x, z), 1.0)
    return 0.5 + 0.5 * noise(x * ring, z * ring, every, seed)


def south_gorge(site, away):
    """La gola a sud: quanta parte della sua discesa e' fatta in ogni punto (0 fuori, 1 sul
    fondo), e quanto ogni punto sta sull'orlo fra il campo e la gola (da 0 a 1)."""
    x, z, to_torrent = site.x, site.z, site.to_torrent
    wobble = GORGE_WOBBLE * noise(x, z, GORGE_WOBBLE_WIDTH, site.seed + 10)
    notch = GORGE_NOTCH * smoothstep(*GORGE_NOTCH_SHARE, 0.5 + 0.5 * noise(x, z, GORGE_NOTCH_WIDTH, site.seed + 13))
    main, side, half = tube_depth(x, z, SOUTH_GORGE)
    # La linea della gola va da est a ovest: il campo le sta a destra. Quanto si e' dentro,
    # contando dall'orlo verso il campo e da quello di fronte.
    north = side > 0.0
    near = np.minimum(np.where(north, main, 2.0 * half - main) + wobble + notch, away - LIP)
    far = np.where(north, 2.0 * half - main, main) + wobble
    way_out = np.minimum(tube_depth(x, z, SOUTH_EXIT)[0] + wobble, away - LIP)

    def cliff(inside):
        """La parete dalla parte del campo, col ciglio consumato dove cade il torrente."""
        inside = np.maximum(inside, 0.0)
        chute = np.minimum(inside, CHUTE_ROUND_END)
        chute = np.minimum(CHUTE_ROUND * chute * (chute + 2.0 * (inside - chute)) / SOUTH_DEPTH, 1.0)
        return chute + (soft_steps(GORGE_CLIFF, inside) - chute) * smoothstep(*CHUTE_REACH, to_torrent)

    carved = np.maximum(np.minimum(cliff(near), soft_steps(GORGE_FAR_CLIFF, far)),
                        soft_steps(GORGE_FAR_CLIFF, way_out))
    lip = (1.0 - smoothstep(*LIP_CLEAR, -(main + wobble))) * north
    return carved, lip


def bench(site, room, bay):
    """Il banco dietro le pietre: quanto sale sul fondo in ogni punto, potendo salire al piu'
    `room`. `bay` dice dove sono le rientranze."""
    x, z = site.x, site.z
    # Dove il bordo guarda il sole la linea del banco serpeggia di meno (vedi BENCH_CALM).
    wander = 1.0 - (1.0 - BENCH_CALM) * smoothstep(*BENCH_CALM_FROM, toward_sun(site, site.outside, BENCH_CALM_SMOOTH))
    start = BENCH_START[0] + wander * (
        (BENCH_START[1] - BENCH_START[0]) * patches(x, z, BENCH_START_WIDTH, site.seed + 12) + BAY_PUSH * bay)
    # Quanto si e' dentro il banco: oltre la linea dove comincia, e fuori dalle frane.
    line = mean_around(site.outside, round(BENCH_LINE_SMOOTH / site.cell))
    inside = np.minimum(edge_distance(line - start, site.cell),
                        edge_distance(BREACH_SHARE - along_rim(site, BREACH_EVERY, site.seed + 14), site.cell))
    return np.minimum(BENCH_HEIGHT * np.clip(inside / BENCH_RISER, 0.0, 1.0), np.maximum(room - BENCH_ROOM, 0.0))


def mean_around(table, reach):
    """La tabella lisciata: ogni punto prende la media dei vicini fino a `reach` celle."""
    span = range(-reach, reach + 1)
    around = np.pad(table, reach, mode="edge")
    return np.mean([around[reach + down:around.shape[0] - reach + down, reach + across:around.shape[1] - reach + across]
                    for down in span for across in span], axis=0)


def toward_sun(site, uphill, smooth):
    """Quanto e' girata verso il sole, in pianta, una faccia che scende dove `uphill` cala:
    1 = lo guarda, -1 = gli da' le spalle. La direzione si liscia su `smooth` unita'."""
    reach = round(smooth / site.cell)
    south, east = np.gradient(uphill, site.cell)
    long = np.maximum(np.hypot(south, east), 1e-6)
    south, east = mean_around(-south / long, reach), mean_around(-east / long, reach)
    flat = math.hypot(site.sun[0], site.sun[2])
    return (east * site.sun[0] + south * site.sun[2]) / (np.maximum(np.hypot(south, east), 1e-6) * flat)


def headroom(site, ceiling, away):
    """Fin dove si puo' salire sopra il fondo: il limite della camera (`ceiling`), meno lo
    spazio che gli si lascia. Dove la camera non arriva vale quello dei punti piu' vicini in
    cui arriva."""
    slack = CEILING_SLACK + (FAR_SLACK - CEILING_SLACK) * smoothstep(*FAR_SLACK_FROM, away)
    return (spread_out(ceiling, math.ceil((WALL_GAP + BUTTRESS + WALL_RAMP) / site.cell) + 2,
                       site.plain + GREAT_WALL[0][1])
            - slack - site.plain)


def terraces(site, room, away):
    """Banco e parete a gradoni: quanto salgono sul fondo, potendo salire al piu' `room`."""
    x, z, plain = site.x, site.z, site.plain
    # La parete a gradoni: il limite, meno le rientranze, portato sulle cenge.
    bay = smoothstep(*RECESS_SHARE, noise(x, z, RECESS_WIDTH, site.seed + 2))
    recess = RECESS * bay * smoothstep(*RECESS_FROM, away) * (1.0 - smoothstep(*RECESS_END, away))
    wobble = TERRACE_WOBBLE * noise(x, z, TERRACE_WOBBLE_WIDTH, site.seed + 11)
    held = BENCH_HEIGHT * (1.0 - smoothstep(*WALL_FROM, away))
    wall = stepped(plain + room - recess - wobble - held, TERRACE_RISES, TERRACE_FROM, site.cell) + wobble
    return (np.maximum(wall - plain, bench(site, room, bay))
            * np.clip((site.outside - BENCH_START[0]) / BENCH_RISER, 0.0, 1.0))


def great_walls(site, rise, away, reach):
    """Le grandi pareti, oltre dove arriva la camera (`reach`): dal loro piede la roccia
    sale, senza scalino, da `rise` fino alle loro quote."""
    buttress = BUTTRESS * patches(site.x, site.z, BUTTRESS_WIDTH, site.seed + 1)
    past = np.minimum(away - reach - WALL_GAP, site.box - WALL_BOX_CLEAR) - buttress
    return rise + (soft_steps(GREAT_WALL, past) - rise) * smoothstep(0.0, WALL_RAMP, past)


def rim_relief(site, ceiling, reach):
    """Quanto la roccia attorno al campo sta sopra (o, nella gola a sud, sotto) il fondo:
    zero dentro il bordo. `ceiling` e' il limite della camera (eye_ceiling) e `reach` fin
    dove arriva. Restituisce anche quanto ogni punto sta sull'orlo della gola a sud."""
    away = site.outside + site.border_radius
    carved, lip = south_gorge(site, away)
    # Sull'orlo della gola non si sale: si deve vedere il vuoto.
    room = headroom(site, ceiling, away) * (1.0 - lip)
    rise = great_walls(site, terraces(site, room, away), away, reach)
    # La gola del torrente a nord: dove esce dalla parete il fondo resta piatto.
    rise = rise * np.where(site.z < 0.0, smoothstep(*GORGE, site.to_torrent), 1.0)
    # La gola a sud, scavata dentro tutto il resto.
    return rise * (1.0 - carved) - SOUTH_DEPTH * carved, lip


def spread_out(table, cells, rest):
    """La tabella con i suoi vuoti (infinito) riempiti dal piu' basso dei valori vicini, per
    `cells` celle tutt'attorno; cio' che resta vuoto piu' in la' vale `rest`."""
    filled = table.astype(float)
    for _ in range(cells):
        around = np.pad(filled, 1, constant_values=np.inf)
        near = np.minimum.reduce([around[1 + down:around.shape[0] - 1 + down, 1 + across:around.shape[1] - 1 + across]
                                  for down in (-1, 0, 1) for across in (-1, 0, 1)])
        filled = np.where(np.isfinite(filled), filled, near)
    return np.where(np.isfinite(filled), filled, rest)
