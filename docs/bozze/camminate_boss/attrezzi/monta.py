"""python3 monta.py nome : fotogrammi + didascalie + suono = filmato"""
import sys, subprocess, importlib
from PIL import Image, ImageDraw, ImageFont
F = "/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-%s.ttf"; big = ImageFont.truetype(F % "Bold", 34); small = ImageFont.truetype(F % "SemiBold", 24)
C = dict(
 capofila=[(.5, 2.5, "Il Capofila", "Ti dà le spalle. Pensi di averlo sorpreso."), (2.8, 4.2, "Il Capofila", "No."), (4.5, 8.9, "Cammina", "All'indietro, senza mai sbagliare strada."), (9.2, 11.0, "Cammina", "Verso di te vengono i talloni."), (11.3, 13.4, "L'ordine", "Si piega all'indietro. Il braccio va dalla parte sbagliata."), (13.7, 16.0, "Metà vita", "Le costole erano denti."), (16.3, 19.2, "Dopo metà vita", "Si trascina sulle mani, e morde a ogni passo.")],
 padrone=[(.5, 2.9, "Il Padrone", "Da lontano sembra un domatore."), (3.2, 8.4, "Cammina", "Come un cane sulle zampe di dietro. Ogni tanto cade, quasi."), (8.8, 10.1, "Il Padrone", "Ansima."), (10.4, 12.3, "L'ordine", "Lo dà, come faceva lui. Guarda se arriva qualcuno."), (12.6, 13.5, "L'ordine", "Nessuno."), (13.7, 15.2, "Quando pensa che non guardi", "Si gratta."), (16.2, 17.7, "Metà vita", "Smette di fingere."), (17.9, 21.1, "Dopo metà vita", "Così sì che sa correre.")],
 cercatore=[(.5, 3.1, "Il Cercatore", "La testa è dentro. Il collo non si ferma mai."), (3.5, 8.7, "Cammina", "Alla cieca: il piede tasta l'aria prima di posarsi."), (9.0, 10.4, "Dentro", "C'è qualcuno che guarda. Non è lui."), (10.7, 13.3, "Tasta", "Una mano lascia la pancia e cerca te."), (13.5, 14.1, "...", ""), (14.4, 16.3, "Metà vita", "L'ha trovato."), (16.7, 18.5, "Metà vita", "Il collare, tra i denti."), (18.9, 22.0, "Dopo metà vita", "Adesso ci vede.")])
w = sys.argv[1]; N = int(importlib.import_module("w_" + w).Film.LONG * 24)
p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1280x720", "-r", "24", "-i", "-", "-i", "s_%s.wav" % w, "-c:v", "libx264", "-crf", "26", "-preset", "medium", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", "v_%s.mp4" % w], stdin=subprocess.PIPE)
shade = Image.new("L", (1, 150)); [shade.putpixel((0, y), int(190 * (y / 149) ** .8)) for y in range(150)]; shade = shade.resize((1280, 150)); black = Image.new("RGB", (1280, 150), (6, 4, 12)); END = dict(capofila=19.95, padrone=22.5, cercatore=23.6)[w]
for i in range(N):
    im = Image.open("out/an/%s_%05d.jpg" % (w, i)).convert("RGB"); t = i / 24
    for a, b, title, text in C[w]:
        if a <= t <= b: k = min(1, (t - a) / .2, (b - t) / .2); layer = im.copy(); layer.paste(black, (0, 570), shade); d = ImageDraw.Draw(layer); d.text((44, 634), title, font=big, fill=(236, 92, 64)); d.text((44, 672), text, font=small, fill=(232, 226, 236)); im = Image.blend(im, layer, k)
    dark = min(1, t / .8, max(0, (END - t) / (.06 if w == "capofila" else .35) + 1))
    if dark < 1: im = Image.blend(Image.new("RGB", im.size), im, max(dark, 0))
    p.stdin.write(im.tobytes())
p.stdin.close(); p.wait()
