import sys; from PIL import Image, ImageDraw
w, out, *ts = sys.argv[1:]; ts = [float(x) for x in ts[0].split(",")]; C = 3; W, H = 640, 360; o = Image.new("RGB", (W * C, H * -(-len(ts) // C)))
for i, t in enumerate(ts): a = Image.open("an/%s_%05d.jpg" % (w, round(t * 24))).resize((W, H)); ImageDraw.Draw(a).text((8, 6), "%.2f" % t, fill=(255, 255, 0)); o.paste(a, (i % C * W, i // C * H))
o.save(out)
