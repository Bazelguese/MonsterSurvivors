"""Post-processing degli sprite (pipeline del design, passo 3).

Da un concept di Midjourney (sfondo chiaro e uniforme) a uno sprite pronto:
ritaglio dello sfondo e delle ombre, riduzione alla palette fissa, riduzione
a 64 px senza colori sfumati, contorno di 1 px, anteprima su fondo scuro.

Uso:
    python3 tools/sprite_pipeline.py art/concept art/sprites

Serve Python 3 con Pillow e numpy. Le regole (dimensione, palette, soglie)
sono nelle costanti qui sotto e in art/palette.hex.
"""

import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
PALETTE_FILE = ROOT / "art" / "palette.hex"

SPRITE_SIZE = 64          # lato dello sprite finale (design: mostri 64x64)
MARGIN = 1                # spazio lasciato per il contorno
WORK_SIZE = 512           # risoluzione di lavoro per il ritaglio
BG_MIN_LUMA = 0.30        # sotto questa luminosita' un pixel non e' sfondo (contorno scuro)
BG_MAX_SAT = 0.35         # sopra questa saturazione un pixel non e' sfondo (colore vivo)
OUTLINE_GROW = 2          # di quanti pixel si ispessisce il contorno per chiuderne i buchi
HOLE_MAX_DIST = 14        # quanto un buco interno puo' scostarsi dal colore dello sfondo
HOLE_MIN_AREA = 0.002     # buchi interni piu' piccoli di questa frazione restano
HOLE_SAME_DIST = 6        # un pixel ha "il colore dello sfondo" se si scosta al massimo di tanto
HOLE_MIN_SAME = 0.35      # un buco interno e' sfondo se almeno questa frazione dei suoi pixel ha il colore dello sfondo
MIN_PART = 0.03           # pezzi staccati piu' piccoli di questa frazione del pezzo maggiore spariscono
MIN_COLOR_SHARE = 0.015   # colori usati da meno di questa frazione dello sprite vengono sostituiti
OUTLINE_HEX = "140c1c"    # colore del contorno (deve essere nella palette)
PREVIEW_GROUND = (24, 22, 30)
PREVIEW_ZOOM = 4


def load_palette() -> np.ndarray:
    rows = [l.strip() for l in PALETTE_FILE.read_text().splitlines() if l.strip()]
    return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in rows], dtype=np.float64)


def to_lab(rgb: np.ndarray) -> np.ndarray:
    c = rgb / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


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


def cut_out(rgb: np.ndarray) -> np.ndarray:
    """Restituisce la maschera della creatura (True = creatura)."""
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

    # Via i pezzi staccati piccoli (scintille, sassolini).
    fg = ~bg
    flabels, n = components(fg)
    if n:
        areas = np.bincount(flabels.ravel())[1:]
        keep = np.nonzero(areas >= MIN_PART * areas.max())[0] + 1
        fg = np.isin(flabels, keep)
    return fg


