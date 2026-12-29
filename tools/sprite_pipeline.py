"""Post-processing degli sprite (pipeline del design, passo 3).

Da un concept di Midjourney (sfondo chiaro e uniforme) a uno sprite pronto:
ritaglio dello sfondo, delle ombre e dei pezzetti staccati, riduzione liscia
a 256 px con i colori originali, anteprima su fondo scuro.

Deciso da Davide il 2026-12-01: gli sprite restano come li genera Midjourney.
Niente palette e niente pixel quadrati: riportare i colori alla palette
cambiava i colori (lilla in viola, rosa in rosa Corruzione) e la riduzione a
64 px cancellava occhi e dettagli. A 1920x1080 un mostro e' alto circa 128 px
sullo schermo: 256 px bastano anche per i 4K.

Uso:
    python3 tools/sprite_pipeline.py art/concept art/sprites
    python3 tools/sprite_pipeline.py art/concept/bozze art/sprites cactus_1 cactus_2 ...   (solo quelli nominati, senza rifare le anteprime)

Correzioni (tools/sprite_retouch.json): per alcune immagini, prima del ritaglio,
si cambiano dei colori (per esempio il rosso in rosa) o si cancella una parte;
e per le immagini con parti chiare quasi uguali allo sfondo si usa un ritaglio
"a colore". Le immagini di art/concept/ non vengono mai modificate.

Serve Python 3 con Pillow e numpy. Le soglie sono nelle costanti qui sotto;
art/palette.hex serve solo per l'immagine della palette (_palette.png).
"""

import json
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
PALETTE_FILE = ROOT / "art" / "palette.hex"
RETOUCH_FILE = ROOT / "tools" / "sprite_retouch.json"

SPRITE_SIZE = 256         # lato dello sprite finale (deciso da Davide il 2026-12-01)
SCREEN_SIZE = 128         # grandezza di un mostro sullo schermo a 1920x1080, per l'anteprima
STAGE_SCALE = {"1": 0.7, "2": 1.0, "3": 1.4}  # grandezza degli stadi delle linee evolutive (segnaposto, vedi LINEE_EVOLUTIVE.md)
MARGIN = 2                # spazio lasciato attorno alla creatura
# Contorno esterno uguale per tutti (deciso da Davide il 2026-12-04): il contorno che il disegno
# ha gia' diventa nero quasi puro e grosso uguale sullo schermo, misurato sullo scoiattolo 3
# (scelta B). OUTLINE_WIDTH e' in unita' del mondo di gioco: nello sprite diventa
# OUTLINE_WIDTH / sprite_size * 256 pixel, quindi gli stadi piccoli hanno nel disegno un bordo
# piu' grosso e sullo schermo sono tutti uguali.
OUTLINE_COLOR = (12, 10, 12)
OUTLINE_WIDTH = 0.0206
GAME_SIZE = {"1": 1.1, "2": 1.6, "3": 2.2}  # sprite_size degli stadi nei dati dei mostri
OUTLINE_ON = False        # spento finche' Davide non approva le prove del 2026-12-04
WORK_SIZE = 512           # risoluzione di lavoro per il ritaglio
BG_MIN_LUMA = 0.30        # sotto questa luminosita' un pixel non e' sfondo (contorno scuro)
BG_MAX_SAT = 0.35         # sopra questa saturazione un pixel non e' sfondo (colore vivo)
OUTLINE_GROW = 2          # di quanti pixel si ispessisce il contorno per chiuderne i buchi
HOLE_MAX_DIST = 14        # quanto un buco interno puo' scostarsi dal colore dello sfondo
HOLE_MIN_AREA = 0.002     # buchi interni piu' piccoli di questa frazione restano
HOLE_SAME_DIST = 6        # un pixel ha "il colore dello sfondo" se si scosta al massimo di tanto
HOLE_MIN_SAME = 0.35      # un buco interno e' sfondo se almeno questa frazione dei suoi pixel ha il colore dello sfondo
MIN_PART = 0.03           # pezzi staccati piu' piccoli di questa frazione del pezzo maggiore spariscono
BODY_MIN_DIST = 14        # una zona tolta come sfondo ma che se ne scosta di piu' puo' essere corpo (parti chiare senza contorno)
BODY_MIN_AREA = 40        # ... se e' grande almeno tanto (pixel a 512 px)
SHADOW_BAND = 0.12        # ... e se non arriva all'altezza dei piedi: li' e' l'ombra a terra
SHADOW_UNDER = 0.4        # ... e se sotto di lei c'e' corpo in almeno questa frazione delle sue colonne (sotto l'ombra non c'e' niente)
SMALL_HOLE_AREA = 50      # buchi chiusi piccoli (pixel a 512 px) col colore dello sfondo: sono sfondo
SMALL_HOLE_DIST = 4       # ... se in media si scostano dallo sfondo al massimo di tanto
EDGE_BAND = 10            # larghezza (pixel dell'originale) della fascia del bordo rifinita sull'immagine grande
EDGE_CLEAR = 12           # nella fascia, un pixel che si scosta dallo sfondo fino a tanto e' sfondo (trasparente)
EDGE_SOLID = 48           # ... da tanto in su e' creatura (pieno); in mezzo e' mezzo trasparente
POCKET_DIST = 10          # tasche di sfondo fra il contorno (fra due foglie): zone che in media si scostano dallo sfondo fino a tanto...
POCKET_RIM = 30           # ... contando anche la loro sfumatura verso il contorno (pixel fino a tanto)
POCKET_DARK = 0.6         # ... in una zona circondata per almeno questa frazione dal contorno scuro
POCKET_MIN = 12           # ... grande almeno tanto (pixel dell'originale)
HOLE_EDGE_DIST = 60       # attorno a quei buchi si toglie anche la sfumatura chiara che si scosta dallo sfondo fino a tanto
PREVIEW_GROUND = (24, 22, 30)


def load_palette() -> np.ndarray:
    rows = [l.strip() for l in PALETTE_FILE.read_text().splitlines() if l.strip()]
    return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in rows], dtype=np.float64)


