from PIL import Image,ImageDraw,ImageFilter,ImageEnhance,ImageChops
import numpy as np, math, random, sys
rng=np.random.default_rng(3)
def L(n): return Image.open('r/'+n+'.png').convert('RGBA')
def tint(im,col,share):
    a=np.asarray(im).astype(float); a[...,:3]=a[...,:3]*(1-share)+np.array(col)*share; return Image.fromarray(a.astype('uint8'))
def paste(bg,im,x,y): bg.alpha_composite(im,(max(int(x),0),max(int(y),0)),(max(-int(x),0),max(-int(y),0))) if x<bg.width and y<bg.height else None
def put(bg,im,scale,ax,ay,px,py,rot=0,flip=False):   # il punto (ax,ay) dell'immagine finisce in (px,py)
    if flip: im=im.transpose(0); ax=im.width-ax
    if rot: im=im.rotate(-rot,Image.BICUBIC,center=(ax,ay))
    b=im.getbbox(); im=im.crop(b); ax-=b[0]; ay-=b[1]
    im=im.resize((max(1,round(im.width*scale)),max(1,round(im.height*scale))),Image.LANCZOS)
    paste(bg,im,round(px-ax*scale),round(py-ay*scale))
def alone(im):
    a=im.getchannel('A').filter(ImageFilter.MaxFilter(9)); o=Image.new('RGBA',im.size,(255,170,80,255)); o.putalpha(a); return o
def shadow(bg,x,y,w,h,a):
    s=Image.new('RGBA',bg.size); ImageDraw.Draw(s).ellipse((x-w,y-h,x+w,y+h),fill=(0,0,0,a)); 
    s=s.resize((640,360)).filter(ImageFilter.GaussianBlur(3)).resize(bg.size,0); bg.alpha_composite(s)
PINE=[Image.open('/home/user/MonsterSurvivors/art/duel/%s.png'%n).convert('RGBA') for n in ('pine0','pine1','dead0','tuft0','tuft1','stone1')]
def prop(bg,k,x,feet,tall):
    im=PINE[k]; im=im.crop(im.getbbox()); s=tall/im.height; im=im.resize((max(1,round(im.width*s/3)),max(1,round(tall/3))),0).resize((max(1,round(im.width*s/3))*3,max(1,round(tall/3))*3),0)
    al=np.asarray(im)[...,3]>100; o=np.zeros((*al.shape,4),'uint8'); o[al]=[13,5,9,255]
    e=al&~np.roll(al,3 if x<1210 else -3,axis=1) if False else al&~np.roll(al,-3 if x<1210 else 3,axis=1); o[e]=[150,48,26,255]
    paste(bg,Image.fromarray(o),x-im.width/2,feet-im.height)

def filo(teste=False,mani=False):
    bg=L('cielo')
    d=ImageDraw.Draw(bg)
    for a in [(0,60,905,470),(1,470,860,300),(1,1905,880,380),(2,1760,850,240),(3,420,850,42),(4,980,840,36),(3,1500,846,40),(5,700,850,52)]: prop(bg,*a)
    # i pali e la corda
    def rope(x): 
        u=(x-622)/(2110-622); return 214+ (190-214)*u + 4*62*u*(1-u)
    d=ImageDraw.Draw(bg)
    d.rectangle((610,176,632,1000),fill=(14,6,9)); d.rectangle((629,176,632,860),fill=(150,56,28)); d.rectangle((580,198,662,212),fill=(14,6,9)); d.rectangle((580,196,662,198),fill=(150,56,28))
    pts=[(x,rope(x)) for x in range(600,1921,6)]
    def cord(): 
        for (x,y) in pts:
            x3=round(x/3)*3; y3=round(y/3)*3; d.rectangle((x3,y3+3,x3+6,y3+5),fill=(60,26,18)); d.rectangle((x3,y3,x3+6,y3+2),fill=(226,170,110))
    cord()
    def pin(x):
        y=round(rope(x)/3)*3; x=round(x/3)*3; d.rectangle((x-5,y-12,x+4,y+16),fill=(74,38,22)); d.rectangle((x-5,y-12,x-3,y+16),fill=(214,150,88)); d.rectangle((x-5,y-1,x+4,y+1),fill=(40,18,14))
    if teste:
        order=[('hood',720,.40),('raven',880,.40),('diver',1206,.92),('stag',1530,.42),('smith',1690,.40),('miner',1852,.38)]
        for n,x,s in order:
            im=L('t_testa_'+n); lit=n=='diver'
            b=im.getbbox(); top=b[1]; cx={'diver':b[0]+.60*(b[2]-b[0]),'stag':b[0]+.42*(b[2]-b[0]),'smith':b[0]+.55*(b[2]-b[0])}.get(n,(b[0]+b[2])/2)
            if n=='stag': top=b[1]+.40*(b[3]-b[1])
            if not lit: im=tint(im,(40,10,14),.42)
            y=rope(x)+(64 if lit else 78 if n=='stag' else 36)
            d=ImageDraw.Draw(bg); d.line((x,rope(x),x,y+30),fill=(226,170,110),width=3)
            if lit: put(bg,alone(im),s,cx,top,x+4,y,rot=2)
            put(bg,im,s,cx,top,x,y,rot=[3,-4,2,-3,4,-2,3][[o[0] for o in order].index(n)])
            pin(x)
    else:
        order=[('hood',742,268),('stag',1632,268),('smith',1925,268),('diver',1200,372)] if False else [('hood',770,262),('diver',1632,262),('stag',1940,262),('raven',1206,372)]
        for n,x,s in order:
            im=L('t_filo_'+n); lit=n=='raven'
            slope=math.degrees(math.atan((rope(x+40)-rope(x-40))/80))
            if not lit: im=tint(im,(40,10,14),.38)
            k=s/500.; ay=600-(1.318-1.0)*500
            if lit: put(bg,alone(im),k,600,ay,x+3,rope(x)+3,rot=slope)
            put(bg,im,k,600,ay,x,rope(x)+4,rot=slope)
            d=ImageDraw.Draw(bg)
            for sx in (-1,1): pin(x+sx*s*.40)
    f=L('t_fig_misto' if teste else 't_fig_corvo')
    shadow(bg,322,1000,170,20,190)
    b=f.getbbox(); put(bg,f,880/(b[3]-b[1]) if not teste else 880/(b[3]-b[1]),(b[0]+b[2])/2,b[3],322,1012)
    bg.convert('RGB').save('a%d.png'%(2 if teste else 1))

