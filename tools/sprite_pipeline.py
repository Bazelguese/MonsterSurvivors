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

Serve Python 3 con Pillow e numpy. Le soglie sono nelle costanti qui sotto;
art/palette.hex serve solo per l'immagine della palette (_palette.png).
"""

import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
PALETTE_FILE = ROOT / "art" / "palette.hex"

SPRITE_SIZE = 256         # lato dello sprite finale (deciso da Davide il 2026-12-01)
SCREEN_SIZE = 128         # grandezza di un mostro sullo schermo a 1920x1080, per l'anteprima
STAGE_SCALE = {"1": 0.7, "2": 1.0, "3": 1.4}  # grandezza degli stadi delle linee evolutive (segnaposto, vedi LINEE_EVOLUTIVE.md)
MARGIN = 2                # spazio lasciato attorno alla creatura
WORK_SIZE = 512           # risoluzione di lavoro per il ritaglio
BG_MIN_LUMA = 0.30        # sotto questa luminosita' un pixel non e' sfondo (contorno scuro)
BG_MAX_SAT = 0.35         # sopra questa saturazione un pixel non e' sfondo (colore vivo)
OUTLINE_GROW = 2          # di quanti pixel si ispessisce il contorno per chiuderne i buchi
HOLE_MAX_DIST = 14        # quanto un buco interno puo' scostarsi dal colore dello sfondo
HOLE_MIN_AREA = 0.002     # buchi interni piu' piccoli di questa frazione restano
HOLE_SAME_DIST = 6        # un pixel ha "il colore dello sfondo" se si scosta al massimo di tanto
HOLE_MIN_SAME = 0.35      # un buco interno e' sfondo se almeno questa frazione dei suoi pixel ha il colore dello sfondo
MIN_PART = 0.03           # pezzi staccati piu' piccoli di questa frazione del pezzo maggiore spariscono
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


def process(path: Path) -> Image.Image:
    full = Image.open(path).convert("RGB")
    small = full.resize((WORK_SIZE, WORK_SIZE), Image.NEAREST)
    fg = cut_out(np.asarray(small, dtype=np.float64))
    # La maschera trovata a 512 px torna alla grandezza dell'originale.
    mask = Image.fromarray((fg * 255).astype(np.uint8), "L").resize(full.size, Image.NEAREST)
    rgba = full.convert("RGBA")
    rgba.putalpha(mask)
    rgba = rgba.crop(mask.getbbox())

    # Riduzione liscia (Pillow tiene conto della trasparenza, niente aloni chiari sul bordo),
    # centrata in orizzontale e appoggiata in basso (i piedi a terra).
    w, h = rgba.size
    inner = SPRITE_SIZE - 2 * MARGIN
    scale = inner / max(w, h)
    tw, th = max(1, round(w * scale)), max(1, round(h * scale))
    rgba = rgba.resize((tw, th), Image.LANCZOS)
    canvas = Image.new("RGBA", (SPRITE_SIZE, SPRITE_SIZE), (0, 0, 0, 0))
    canvas.alpha_composite(rgba, ((SPRITE_SIZE - tw) // 2, SPRITE_SIZE - MARGIN - th))
    return canvas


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


def lines_preview(sprites: list[tuple[str, Image.Image]]) -> Image.Image | None:
    """Le linee evolutive (file che finiscono in _1, _2, _3): i tre stadi affiancati,
    alla grandezza relativa che hanno nel gioco, appoggiati alla stessa linea di terra."""
    lines: dict[str, dict[str, Image.Image]] = {}
    for name, sp in sprites:
        base, _, stage = name.rpartition("_")
        if stage in STAGE_SCALE:
            lines.setdefault(base, {})[stage] = sp
    lines = {k: v for k, v in lines.items() if len(v) > 1}
    if not lines:
        return None
    pad, lab = 20, 18
    big = round(SCREEN_SIZE * max(STAGE_SCALE.values()))
    row_w = sum(round(SCREEN_SIZE * f) for f in STAGE_SCALE.values()) + pad * len(STAGE_SCALE)
    sheet = Image.new("RGBA", (pad + row_w, pad + len(lines) * (lab + big + pad)), PREVIEW_GROUND + (255,))
    d = ImageDraw.Draw(sheet)
    for r, (base, stages) in enumerate(sorted(lines.items())):
        y = pad + r * (lab + big + pad)
        d.text((pad, y), base, fill=(220, 220, 230))
        x = pad
        for stage, f in STAGE_SCALE.items():
            size = round(SCREEN_SIZE * f)
            if stage in stages:
                sheet.alpha_composite(stages[stage].resize((size, size), Image.LANCZOS), (x, y + lab + big - size))
            x += size + pad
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
    sprites = []
    for path in sorted(src.glob("*.png")):
        sprite = process(path)
        sprite.save(dst / path.name)
        sprites.append((path.stem, sprite))
        print("fatto:", path.name)
    preview(sprites).save(dst / "_anteprima.png")
    lines = lines_preview(sprites)
    if lines is not None:
        lines.save(dst / "_linee.png")
        print("linee:", dst / "_linee.png")
    palette_sheet(load_palette()).save(dst / "_palette.png")
    print("anteprima:", dst / "_anteprima.png")


if __name__ == "__main__":
    main()