def grow(mask: np.ndarray, steps: int) -> np.ndarray:
    """Allarga una maschera di `steps` pixel (8 vicini)."""
    m = mask.copy()
    for _ in range(steps):
        g = m.copy()
        g[1:] |= m[:-1]
        g[:-1] |= m[1:]
        g[:, 1:] |= m[:, :-1]
        g[:, :-1] |= m[:, 1:]
        g[1:, 1:] |= m[:-1, :-1]
        g[:-1, :-1] |= m[1:, 1:]
        g[1:, :-1] |= m[:-1, 1:]
        g[:-1, 1:] |= m[1:, :-1]
        m = g
    return m


def components(mask: np.ndarray) -> tuple[np.ndarray, int]:
    """Etichetta le zone collegate (8 vicini) di una maschera."""
    h, w = mask.shape
    labels = np.zeros((h, w), dtype=np.int32)
    n = 0
    for y0, x0 in zip(*np.nonzero(mask)):
        if labels[y0, x0]:
            continue
        n += 1
        labels[y0, x0] = n
        q = deque([(y0, x0)])
        while q:
            y, x = q.popleft()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not labels[ny, nx]:
                        labels[ny, nx] = n
                        q.append((ny, nx))
    return labels, n


def cut_out(rgb: np.ndarray, recover_body: bool = False, shadow_band: float = SHADOW_BAND,
            shadow_under: float = SHADOW_UNDER) -> np.ndarray:
    """Restituisce la maschera della creatura (True = creatura).
    recover_body: riprende le parti chiare senza contorno prese per sfondo (solo per le immagini
    indicate in sprite_retouch.json, perche' su altre riprenderebbe pezzi d'ombra e polvere)."""
    c = rgb / 255.0
    luma = c @ np.array([0.299, 0.587, 0.114])
    mx, mn = c.max(-1), c.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    bg_like = (luma > BG_MIN_LUMA) & (sat < BG_MAX_SAT)

    # Sfondo e ombre: le zone "da sfondo" che toccano il bordo dell'immagine. Il contorno scuro,
    # ispessito, fa da muro, cosi' lo sfondo non entra nella creatura dai buchi del contorno.
    wall = grow(luma <= BG_MIN_LUMA, OUTLINE_GROW)
    labels, _ = components(bg_like & ~wall)
    border = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    bg = np.isin(labels, border[border > 0])
    # Recupera la fascia di sfondo coperta dal muro, fino al contorno vero.
    for _ in range(OUTLINE_GROW):
        bg |= grow(bg, 1) & bg_like

    outer = bg.copy()  # lo sfondo attorno alla creatura, senza i buchi interni

    # Buchi interni (per esempio dentro una coda arrotolata) dello stesso colore dello sfondo.
    bg_color = np.median(rgb[bg], axis=0)
    total = rgb.shape[0] * rgb.shape[1]
    inner = bg_like & ~bg
    ilabels, n = components(inner)
    for i in range(1, n + 1):
        zone = ilabels == i
        if zone.sum() < HOLE_MIN_AREA * total:
            continue
        colors = rgb[zone]
        close = np.abs(np.median(colors, axis=0) - bg_color).max() <= HOLE_MAX_DIST
        same = (np.abs(colors - bg_color).max(axis=1) <= HOLE_SAME_DIST).mean()
        if close and same >= HOLE_MIN_SAME:
            bg |= zone

    fg = ~bg
    # Distanza di ogni pixel dal colore dello sfondo, su un'immagine ammorbidita (il rumore pesa meno).
    soft = np.asarray(Image.fromarray(rgb.astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)), dtype=np.float64)
    dist = np.sqrt(((soft - bg_color) ** 2).sum(-1))
    raw_dist = np.sqrt(((rgb - bg_color) ** 2).sum(-1))

    # Parti del corpo chiare e senza contorno (la cresta del lemure) prese per sfondo: sono le zone
    # tolte che si scostano dal colore dello sfondo, non toccano il bordo dell'immagine (aloni dello
    # sfondo) e non arrivano all'altezza dei piedi (l'ombra a terra).
    flabels, n = components(fg) if recover_body else (None, 0)
    if n:
        areas = np.bincount(flabels.ravel())[1:]
        rows = np.nonzero(flabels == areas.argmax() + 1)[0]
        top, feet = rows.min(), rows.max()
        unsure = outer & (dist > BODY_MIN_DIST)
        unsure &= ~grow(~unsure, 2)  # via le strisce sottili lungo il contorno
        ulabels, un = components(unsure)
        h, w = fg.shape
        body = np.zeros_like(fg)
        for i in range(1, un + 1):
            zone = ulabels == i
            if zone.sum() < BODY_MIN_AREA:
                continue
            ys, xs = np.nonzero(zone)
            if ys.min() == 0 or xs.min() == 0 or ys.max() == h - 1 or xs.max() == w - 1:
                continue
            if ys.max() >= feet - shadow_band * (feet - top):
                continue
            # L'ombra sta sotto la creatura: nelle sue colonne, sotto di lei, non c'e' piu' corpo.
            cols = np.unique(xs)
            low = np.array([ys[xs == x].max() for x in cols])
            under = np.array([fg[y + 1:, x].any() for x, y in zip(cols, low)])
            if under.mean() < shadow_under:
                continue
            body |= zone
        fg |= grow(body, 2) & bg & (dist > BODY_MIN_DIST / 2)

    # Buchi chiusi piccoli col colore dello sfondo (fra una zampa e la pancia): sono sfondo.
    hlabels, hn = components(fg & (dist < 2 * SMALL_HOLE_DIST))
    for i in range(1, hn + 1):
        zone = hlabels == i
        if zone.sum() >= SMALL_HOLE_AREA and dist[zone].mean() < SMALL_HOLE_DIST:
            # Anche la sfumatura chiara attorno al buco, fino al contorno scuro.
            for _ in range(OUTLINE_GROW + 1):
                zone |= grow(zone, 1) & bg_like & (raw_dist < HOLE_EDGE_DIST)
            fg &= ~zone

    # Via i pezzi staccati piccoli (scintille, sassolini).
    flabels, n = components(fg)
    if n:
        areas = np.bincount(flabels.ravel())[1:]
        keep = np.nonzero(areas >= MIN_PART * areas.max())[0] + 1
        fg = np.isin(flabels, keep)
    return fg