def campo(scelto,fig,nome,altri,teste=False):
    bg=L('campo'); src=bg.copy(); HZ=588.; EYE=1.22
    def wheat(yb,s,x,w):   # le spighe davanti ai piedi
        y0=yb-.36*s; x0=int(max(0,x-w)); x1=int(min(1920,x+w)); y1=int(min(1080,yb+60))
        if y0>=1080: return
        m=np.zeros((1080//3,640),'uint8')
        for c in range(x0//3,min(640,x1//3+1)):
            j=(rng.random()**2)*.34*s; e=abs(c*3-x)/w
            m[int(np.clip((y0-j*.8+e*.1*s)//3,0,359)):y1//3,c]=255
        m=Image.fromarray(m).resize((1920,1080),0); bg.paste(src,(0,0),m)
    def crow(x,y,k,c=(16,18,22)):
        d=ImageDraw.Draw(bg)
        for (a,b,w,h) in [(0,0,2,1),(-3,-1,3,1),(-5,-2,2,1),(2,-1,3,1),(5,-2,2,1),(0,1,1,1)]: d.rectangle((x+a*k,y+b*k,x+(a+w)*k-1,y+(b+h)*k-1),fill=c)
    for (x,y,k) in [(1010,300,3),(1064,326,3),(960,352,3),(1190,268,3),(1420,390,3)]: crow(x,y,k)
    def pole(n,x,s,lit):
        yb=HZ+EYE*s; im=L(('c_testa_' if teste else 'c_palo_')+n)
        fog=np.clip((190-s)/230,0,.62)
        up=.34; k=s/(1500/2.6)
        d=ImageDraw.Draw(bg); mix=lambda c:tuple(int(a*(1-fog)+b*fog) for a,b in zip(c,(96,100,76)))
        arm=yb-(1.30+up)*s; w=max(3,.052*s); T=.24*s if teste else .1*s
        d.rectangle((x-w/2,arm-T,x+w/2,yb),fill=mix((38,28,20))); d.rectangle((x-w/2,arm-T,x-w/2+max(1,w*.28),yb),fill=mix((126,102,60)))
        A=.40 if teste else .80
        d.rectangle((x-A*s,arm-w*.45,x+A*s,arm+w*.45),fill=mix((38,28,20))); d.rectangle((x-A*s,arm-w*.45,x+A*s,arm-w*.45+max(1,w*.25)),fill=mix((150,122,72)))
        if fog>0: im=tint(im,(96,100,76),fog)
        if not lit: im=tint(im,(24,26,24),.16)
        put(bg,im,k,750,750+1.1*(1500/2.6),x,yb-up*s)
        wheat(yb,s,x,1.0*s)
    for n,x,s in altri: pole(n,x,s,False)
    pole(scelto,940,352,True)
    f=L(fig); b=f.getbbox(); put(bg,f,1010/(b[3]-b[1]),(b[0]+b[2])/2,b[3],316,1150)
    sp=L('spighe'); 
    a=np.asarray(sp).copy(); a[...,:3]=(a[...,:3]*.72).astype('uint8'); paste(bg,Image.fromarray(a),0,54)
    bg.convert('RGB').save(nome)
filo(); filo(True)
A=[('hood',1836,30),('heir',1786,36),('bell',1724,44),('straw',1650,54),('bees',1562,66),('healed',560,46),('scrap',640,60),('storm',1460,84),('miner',1338,112),('smith',1186,0),('stag',1560,170),('diver',1300,0)]
A=[(n,x,s) for n,x,s in A if s]
campo('raven','c_fig_corvo','b1.png',sorted(A,key=lambda t:t[2]))
B=[('hood',1836,34),('heir',1780,42),('bell',1712,50),('straw',1630,62),('bees',1540,76),('healed',560,50),('scrap',640,66),('storm',1430,98),('miner',1690,134),('smith',1310,134),('stag',1560,200),('raven',1270,60)]
campo('diver','c_fig_misto','b2.png',sorted(B,key=lambda t:t[2]),True)
