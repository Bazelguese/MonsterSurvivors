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
board("tavola_1_fuori", "La cabina", "un pezzo strappato da un palazzo che non c'è", [
    ("conca_giorno", "1. Nella conca", "Tutto attorno è un paradiso. Lei no."),
    ("cabina_giorno", "2. Da vicino", "Mattoni veri, lamiere, fili. Attorno alla porta, fogli con creature disegnate e nessun nome."),
    ("strappo_giorno", "3. Il lato strappato", "La stanza accanto non c'è più: restano le piastrelle, il lavandino, la carta e una porta sul vuoto."),
    ("destra_notte", "4. L'altro lato, di notte", "In alto la luce calda di una casa. In basso, dietro le sbarre, qualcosa di verde."),
    ("porta_notte", "5. La porta", "I due anelli del legame a gesso, e i graffi: all'altezza di una creatura."),
    ("finestra_notte", "6. Alla finestra", "Di notte c'è qualcuno. Ha la tua sagoma.")], 2)
board("tavola_2_dentro", "Dietro la porta", "da fuori è una cabina; dentro, otto piani", [
    ("hub_su", "1. Appena entrati", "Il pozzo si stringe e si avvita salendo. In cima, dietro due reti, un pezzetto di cielo."),
    ("hub_gioco_centro", "2. Come lo vedresti giocando", "Il muro davanti sparisce. Fuoco, tombino, scala, e la portineria accanto alla porta."),
    ("hub_ovest", "3. Il passaggio", "Il muro sfondato porta alla via delle botteghe. Dall'altra parte, ai bagni."),
    ("hub_bagno", "4. Una stanza tagliata", "Il bagno verde. Sul muro accanto, giorni contati a gruppi di cinque."),
    ("hub_cella", "5. La cella", "Imbottita, vuota. Alla finestra di fianco c'è chi guarda."),
    ("hub_cappotti", "6. I cappotti stesi", "Vuoti, ognuno con la sciarpa. Uguali al suo. Sotto e dietro, le porte dei mondi.")], 2)


def wide(name, title, line, pic, crop, marks, cells):
    """Una veduta larga coi luoghi numerati, e sotto le inquadrature due a due."""
    board(name, title, line, cells, 2)
    low = Image.open(f"{ROOT}/docs/bozze/hub/{name}.jpg")
    top = Image.open(f"{SRC}/{pic}.png").convert("RGB").crop(crop)
    W = low.width - 80
    top = top.resize((W, round(W * top.height / top.width)), Image.LANCZOS)
    im = Image.new("RGB", (low.width, low.height + top.height + 40), (12, 12, 11))
    im.paste(low.crop((0, 0, low.width, 120)), (0, 0)); im.paste(top, (40, 128)); im.paste(low.crop((0, 120, low.width, low.height)), (0, 160 + top.height))
    d = ImageDraw.Draw(im); f = font(F + "rajdhani/Rajdhani-Bold.ttf", 40)
    for x, y, text in marks:
        w = d.textlength(text, font=f); px, py = 40 + x * W, 128 + y * top.height
        d.text((px - w / 2, py), text, font=f, fill=OCRA, stroke_width=4, stroke_fill=(12, 12, 11))
    im.save(f"{ROOT}/docs/bozze/hub/{name}.jpg", quality=88)


wide("tavola_3_hub", "L'hub intero", "tagliato davanti, come una casa di bambole: tre ali, per ora vuote", "hub_intero", (0, 90, 1920, 880),
     [(.17, .42, "La via"), (.525, .02, "Il pozzo"), (.83, .42, "I bagni")], [
    ("hub_gioco_via", "La via, giocando", "Quattro botteghe aperte, le altre hanno la saracinesca giù. La tavola è di tutti."),
    ("hub_via", "La via, da dentro", "Lanterne di carta, rete arrugginita, insegne con un disegno e mai una parola."),
    ("hub_banco", "I banchi", "La roba vecchia e la zuppa. Le luci sono accese, dietro non c'è nessuno."),
    ("hub_chiavi", "La portineria", "Accanto alla porta: una chiave per ogni porta del cortile. Tanti ganci sono vuoti."),
    ("hub_gioco_bagni", "I bagni, giocando", "Una vasca che fa luce da sotto, docce, armadietti, un ventilatore controluce."),
    ("hub_bagni", "I bagni, da dentro", "L'acqua è ferma, le lampade accese.")])