def rgb_to_hsv(rgb: np.ndarray) -> np.ndarray:
    """rgb 0..1 -> h in gradi (0..360), s e v 0..1."""
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.zeros_like(mx)
    m = d > 1e-9
    rc = m & (mx == r)
    gc = m & ~rc & (mx == g)
    bc = m & ~rc & ~gc
    h[rc] = ((g - b)[rc] / d[rc]) % 6
    h[gc] = (b - r)[gc] / d[gc] + 2
    h[bc] = (r - g)[bc] / d[bc] + 4
    s = np.where(mx > 0, d / np.maximum(mx, 1e-9), 0)
    return np.stack([h * 60, s, mx], -1)


def hsv_to_rgb(hsv: np.ndarray) -> np.ndarray:
    h, s, v = hsv[..., 0] / 60 % 6, hsv[..., 1], hsv[..., 2]
    i = np.floor(h).astype(int)
    f = h - i
    p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    out = np.zeros(hsv.shape)
    for k, (a, b, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        sel = i == k
        out[sel] = np.stack([a[sel], b[sel], c[sel]], -1)
    return out


def border_color(rgb: np.ndarray) -> np.ndarray:
    """Il colore dello sfondo: la mediana dei pixel lungo il bordo dell'immagine."""
    e = max(4, rgb.shape[0] // 50)
    edge = np.concatenate([rgb[:e].reshape(-1, 3), rgb[-e:].reshape(-1, 3),
                           rgb[:, :e].reshape(-1, 3), rgb[:, -e:].reshape(-1, 3)])
    return np.median(edge, axis=0)


def recolor(part: np.ndarray, op: dict) -> np.ndarray:
    """Cambia tinta, saturazione e luminosita' di un elenco di pixel hsv come dice op."""
    part = part.copy()
    if "set_hue" in op:
        part[:, 0] = op["set_hue"]
    if "set_sat" in op:
        part[:, 1] = op["set_sat"]
    part[:, 1] = np.clip(part[:, 1] * op.get("sat_mul", 1.0), 0, 1)
    part[:, 2] = np.clip(part[:, 2] * op.get("val_mul", 1.0) + op.get("val_add", 0.0), 0, 1)
    if "val_curve" in op:  # luminosita' rimappata per punti: [[prima, dopo], ...]
        xs, ys = zip(*op["val_curve"])
        part[:, 2] = np.interp(part[:, 2], xs, ys)
    return part


def grow_zones(sel: np.ndarray, points: list) -> np.ndarray:
    """Divide i pixel scelti in zone: ogni zona parte dal suo punto [x, y] (frazioni, spostato sul
    pixel scelto piu' vicino) e si allarga dentro la scelta; dove due zone si incontrano si fermano.
    Restituisce per ogni pixel il numero della zona, -1 se nessuna zona lo raggiunge."""
    h, w = sel.shape
    zone = np.full((h, w), -1, dtype=np.int32)
    ys, xs = np.nonzero(sel)
    q = deque()
    for k, (fx, fy) in enumerate(points):
        if not len(ys):
            break
        i = np.argmin((xs - fx * w) ** 2 + (ys - fy * h) ** 2)
        if zone[ys[i], xs[i]] < 0:
            zone[ys[i], xs[i]] = k
            q.append((ys[i], xs[i]))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < h and 0 <= nx < w and sel[ny, nx] and zone[ny, nx] < 0:
                zone[ny, nx] = zone[y, x]
                q.append((ny, nx))
    return zone


def retouch(full: Image.Image, ops: list[dict]) -> Image.Image:
    if not ops:
        return full
    """Applica le correzioni di colore di sprite_retouch.json (vedi la spiegazione nel file)."""
    rgb = np.asarray(full, dtype=np.float64) / 255
    hsv = rgb_to_hsv(rgb)
    bg = border_color(rgb)
    h, w = rgb.shape[:2]
    for op in ops:
        sel = np.ones((h, w), dtype=bool)
        if "hue" in op:
            lo, hi = op["hue"]
            sel &= (hsv[..., 0] >= lo) & (hsv[..., 0] <= hi) if lo <= hi else (hsv[..., 0] >= lo) | (hsv[..., 0] <= hi)
        for key, idx in (("sat", 1), ("val", 2)):
            if key in op:
                sel &= (hsv[..., idx] >= op[key][0]) & (hsv[..., idx] <= op[key][1])
        if "box" in op:
            x0, y0, x1, y1 = op["box"]
            box = np.zeros((h, w), dtype=bool)
            box[int(y0 * h):int(y1 * h), int(x0 * w):int(x1 * w)] = True
            sel &= box
        if "seed" in op:  # solo la zona collegata che contiene il punto seed [x, y] (frazioni)
            labels, _ = components(sel)
            sx, sy = op["seed"]
            ys, xs = np.nonzero(sel)  # il punto si sposta sul pixel scelto piu' vicino
            lab = labels[ys[i], xs[i]] if len(ys) and (i := np.argmin((xs - sx * w) ** 2 + (ys - sy * h) ** 2)) >= 0 else 0
            sel = (labels == lab) if lab else np.zeros((h, w), dtype=bool)
        if "away" in op:  # solo i pixel scelti lontani piu' di "away" pixel dalle parti colorate
            drawing = ~sel & (hsv[..., 1] >= op.get("away_sat", 0.2)) & (hsv[..., 2] >= 0.2)
            sel &= ~grow(drawing, op["away"])
        if "share" in op:  # tiene solo le zone collegate fatte almeno per "min" di un certo colore
            want = op["share"]
            labels, n = components(sel)
            like = np.ones((h, w), dtype=bool)
            if "hue" in want:
                lo, hi = want["hue"]
                like &= (hsv[..., 0] >= lo) & (hsv[..., 0] <= hi) if lo <= hi else (hsv[..., 0] >= lo) | (hsv[..., 0] <= hi)
            for key, idx in (("sat", 1), ("val", 2)):
                if key in want:
                    like &= (hsv[..., idx] >= want[key][0]) & (hsv[..., idx] <= want[key][1])
            size = np.bincount(labels.ravel(), minlength=n + 1)
            hits = np.bincount(labels[like].ravel(), minlength=n + 1)
            keep = hits >= want.get("min", 0.5) * np.maximum(size, 1)
            keep[0] = False
            sel = keep[labels]
        if "zones" in op:  # ogni pixel scelto prende il colore della zona il cui punto "at" lo raggiunge prima
            zone_of = grow_zones(sel, [z["at"] for z in op["zones"]])
            for k, z in enumerate(op["zones"]):
                zsel = zone_of == k
                if zsel.any():
                    part = recolor(hsv[zsel], z)
                    hsv[zsel] = part
                    rgb[zsel] = hsv_to_rgb(part[None])[0]
            continue
        if op.get("erase"):
            rgb[sel] = bg
            hsv[sel] = rgb_to_hsv(bg[None, None, :])[0, 0]
            continue
        part = recolor(hsv[sel], op)
        hsv[sel] = part
        rgb[sel] = hsv_to_rgb(part[None])[0]
    return Image.fromarray((np.clip(rgb, 0, 1) * 255).round().astype(np.uint8), "RGB")


def cut_by_color(full: Image.Image, threshold: float, erode: int) -> np.ndarray:
    """Ritaglio "a colore", per le immagini con parti chiare quasi uguali allo sfondo:
    e' sfondo tutto cio' che, partendo dal bordo, resta entro `threshold` dal suo colore
    (misurato su un'immagine ridotta e ammorbidita, cosi' il rumore pesa meno)."""
    small = full.resize((WORK_SIZE, WORK_SIZE), Image.BOX).filter(ImageFilter.GaussianBlur(1.2))
    a = np.asarray(small, dtype=np.float64)
    dist = np.sqrt(((a - border_color(a)) ** 2).sum(-1))
    labels, _ = components(dist < threshold)
    border = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    fg = ~np.isin(labels, border[border > 0])
    for _ in range(erode):
        fg &= ~grow(~fg, 1)
    flabels, n = components(fg)
    if n:
        areas = np.bincount(flabels.ravel())[1:]
        keep = np.nonzero(areas >= MIN_PART * areas.max())[0] + 1
        fg = np.isin(flabels, keep)
    return fg


def _zones(labels: np.ndarray, n: int) -> list[tuple[np.ndarray, np.ndarray]]:
    """Le coordinate dei pixel di ogni zona etichettata (1..n), in un solo passaggio."""
    ys, xs = np.nonzero(labels)
    order = np.argsort(labels[ys, xs], kind="stable")
    ys, xs = ys[order], xs[order]
    cuts = np.searchsorted(labels[ys, xs], np.arange(1, n + 2))
    return [(ys[cuts[i]:cuts[i + 1]], xs[cuts[i]:cuts[i + 1]]) for i in range(n)]


def refine_edge(shape: Image.Image, full: Image.Image, fg: np.ndarray, clear: list[dict] = (),
                soft: dict | None = None) -> Image.Image:
    """Riporta la maschera trovata a 512 px sull'immagine grande e ne rifinisce il bordo li':
    nella fascia del bordo ogni pixel e' trasparente, pieno o a meta' secondo quanto somiglia
    allo sfondo, e il colore dei pixel a meta' si ripulisce dallo sfondo (niente alone chiaro)."""
    work = np.asarray(shape.resize((WORK_SIZE, WORK_SIZE), Image.NEAREST), dtype=np.float64)
    big = np.asarray(shape, dtype=np.float64)
    bg = border_color(big)
    # La maschera si allarga di un pixel solo verso lo sfondo vero (non verso le ombre), cosi' la
    # rifinitura puo' riprendere il bordo del contorno tagliato a scalini.
    near_bg = ~fg & (np.sqrt(((work - bg) ** 2).sum(-1)) < 2 * EDGE_CLEAR)
    fg = fg | (grow(fg, 1) & near_bg)
    mask = Image.fromarray((fg * 255).astype(np.uint8), "L").resize(full.size, Image.NEAREST)
    inside = np.asarray(mask) > 0
    band = np.asarray(Image.fromarray(((~inside) * 255).astype(np.uint8), "L")
                      .filter(ImageFilter.MaxFilter(2 * EDGE_BAND + 1))) > 0
    dist = np.sqrt(((big - bg) ** 2).sum(-1))
    alpha = np.clip((dist - EDGE_CLEAR) / (EDGE_SOLID - EDGE_CLEAR), 0, 1)
    alpha = np.where(band, alpha, 1.0) * inside
    if soft:
        # Parti semitrasparenti fuori dal corpo (gli sbuffi di sabbia): ogni pixel e' un misto fra il
        # colore della parte e quello dello sfondo; la trasparenza e' quanta parte c'e' nel misto.
        part_color = np.median(big[~inside & (dist > soft.get("solid_dist", 40))], axis=0)
        towards = part_color - bg
        mix = np.clip(((big - bg) @ towards) / (towards @ towards), 0, 1)
        mix[mix < soft.get("min_alpha", 0.1)] = 0
        # Solo vicino al corpo: piu' lontano e' sfumatura dello sfondo, non sabbia.
        reach = soft.get("reach", 0.06) * max(inside.shape)
        small = Image.fromarray((inside * 255).astype(np.uint8), "L").resize((500, 500), Image.BOX)
        k = 2 * round(reach * 500 / max(inside.shape)) + 1
        near = np.asarray(small.filter(ImageFilter.MaxFilter(k)).resize(full.size, Image.NEAREST)) > 0
        mix *= near
        alpha = np.where(inside, alpha, mix)
    # Tasche di sfondo rimaste fra il contorno scuro (fra due foglie, fra le gambe): trasparenti.
    # Una parte chiara del corpo (piume, criniera) confina col resto del corpo, non solo col contorno.
    dark = (big @ np.array([0.299, 0.587, 0.114])) / 255 <= BG_MIN_LUMA
    # Le eccezioni "clear" di sprite_retouch.json tolgono anche le zone chiare indicate a mano
    # (quelle che non sono chiuse solo dal contorno): max_dist e, se c'e', il riquadro box.
    h, w = dist.shape
    labels, n = components((alpha > 0.5) & (dist < POCKET_RIM))
    for i, (ys, xs) in enumerate(_zones(labels, n)):
        if len(ys) < POCKET_MIN:
            continue
        mean = dist[ys, xs].mean()
        cy, cx = ys.mean() / h, xs.mean() / w
        forced = any(mean < c["max_dist"] and ("box" not in c or (c["box"][0] <= cx <= c["box"][2]
                     and c["box"][1] <= cy <= c["box"][3])) for c in clear)
        if mean >= POCKET_DIST and not forced:
            continue
        y0, y1, x0, x1 = max(ys.min() - 4, 0), ys.max() + 5, max(xs.min() - 4, 0), xs.max() + 5
        zone = labels[y0:y1, x0:x1] == i + 1
        ring = grow(zone, 3) & ~zone & (alpha[y0:y1, x0:x1] > 0.5)
        if forced or (ring.any() and dark[y0:y1, x0:x1][ring].mean() >= POCKET_DARK):
            around = grow(zone, 3)
            soft = np.clip((dist[y0:y1, x0:x1] - EDGE_CLEAR) / (EDGE_SOLID - EDGE_CLEAR), 0, 1)
            alpha[y0:y1, x0:x1] = np.where(around, np.minimum(alpha[y0:y1, x0:x1], soft), alpha[y0:y1, x0:x1])
    color = np.asarray(full, dtype=np.float64)
    part = (alpha > 0) & (alpha < 1)
    a = alpha[part][:, None]
    color[part] = np.clip((color[part] - (1 - a) * bg) / a, 0, 255)
    out = np.dstack([color, alpha * 255]).round().astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def fill_from_neighbors(rgba: Image.Image, op: dict) -> Image.Image:
    """Ripara i puntini chiari rimasti dentro una creatura (riflessi o sfondo fra rami fitti) e i
    bordi sporchi delle tasche tolte: nel riquadro box, ogni pixel chiaro e poco saturo (sat sotto
    max_sat, val sopra min_val) e ogni pixel mezzo trasparente non scuro e poco saturo (sat sotto
    rim_sat, val sopra rim_val) prende il colore medio dei vicini buoni, come se il disegno continuasse.
    La trasparenza resta com'e'; il contorno scuro non si tocca."""
    a = np.asarray(rgba, dtype=np.float64)
    rgb, alpha = a[..., :3], a[..., 3] / 255
    hsv = rgb_to_hsv(rgb / 255)
    h, w = alpha.shape
    box = np.zeros((h, w), dtype=bool)
    x0, y0, x1, y1 = op.get("box", [0, 0, 1, 1])
    box[int(y0 * h):int(y1 * h), int(x0 * w):int(x1 * w)] = True
    light = (hsv[..., 1] < op.get("max_sat", 0.15)) & (hsv[..., 2] > op.get("min_val", 0.7))
    rim = (alpha < 0.99) & (hsv[..., 1] < op.get("rim_sat", 0.3)) & (hsv[..., 2] > op.get("rim_val", 0.35))
    todo = box & (alpha > 0) & (light | rim)
    good = (alpha >= 0.99) & ~todo & ~light
    color = rgb.copy()
    for _ in range(op.get("steps", 60)):
        if not todo.any():
            break
        total = np.zeros_like(color)
        count = np.zeros((h, w))
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            g = np.roll(good, (dy, dx), axis=(0, 1))
            total += np.roll(color, (dy, dx), axis=(0, 1)) * g[..., None]
            count += g
        ready = todo & (count > 0)
        color[ready] = total[ready] / count[ready][:, None]
        good |= ready
        todo &= ~ready
    if "solid_from" in op:
        # I pixel mezzo trasparenti scelti, sul fondo scuro, sembrano macchie grigie: diventano
        # pieni (dalla soglia in su) o del tutto trasparenti (sotto).
        part = box & rim
        alpha[part] = (alpha[part] >= op["solid_from"]).astype(np.float64)
    out = np.dstack([color, alpha * 255]).round().astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def keep_light(rgba: Image.Image, full: Image.Image, zone: list) -> Image.Image:
    """Dentro il rettangolo zone (x0, y0, x1, y1, pixel dell'originale) e' creatura tutto cio' che si scosta dallo
    sfondo: riprende le parti quasi bianche prese per sfondo, come il cuore delle scintille di Ampero."""
    x0, y0, x1, y1 = zone
    out = np.array(rgba)
    seen = np.asarray(full, dtype=np.float64)
    dist = np.sqrt(((seen - border_color(seen)) ** 2).sum(-1))[y0:y1, x0:x1]
    solid = np.clip((dist - EDGE_CLEAR) / (EDGE_SOLID - EDGE_CLEAR), 0, 1) * 255
    part = out[y0:y1, x0:x1]
    more = solid > part[..., 3]
    part[more, :3] = seen[y0:y1, x0:x1][more]
    part[more, 3] = solid[more]
    return Image.fromarray(out)


def process(path: Path, rules: dict) -> Image.Image:
    original = Image.open(path).convert("RGB")
    ops = rules.get("colors", [])
    # Il ritaglio si decide sull'originale (con le sole cancellazioni): cosi' un colore
    # schiarito che somiglia allo sfondo non viene tolto insieme a lui.
    shape = retouch(original, [op for op in ops if op.get("erase")])
    full = retouch(original, ops)
    cut = rules.get("cut")
    if cut and cut.get("mode") == "color":
        fg = cut_by_color(shape, cut.get("threshold", 6), cut.get("erode", 1))
    else:
        small = shape.resize((WORK_SIZE, WORK_SIZE), Image.NEAREST)
        cut = cut or {}
        fg = cut_out(np.asarray(small, dtype=np.float64), bool(cut.get("recover_body")),
                     cut.get("shadow_band", SHADOW_BAND), cut.get("shadow_under", SHADOW_UNDER))
    rgba = refine_edge(shape, full, fg, rules.get("clear", []), rules.get("soft"))
    for zone in rules.get("keep", []):
        rgba = keep_light(rgba, full, zone)
    for op in rules.get("fill", []):
        rgba = fill_from_neighbors(rgba, op)
    if "thin_outline" in rules:
        rgba = thin_outline(rgba, rules["thin_outline"])
    rgba = rgba.crop(rgba.getchannel("A").getbbox())
    stage = path.stem[-1]
    if stage in GAME_SIZE and rules.get("outline", OUTLINE_ON):
        size = GAME_SIZE[stage] * rules.get("stage_scale", STAGE_SCALE[stage]) / STAGE_SCALE[stage]
        texels = OUTLINE_WIDTH / size * SPRITE_SIZE
        rgba = uniform_outline(rgba, texels * max(rgba.size) / (SPRITE_SIZE - 2 * MARGIN))

    # Riduzione liscia (Pillow tiene conto della trasparenza, niente aloni chiari sul bordo),
    # centrata in orizzontale e appoggiata in basso (i piedi a terra).
    w, h = rgba.size
    inner = SPRITE_SIZE - 2 * MARGIN
    scale = inner / max(w, h)
    tw, th = max(1, round(w * scale)), max(1, round(h * scale))
    rgba = rgba.resize((tw, th), Image.LANCZOS)
    canvas = Image.new("RGBA", (SPRITE_SIZE, SPRITE_SIZE), (0, 0, 0, 0))
    canvas.alpha_composite(rgba, ((SPRITE_SIZE - tw) // 2, SPRITE_SIZE - MARGIN - th))
    if "pixelate" in rules:
        canvas = pixelate(canvas, rules["pixelate"])
    return canvas


def _grow(mask: np.ndarray, k: int) -> np.ndarray:
    """Un passo di allargamento di una maschera: a croce nei passi pari, a quadrato nei dispari
    (alternati danno un bordo quasi tondo)."""
    pad = np.pad(mask, 1)
    grown = mask | pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    if k % 2:
        grown |= pad[:-2, :-2] | pad[:-2, 2:] | pad[2:, :-2] | pad[2:, 2:]
    return grown


def _steps_from(seeds: np.ndarray, reach: int, allowed: np.ndarray | None = None) -> np.ndarray:
    """Per ogni pixel, a quanti passi sta dai pixel di seeds camminando solo dentro allowed
    (oltre reach, o se non ci si arriva: un numero enorme)."""
    far = 1 << 30
    dist = np.full(seeds.shape, far)
    dist[seeds] = 0
    reached = seeds.copy()
    for k in range(1, reach + 1):
        grown = _grow(reached, k)
        if allowed is not None:
            grown &= allowed | reached
        new = grown & ~reached
        if not new.any():
            break
        dist[new] = k
        reached |= new
    return dist


def uniform_outline(im: Image.Image, width: float) -> Image.Image:
    """Rende il contorno esterno che il disegno ha gia' nero (OUTLINE_COLOR) e grosso width pixel
    di questa immagine. Non inventa colori e non tocca l'interno: dove il contorno vecchio e' piu'
    grosso se ne tolgono i pixel di fuori (la sagoma si restringe di poco), dove e' piu' sottile si
    aggiunge nero fuori dal bordo (la sagoma si allarga di poco). Dove il bordo del disegno non ha
    contorno (fiamme, scie, fulmini) resta tutto com'e' (Davide, 2026-12-04)."""
    a = np.asarray(im.convert("RGBA")).astype(np.float64)
    rgb, alpha = a[..., :3], a[..., 3]
    solid = alpha >= 128
    big = 1 << 29
    wpx = max(1, int(round(width)))
    # Il fuori vero: il trasparente collegato al bordo dell'immagine (non i buchini interni).
    flood = Image.fromarray(np.pad(~solid, 1, constant_values=True).astype(np.uint8) * 255, "L").copy()
    ImageDraw.floodfill(flood, (0, 0), 128)
    outside = np.asarray(flood)[1:-1, 1:-1] == 128
    # Il colore del contorno vecchio: la mediana dei pixel pieni sul bordo; un pixel e' contorno
    # se gli somiglia (piu' stretti per i contorni neri, che sono vicini al pelo scuro).
    ring = solid & _grow(outside, 1)
    d_edge = _steps_from(outside, wpx)
    inner_ring = solid & (d_edge >= 2) & (d_edge <= max(3, wpx // 3))  # il primo pixel e' sfumato
    edge_color = np.median(rgb[inner_ring if inner_ring.any() else ring], axis=0)
    tol = 18 + 0.4 * edge_color.max()
    like = solid & (np.sqrt(((rgb - edge_color) ** 2).sum(-1)) < tol)
    # Il contorno vecchio: i pixel simili collegati al fuori, fino a 4 volte width dentro (si
    # passa anche per i due pixel sfumati del bordo, che non somigliano a niente), piu' i pixel
    # sfumati attaccati a lui.
    fringe = solid & (d_edge <= 2)
    d_out = _steps_from(outside, 4 * wpx, like | fringe)
    core = like & (d_out < big)
    old = core | (fringe & (d_out < big) & _grow(_grow(core, 1), 2))
    d_in = _steps_from(solid & ~old, 4 * wpx, old)
    edge_old = old & ring
    if edge_old.sum() < 0.2 * ring.sum():
        return im  # il disegno non ha un contorno: non si tocca
    # Grossezza tipica del contorno vecchio; le parti scure piu' profonde (motori, pelo nero) non
    # sono contorno: se ne considera solo la fascia di fuori.
    typical = np.median(np.minimum(d_in[edge_old], 4 * wpx))
    cap = max(wpx, 1.3 * typical)
    old &= d_out <= cap
    # Si tocca solo dove il bordo e' davvero contornato tutto attorno (almeno 6 pixel su 10 del
    # bordo li' vicino), non i puntini scuri sparsi (l'orlo delle fiamme, le scintille).
    def share(mask: np.ndarray) -> np.ndarray:
        img = Image.fromarray(mask.astype(np.uint8) * 255, "L").filter(ImageFilter.BoxBlur(int(cap) + wpx))
        return np.asarray(img, np.float64)
    outlined = share(edge_old) >= 0.6 * np.maximum(share(ring), 1e-6)
    # E non le parti sottili (scintille, antenne, fili): dove non ci sta un cerchio largo quanto il
    # contorno nuovo, il disegno resta com'e'.
    empty = ~solid
    for k in range(wpx):
        empty = _grow(empty, k)
    wide = ~empty
    for k in range(wpx + 1):
        wide = _grow(wide, k)
    old &= outlined & wide
    d_in = _steps_from(solid & ~old, int(cap) + 2, old)
    has_body = d_in < big  # contorno con del corpo dietro (non un pezzetto tutto scuro)
    remove = old & has_body & (d_in > wpx)
    keep = old & ~remove
    out = a.copy()
    out[remove, 3] = 0
    out[keep, :3] = OUTLINE_COLOR
    # Dove il contorno vecchio era piu' sottile: nero in piu' fuori dal bordo, quanto manca.
    # Quanto aggiungere si decide sulla grossezza tipica (non pixel per pixel, che darebbe un bordo
    # a scatti); i fili scuri sottilissimi (l'orlo delle fiamme) non sono contorno e non crescono.
    budget = np.full(solid.shape, -1.0)
    edge_keep = keep & (d_out == 1)
    grows = edge_keep & (np.minimum(d_in, wpx) >= 0.4 * min(wpx, typical))
    budget[grows] = max(0, round(wpx - min(typical, wpx)))
    for k in range(1, wpx + 1):
        pad = np.pad(budget, 1, constant_values=-1.0)
        near = np.maximum.reduce([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]])
        if k % 2:
            near = np.maximum.reduce([near, pad[:-2, :-2], pad[:-2, 2:], pad[2:, :-2], pad[2:, 2:]])
        step = outside & (budget < 0) & (near >= 1)
        budget[step] = near[step] - 1
    added = outside & (budget >= 0) & ~edge_keep
    out[added, :3] = OUTLINE_COLOR
    out[added, 3] = 255
    # Il bordo sfumato attaccato al contorno (i pixel mezzo trasparenti) diventa nero anche lui.
    rim = outside & ~added & (alpha > 0) & _grow(keep | added, 1) & ~_grow(solid & ~old, 2)
    out[rim, :3] = OUTLINE_COLOR
    return Image.fromarray(out.round().astype(np.uint8), "RGBA")


def thin_outline(im: Image.Image, op: dict) -> Image.Image:
    """Assottiglia il contorno scuro dall'esterno, sull'immagine grande prima di rimpicciolirla
    (cosi' il nuovo bordo resta liscio): i pixel scuri (canale piu' alto sotto op["max_val"])
    entro op["px"] pixel dal trasparente diventano trasparenti."""
    a = np.asarray(im.convert("RGBA")).copy()
    px, max_val = op["px"], op.get("max_val", 40)
    solid = a[..., 3] >= 128
    dark = a[..., :3].max(-1) < max_val
    # Distanza dal trasparente: passi alterni a croce e a quadrato, per un bordo quasi tondo.
    near = ~solid
    for k in range(px):
        pad = np.pad(near, 1)
        grown = near | pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
        if k % 2:
            grown |= pad[:-2, :-2] | pad[:-2, 2:] | pad[2:, :-2] | pad[2:, 2:]
        near = grown
    remove = near & solid & dark
    a[remove, 3] = 0
    # I pixel mezzo trasparenti rimasti fuori dal nuovo bordo (non toccano piu' nulla di pieno) se ne vanno.
    pad = np.pad(solid & ~remove, 1)
    touching = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    a[~solid & ~touching, 3] = 0
    return Image.fromarray(a, "RGBA")


def pixelate(im: Image.Image, op: dict) -> Image.Image:
    """Rende a pixel uno sprite disegnato liscio, con quadretti grandi come quelli dei fratelli
    (op["cells"] quadretti sul lato dello sprite). Ogni quadretto prende il colore piu' presente
    (niente medie, quindi niente sfocatura); se almeno dark_share e' scuro prende lo scuro, cosi'
    contorni, pupille e bocche restano; i quadretti sul bordo della sagoma diventano contorno."""
    colors, dark_share, dark_val = op.get("colors", 32), op.get("dark_share", 0.3), op.get("dark_val", 60)
    a = np.asarray(im.convert("RGBA"))
    h, w = a.shape[:2]
    opaque = a[..., 3] >= 128
    pal = Image.fromarray(a[..., :3]).quantize(colors, method=Image.Quantize.MEDIANCUT)
    idx = np.asarray(pal)
    palette = np.array(pal.getpalette()[:colors * 3]).reshape(-1, 3)
    dark = palette.max(1) < dark_val
    n = op["cells"]
    xs = np.linspace(0, w, n + 1).round().astype(int)
    ys = np.linspace(0, h, n + 1).round().astype(int)
    grid = np.full((n, n), -1)
    for j in range(n):
        for i in range(n):
            m = opaque[ys[j]:ys[j + 1], xs[i]:xs[i + 1]]
            if m.mean() < 0.5:
                continue
            count = np.bincount(idx[ys[j]:ys[j + 1], xs[i]:xs[i + 1]][m], minlength=colors)
            dark_count = count * dark
            grid[j, i] = dark_count.argmax() if dark_count.sum() >= dark_share * m.sum() else count.argmax()
    filled = grid >= 0
    pad = np.pad(filled, 1)
    border = filled & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    grid[border] = np.where(dark[grid[border]], grid[border], palette.max(1).argmin())
    out = np.zeros((h, w, 4), np.uint8)
    for j in range(n):
        for i in range(n):
            if grid[j, i] >= 0:
                out[ys[j]:ys[j + 1], xs[i]:xs[i + 1], :3] = palette[grid[j, i]]
                out[ys[j]:ys[j + 1], xs[i]:xs[i + 1], 3] = 255
    return Image.fromarray(out, "RGBA")


def preview(sprites: list[tuple[str, Image.Image]]) -> Image.Image:
    """Ogni sprite com'e' (256 px) e alla grandezza che ha sullo schermo a 1080p (128 px)."""
    z, pad, lab = SPRITE_SIZE, 20, 18
    cols = 4
    rows = (len(sprites) + cols - 1) // cols
    cell_h = lab + z + 6 + SCREEN_SIZE + pad
    sheet = Image.new("RGBA", (pad + cols * (z + pad), pad + rows * cell_h), PREVIEW_GROUND + (255,))
    d = ImageDraw.Draw(sheet)
    for i, (name, sp) in enumerate(sprites):
        x = pad + (i % cols) * (z + pad)
        y = pad + (i // cols) * cell_h
        d.text((x, y), name, fill=(220, 220, 230))
        sheet.alpha_composite(sp, (x, y + lab))
        sheet.alpha_composite(sp.resize((SCREEN_SIZE, SCREEN_SIZE), Image.LANCZOS), (x, y + lab + z + 6))
    return sheet.convert("RGB")


def lines_preview(sprites: list[tuple[str, Image.Image]], rules: dict | None = None) -> Image.Image | None:
    """Le linee evolutive (file che finiscono in _1, _2, _3): i tre stadi affiancati,
    alla grandezza relativa che hanno nel gioco, appoggiati alla stessa linea di terra.
    Uno sprite puo' avere una grandezza sua (stage_scale in sprite_retouch.json), per le
    creature la cui sagoma riempie il riquadro in modo diverso (ali aperte)."""
    rules = rules or {}
    lines: dict[str, dict[str, Image.Image]] = {}
    for name, sp in sprites:
        base, _, stage = name.rpartition("_")
        if stage in STAGE_SCALE:
            lines.setdefault(base, {})[stage] = sp

    def scale(base: str, stage: str) -> float:
        return rules.get(f"{base}_{stage}", {}).get("stage_scale", STAGE_SCALE[stage])

    lines = {k: v for k, v in lines.items() if len(v) > 1}
    if not lines:
        return None
    pad, lab = 20, 18
    cols = {s: max(round(SCREEN_SIZE * scale(b, s)) for b in lines) for s in STAGE_SCALE}
    big = max(cols.values())
    row_w = sum(cols.values()) + pad * len(STAGE_SCALE)
    sheet = Image.new("RGBA", (pad + row_w, pad + len(lines) * (lab + big + pad)), PREVIEW_GROUND + (255,))
    d = ImageDraw.Draw(sheet)
    for r, (base, stages) in enumerate(sorted(lines.items())):
        y = pad + r * (lab + big + pad)
        d.text((pad, y), base, fill=(220, 220, 230))
        x = pad
        for stage in STAGE_SCALE:
            size = round(SCREEN_SIZE * scale(base, stage))
            if stage in stages:
                sheet.alpha_composite(stages[stage].resize((size, size), Image.LANCZOS), (x, y + lab + big - size))
            x += cols[stage] + pad
    return sheet.convert("RGB")


PALETTE_GROUPS = ["Fuoco", "Acqua", "Terra", "Natura", "Aria", "Fulmine", "Metallo", "Corruzione", "Orda (viola)", "Neutri"]


def palette_sheet(palette: np.ndarray) -> Image.Image:
    """Immagine della palette: una riga per gruppo (3 toni per elemento, poi i neutri)."""
    sw, lab_w, pad = 32, 110, 8
    rows = [palette[i:i + 3] for i in range(0, 27, 3)] + [palette[27:]]
    width = lab_w + max(len(r) for r in rows) * (sw + 4) + pad
    sheet = Image.new("RGB", (width, pad + len(rows) * (sw + 4)), PREVIEW_GROUND)
    d = ImageDraw.Draw(sheet)
    for r, (name, colors) in enumerate(zip(PALETTE_GROUPS, rows)):
        y = pad + r * (sw + 4)
        d.text((pad, y + 10), name, fill=(220, 220, 230))
        for c, col in enumerate(colors):
            x = lab_w + c * (sw + 4)
            d.rectangle([x, y, x + sw, y + sw], fill=tuple(int(v) for v in col))
    return sheet


def main() -> None:
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    dst.mkdir(parents=True, exist_ok=True)
    all_rules = json.loads(RETOUCH_FILE.read_text()) if RETOUCH_FILE.exists() else {}
    only = set(sys.argv[3:])  # facoltativo: rifai solo questi file (nomi senza .png)
    if src.name == "bozze":
        # Le linee 40-50 (Davide, 2026-12-28: "vanno bene cosi' come sono") stanno li', qualcuna in webp.
        for path in sorted(p for p in src.iterdir() if p.stem in only):
            process(path, all_rules.get(path.stem, {})).save(dst / f"{path.stem}.png")
            print("fatto:", path.stem)
        return
    sprites = []
    for path in sorted(src.glob("*.png")):
        if only and path.stem not in only:
            sprite = Image.open(dst / path.name).convert("RGBA") if (dst / path.name).exists() else process(path, all_rules.get(path.stem, {}))
            sprites.append((path.stem, sprite))
            continue
        sprite = process(path, all_rules.get(path.stem, {}))
        sprite.save(dst / path.name)
        sprites.append((path.stem, sprite))
        print("fatto:", path.name)
    preview(sprites).save(dst / "_anteprima.png")
    lines = lines_preview(sprites, all_rules)
    if lines is not None:
        lines.save(dst / "_linee.png")
        print("linee:", dst / "_linee.png")
    palette_sheet(load_palette()).save(dst / "_palette.png")
    print("anteprima:", dst / "_anteprima.png")


if __name__ == "__main__":
    main()