def process(path: Path, palette: np.ndarray, pal_lab: np.ndarray, outline_idx: int) -> Image.Image:
    img = Image.open(path).convert("RGB").resize((WORK_SIZE, WORK_SIZE), Image.NEAREST)
    rgb = np.asarray(img, dtype=np.float64)
    fg = cut_out(rgb)
    ys, xs = np.nonzero(fg)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgb, fg = rgb[y0:y1, x0:x1], fg[y0:y1, x0:x1]

    # Ogni pixel prende il colore della palette piu' vicino (a occhio umano).
    lab = to_lab(rgb)
    dist = ((lab[..., None, :] - pal_lab[None, None]) ** 2).sum(-1)
    idx = dist.argmin(-1)
    # I colori che compaiono pochissimo (puntini sparsi) vengono sostituiti dal piu' vicino tra quelli usati.
    share = np.bincount(idx[fg], minlength=len(palette)) / fg.sum()
    allowed = share >= MIN_COLOR_SHARE
    allowed[outline_idx] = True
    dist[..., ~allowed] = np.inf
    idx = dist.argmin(-1)

    # Riduzione a 64 px: ogni pixel finale prende il colore piu' frequente del suo blocco,
    # cosi' non nascono colori sfumati fuori palette.
    h, w = fg.shape
    inner = SPRITE_SIZE - 2 * MARGIN
    scale = inner / max(h, w)
    th, tw = max(1, round(h * scale)), max(1, round(w * scale))
    out_idx = np.full((th, tw), -1, dtype=np.int32)
    for ty in range(th):
        sy0, sy1 = int(ty * h / th), max(int((ty + 1) * h / th), int(ty * h / th) + 1)
        for tx in range(tw):
            sx0, sx1 = int(tx * w / tw), max(int((tx + 1) * w / tw), int(tx * w / tw) + 1)
            block_fg = fg[sy0:sy1, sx0:sx1]
            if block_fg.mean() < 0.5:
                continue
            out_idx[ty, tx] = np.bincount(idx[sy0:sy1, sx0:sx1][block_fg]).argmax()

    # Centrato in orizzontale, appoggiato in basso (i piedi a terra).
    canvas = np.full((SPRITE_SIZE, SPRITE_SIZE), -1, dtype=np.int32)
    oy = SPRITE_SIZE - MARGIN - th
    ox = (SPRITE_SIZE - tw) // 2
    canvas[oy:oy + th, ox:ox + tw] = out_idx

    # Contorno di 1 px dove manca: pixel vuoti accanto a un pixel pieno non di contorno.
    solid = canvas >= 0
    near = np.zeros_like(solid)
    body = solid & (canvas != outline_idx)
    near[1:] |= body[:-1]
    near[:-1] |= body[1:]
    near[:, 1:] |= body[:, :-1]
    near[:, :-1] |= body[:, 1:]
    canvas[near & ~solid] = outline_idx

    rgba = np.zeros((SPRITE_SIZE, SPRITE_SIZE, 4), dtype=np.uint8)
    filled = canvas >= 0
    rgba[filled, :3] = palette[canvas[filled]].astype(np.uint8)
    rgba[filled, 3] = 255
    return Image.fromarray(rgba, "RGBA")


def preview(sprites: list[tuple[str, Image.Image]]) -> Image.Image:
    z, pad, lab = SPRITE_SIZE * PREVIEW_ZOOM, 20, 18
    cols = 4
    rows = (len(sprites) + cols - 1) // cols
    cell_h = lab + z + 6 + SPRITE_SIZE + pad
    sheet = Image.new("RGB", (pad + cols * (z + pad), pad + rows * cell_h), PREVIEW_GROUND)
    d = ImageDraw.Draw(sheet)
    for i, (name, sp) in enumerate(sprites):
        x = pad + (i % cols) * (z + pad)
        y = pad + (i // cols) * cell_h
        d.text((x, y), name, fill=(220, 220, 230))
        big = sp.resize((z, z), Image.NEAREST)
        sheet.paste(big, (x, y + lab), big)
        sheet.paste(sp, (x, y + lab + z + 6), sp)
    return sheet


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
    palette = load_palette()
    pal_lab = to_lab(palette)
    outline_idx = [i for i, c in enumerate(palette) if "%02x%02x%02x" % tuple(int(v) for v in c) == OUTLINE_HEX][0]
    sprites = []
    for path in sorted(src.glob("*.png")):
        sprite = process(path, palette, pal_lab, outline_idx)
        sprite.save(dst / path.name)
        sprites.append((path.stem, sprite))
        print("fatto:", path.name)
    preview(sprites).save(dst / "_anteprima.png")
    palette_sheet(palette).save(dst / "_palette.png")
    print("anteprima:", dst / "_anteprima.png")


if __name__ == "__main__":
    main()
