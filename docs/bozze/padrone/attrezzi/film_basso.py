import subprocess
from PIL import Image, ImageDraw, ImageFont
F="/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-%s.ttf"; big=ImageFont.truetype(F%"Bold",34); sm=ImageFont.truetype(F%"SemiBold",24)
p=subprocess.Popen(["ffmpeg","-y","-loglevel","error","-f","rawvideo","-pix_fmt","rgb24","-s","1280x720","-r","24","-i","-","-c:v","libx264","-crf","20","-preset","medium","-pix_fmt","yuv420p","-movflags","+faststart","testa_padrone.mp4"],stdin=subprocess.PIPE)
for n,t,x in (("calmab","Prima di metà vita","Un uomo incappucciato, col muso che gli esce dalla bocca. Gli occhi rossi sono dell'animale."),("apertab","Dopo metà vita","Il cappuccio cade e la faccia di lui resta appesa al collo.")):
    for i in range(168):
        im=Image.open("out/%s_%04d.jpg"%(n,i)).convert("RGB"); d=ImageDraw.Draw(im); d.text((44,634),t,font=big,fill=(236,92,64),stroke_width=2,stroke_fill=(10,6,16)); d.text((44,672),x,font=sm,fill=(232,226,236),stroke_width=2,stroke_fill=(10,6,16)); k=min(1,i/8,(167-i)/8); im=im if k>=1 else Image.blend(Image.new("RGB",im.size),im,k); p.stdin.write(im.tobytes())
p.stdin.close(); p.wait()
