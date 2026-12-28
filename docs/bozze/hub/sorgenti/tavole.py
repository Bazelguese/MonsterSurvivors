# Monta le tavole dell'hub dalle foto di hub.gd: python3 tavole.py <cartella delle foto> <radice del progetto>
import sys
from PIL import Image, ImageDraw, ImageFont
SRC, ROOT = sys.argv[1], sys.argv[2]
F = ROOT + "/art/fonts/"
# Serve: pip install fonttools brotli (il carattere gotico è compresso).
import io
from fontTools.ttLib import TTFont
_f = TTFont(F + "grenze_gotisch/GrenzeGotisch-Bold.woff2"); _f.flavor = None; _b = io.BytesIO(); _f.save(_b)
GOTH = _b
def font(p, s, w=None):
    if hasattr(p, "seek"): p = io.BytesIO(p.getvalue())
    f = ImageFont.truetype(p, s)
    if w:
        try: f.set_variation_by_axes([w])
        except Exception: pass
    return f
BONE, DIM, OCRA = (239, 230, 208), (168, 160, 142), (224, 146, 56)
def board(name, title, line, cells, cols):
    w = 1600 if cols == 1 else 1180
    h = w * 9 // 16
    M, G, CAP = 40, 40, 108
    rows = (len(cells) + cols - 1) // cols
    W = M * 2 + w * cols + G * (cols - 1)
    H = 150 + rows * (h + CAP) + 20
    im = Image.new("RGB", (W, H), (12, 12, 11)); d = ImageDraw.Draw(im)
    d.text((M, 22), title, font=font(GOTH, 68, 600), fill=BONE)
    tw = d.textlength(title, font=font(GOTH, 68, 600))
    d.text((M + tw + 28, 56), line, font=font(F + "rajdhani/Rajdhani-SemiBold.ttf", 32), fill=DIM)
    for k, (pic, head, text) in enumerate(cells):
        x = M + (k % cols) * (w + G); y = 128 + (k // cols) * (h + CAP)
        im.paste(Image.open(f"{SRC}/{pic}.png").convert("RGB").resize((w, h), Image.LANCZOS), (x, y))
        d.text((x, y + h + 10), head, font=font(F + "rajdhani/Rajdhani-Bold.ttf", 36), fill=OCRA)
        d.text((x, y + h + 50), text, font=font(F + "rajdhani/Rajdhani-SemiBold.ttf", 29), fill=BONE)
    im.save(f"{ROOT}/docs/bozze/hub/{name}.jpg", quality=90)
board("tavola_1_fuori", "La conca", "l'unico posto bello del gioco, con una cosa sbagliata in mezzo", [
    ("conca_giorno", "1. Di giorno", "Le creature che hai preso vivono qui. La cabina non c'entra niente."),
    ("conca_notte", "2. Di notte", "Lo stesso posto: l'unica luce è la sua finestra."),
    ("cabina_giorno", "3. La cabina, da vicino", "Mattoni, lamiera, cavi che escono dalla conca. La porta è arancione."),
    ("cabina_notte", "4. Alla finestra", "Il domatore è fuori. Allora chi c'è dentro?")], 2)
board("tavola_2_dentro", "Dietro la porta", "due modi di essere enorme: ogni porta è un mondo", [
    ("corridoio", "A. Il corridoio", "Non finisce. Il mondo si riconosce da quello che esce da sotto la porta: erba, sabbia, acqua, radici, braci."),
    ("cortile", "B. Il cortile", "Un pozzo di palazzi. Le porte stanno sui ballatoi e la squadra aspetta in fondo, sotto il lampione.")], 1)
