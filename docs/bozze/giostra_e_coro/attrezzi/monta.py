"""python3 monta.py coro|giostra : fotogrammi + didascalie + suono = filmato"""
import sys, subprocess
from PIL import Image, ImageDraw, ImageFont
F = "/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-%s.ttf"; big = ImageFont.truetype(F % "Bold", 34); small = ImageFont.truetype(F % "SemiBold", 24)
C = dict(
 coro=[(.6, 5.5, "Il Coro", "Tante maschere, la stessa faccia. Da qualunque parte lo guardi, guarda te."),
  (5.7, 9.6, "Si voltano", "Tutte nello stesso istante, verso chi stanno per colpire. Una è sempre in ritardo."),
  (9.9, 13.5, "Canone", "Cantano a gruppi: uno, due, tre. Ogni voce è un colpo."),
  (13.9, 20.1, "Abbraccio", "Si mettono attorno a uno dei tuoi, a un palmo dal muso."),
  (20.5, 25.7, "Metà vita", "Il corpo cade vuoto. Era pieno di facce."),
  (26.6, 31.9, "Il volto", "Chi mostra la faccia fa la pelle, chi mostra la schiena fa il buio. Voltandosi, cambia espressione."),
  (32.3, 34.5, "Il volto", "Dopo aver colpito, sorride."),
  (34.8, 39.1, "La fine", "Smettono di guardarti, una alla volta. L'ultima è quella in ritardo.")],
 giostra=[(.6, 5.4, "La Giostra", "I corpi vanno in tondo, le teste no. E un palo è senza nessuno."),
  (5.8, 9.9, "Cammina", "Tre passi da granchio, senza smettere di girare. La musica va alla velocità del giro."),
  (10.2, 15.2, "Galoppo", "Una si stacca col suo palo. Poi torna al suo posto all'indietro, guardandoti."),
  (15.6, 18.2, "Tre lampade", "Se ne accende una per giro. Quando sono tre..."),
  (18.4, 20.8, "Tutti in carrozza", "...colpisce tutti."),
  (21.0, 26.3, "Il posto vuoto", "Quando un tuo mostro va a terra, il posto vuoto non è più vuoto."),
  (26.7, 28.0, "Metà vita", "Si ferma. Per la prima volta non ti guardano."),
  (28.6, 33.8, "Metà vita", "Riparte al contrario. E anche la musica."),
  (35.4, 42.2, "La fine", "Un ultimo giro, piano. Poi le teste, finalmente, guardano avanti.")])
w = sys.argv[1]; N = 43 * 24
p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1280x720", "-r", "24", "-i", "-", "-i", "s_%s.wav" % w, "-c:v", "libx264", "-crf", "27", "-preset", "slow", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", "v_%s.mp4" % w], stdin=subprocess.PIPE)
shade = Image.new("L", (1, 150)); [shade.putpixel((0, y), int(190 * (y / 149) ** .8)) for y in range(150)]; shade = shade.resize((1280, 150)); black = Image.new("RGB", (1280, 150), (6, 4, 12))
for i in range(N):
    im = Image.open("an/%s_%05d.jpg" % (w, i)).convert("RGB"); t = i / 24
    for a, b, title, text in C[w]:
        if a <= t <= b:
            k = min(1, (t - a) / .25, (b - t) / .25); layer = im.copy(); layer.paste(black, (0, 570), shade); d = ImageDraw.Draw(layer); d.text((44, 634), title, font=big, fill=(236, 92, 64)); d.text((44, 672), text, font=small, fill=(232, 226, 236)); im = Image.blend(im, layer, k)
    dark = min(1, t / .8, (N / 24 - t) / .9)
    if dark < 1: im = Image.blend(Image.new("RGB", im.size), im, max(dark, 0))
    p.stdin.write(im.tobytes())
p.stdin.close(); p.wait()
