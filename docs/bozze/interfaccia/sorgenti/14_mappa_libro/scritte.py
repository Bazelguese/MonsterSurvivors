import json,numpy as np,io
from PIL import Image,ImageDraw,ImageFont,ImageFilter
L='/tmp/claude-0/s/199750628405/scratchpad/libro/'; G='/home/user/MonsterSurvivors/art/fonts/'
from fontTools.ttLib import TTFont
b=io.BytesIO(); f=TTFont(G+'grenze_gotisch/GrenzeGotisch-Bold.woff2'); f.flavor=None; f.save(b)
goth=lambda n:ImageFont.truetype(io.BytesIO(b.getvalue()),n); raj=lambda n,w='SemiBold':ImageFont.truetype(G+f'rajdhani/Rajdhani-{w}.ttf',n)
im=Image.open(L+'libro.png').convert('RGB'); a=np.array(im,float); h,w=a.shape[:2]; yy,xx=np.mgrid[0:h,0:w]
v=np.clip(1-(((xx-760)/1250)**2+((yy-560)/820)**2)*.62,.25,1)[...,None]; a*=v
glow=np.array(Image.fromarray(np.clip(a-120,0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14)),float); a+=glow*.5
bg=np.clip(1-np.hypot((xx-700)/1300,(yy-560)/800),0,1)[...,None]*np.array([15,20,22]); a=np.maximum(a,bg); im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); d=ImageDraw.Draw(im,'RGBA')
sp=json.load(open(L+'spots.json')); N=dict(stones='Cerchio di pietre',oak='Quercia folgorata',springs='Fonte calda',tower='Torre caduta',ridge='Cresta di ferro',mill='Mulino spezzato',bog='Torbiera',nest='Grande nido',lair='La tana')
off=dict(oak=(92,-172),mill=(120,-150),ridge=(-90,34),lair=(0,8),bog=(-4,22),stones=(16,4),nest=(0,24))
rng=np.random.RandomState(3)
for k,(x,y) in sp.items():
    o=off.get(k,(0,16)); x+=o[0]; y+=o[1]; ft=goth(27); t=N[k]; wd=d.textlength(t,font=ft)
    p=Image.new('RGBA',(int(wd+44),46),(0,0,0,0)); q=ImageDraw.Draw(p); W=p.width
    pts=[(5,8),(W-8,5),(W-3,22),(W-9,40),(8,42),(2,25)]; q.polygon(pts,fill=(168,156,134,255)); q.line(pts+[pts[0]],fill=(60,48,38,255),width=2); q.text((22,7),t,font=ft,fill=(34,24,20,255)); 
    p=p.rotate(rng.uniform(-2.2,2.2),expand=True,resample=Image.BICUBIC); sh=Image.new('RGBA',p.size,(0,0,0,0)); sh.putalpha(p.getchannel('A').point(lambda z:z*.5)); sh=sh.filter(ImageFilter.GaussianBlur(3))
    im.paste(sh,(int(x-p.width/2+5),int(y-p.height/2+7)),sh); im.paste(p,(int(x-p.width/2),int(y-p.height/2)),p)
d=ImageDraw.Draw(im,'RGBA'); B=(236,226,206); F=(168,162,150); O=(224,140,40); X=1400
d.text((X,190),'Quercia',font=goth(92),fill=B); d.text((X,266),'folgorata',font=goth(92),fill=B); d.polygon([(X-4,388),(X+190,382),(X+392,387),(X+440,393),(X+392,399),(X+180,396),(X-4,402)],fill=O)
y=428
for t,s,c in (('Nemici 800, Guardiano di Aria',32,B),('Il fulmine cade sulla quercia ogni 12 secondi.',25,F),('Premio: due livelli a tutti',25,B)): d.text((X,y),t,font=raj(s,'Bold' if s>30 else 'SemiBold'),fill=c); y+=s+18
d.text((X,y+14),'Strada tracciata: 63 passi',font=raj(27,'Bold'),fill=O)
x=64
for a1,b1 in (('CLIC','traccia la strada'),('CLIC DI NUOVO','toglie il segno'),('ESC','chiude il libro')):
    d.text((x,1026),a1,font=raj(25,'Bold'),fill=O); x+=d.textlength(a1,font=raj(25,'Bold'))+9; d.text((x,1026),b1,font=raj(25),fill=F); x+=d.textlength(b1,font=raj(25))+36
im.save(L+'bozza.png')
