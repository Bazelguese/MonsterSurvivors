import sys
from PIL import Image, ImageDraw
n, out, cols = sys.argv[1], sys.argv[2], int(sys.argv[3]); ts = [float(x) for x in sys.argv[4:]]; w = 2000 // cols; h = w * 9 // 16; s = Image.new("RGB", (w * cols, h * ((len(ts) + cols - 1) // cols)))
for i, t in enumerate(ts): im = Image.open("out/an/%s_%05d.jpg" % (n, round(t * 24))).resize((w, h)); ImageDraw.Draw(im).text((8, 6), "%.2f" % t, fill=(255, 255, 0)); s.paste(im, (i % cols * w, i // cols * h))
s.save(out)
