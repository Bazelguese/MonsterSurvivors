# Disegna le piante della brughiera (prova 1, docs/PIANO_ZONE.md): il foglio di
# erba, erica, cotone, stendardo e rovo (art/moor/plants.png) e la Quercia
# folgorata (art/moor/oak.png). Contorno scuro e tre toni: R = tono (0 = contorno),
# G = fiore (o ferita del fulmine), A = forma. I colori li mette lo shader.
# Si lancia dalla radice: python3 tools/moor_art.py
from PIL import Image, ImageDraw
import math, random
S=4; C=256*S; random.seed(5)
sheet=Image.new('RGBA',(1024,512),(0,0,0,0))
OUT=5*S
def blade(d,x,y,h,ang,w,tone,bend=0.35,fl=0,out=False):
    pts=[]; n=10; L=[];R=[]
    px,py=x,y
    for i in range(n+1):
        k=i/n; a=ang+bend*k*k*(1 if ang>0 else -1 if ang<0 else 0)
        cx=x+math.sin(a)*h*k; cy=y-math.cos(a)*h*k
        ww=w*(1-k)**0.7*0.5+ (S if k<1 else 0)*0.5
        if out: ww+=OUT
        L.append((cx-ww*math.cos(a),cy-ww*math.sin(a))); R.append((cx+ww*math.cos(a),cy+ww*math.sin(a)))
    if out: 
        aa=ang+bend*(1 if ang>0 else -1); cx=x+math.sin(aa)*(h+OUT); cy=y-math.cos(aa)*(h+OUT); L.append((cx,cy))
    d.polygon(L+R[::-1],fill=(int(tone*255),fl,0,255))
def dot(d,x,y,r,tone,fl): d.ellipse((x-r,y-r,x+r,y+r),fill=(int(tone*255),fl,0,255))
def cell(i,shapes):
    im=Image.new('RGBA',(C,C),(0,0,0,0)); d=ImageDraw.Draw(im)
    for f,a in shapes: f(d,*a,True)
    for f,a in shapes: f(d,*a,False)
    # base piatta
    d.rectangle((0,250*S,C,C),fill=(0,0,0,0))
    im=im.resize((256,256),Image.LANCZOS); sheet.paste(im,((i%4)*256,(i//4)*256))
def B(d,x,y,h,a,w,t,b,out): blade(d,x*S,y*S,h*S,a,w*S,0.08 if out else t,b,0,out)
def D(d,x,y,r,t,out): dot(d,x*S,y*S,r*S+(OUT if out else 0),0.08 if out else t,0 if out else 255)
def tuft(n,h,sp,w):
    o=[]
    for k in range(n):
        u=(k+0.5)/n*2-1; o.append((B,(128+u*sp*0.42+random.uniform(-4,4),250,h*(1-0.5*abs(u))*random.uniform(.8,1.08),u*0.75+random.uniform(-.1,.1),w,[.45,.7,1][k%3],0.3)))
    random.shuffle(o); return o
def heather(n,h,sp):
    o=[]
    for k in range(n):
        u=(k+0.5)/n*2-1; a=u*0.65+random.uniform(-.08,.08); hh=h*(1-0.35*abs(u))*random.uniform(.85,1.05); x=128+u*sp*.5
        o.append((B,(x,250,hh,a,11,[.4,.6,.75][k%3],0.12)))
        for j in range(7):
            kk=.42+j*.095; aa=a+0.12*kk*kk*(1 if a>0 else -1); s=-1 if j%2 else 1
            o.append((D,(x+math.sin(aa)*hh*kk+s*7*math.cos(aa),250-math.cos(aa)*hh*kk,9.5-j*.7,[.55,.8,1][(j+k)%3])))
    return o
def cotton():
    o=[]
    for k,(x,h,a) in enumerate([(100,120,-.28),(120,165,-.06),(140,145,.12),(155,105,.35)]):
        o.append((B,(x,250,h,a,8,.6,0.05)))
        xx=x+math.sin(a*1.1)*h; yy=250-math.cos(a)*h
        for dx,dy,r in((-7,4,10),(7,4,10),(0,-7,12)): o.append((D,(xx+dx,yy+dy,r,1 if dy<0 else .8)))
    return tuft(7,60,90,14)+o
cell(0,tuft(11,150,120,19)); cell(1,tuft(9,105,130,20)); cell(2,heather(9,135,130)); cell(3,heather(7,100,140))
cell(4,tuft(7,62,120,20)); cell(5,cotton())
# lancia piantata con uno stendardo strappato: segni di battaglia
def F(d,pts,t,out):
    if out: return P(d,pts,t,out)
    d.polygon([(x*S,y*S) for x,y in pts],fill=(int(t*255),255,0,255))
def P(d,pts,t,out):
    q=[(x*S,y*S) for x,y in pts]
    if out: d.line(q+[q[0]],fill=(20,0,0,255),width=OUT*2,joint='curve')
    d.polygon(q,fill=(int((.08 if out else t)*255),0,0,255))
cell(6,[(P,([(118,250),(126,250),(146,30),(138,30)],.6)),(P,([(136,32),(150,32),(147,8)],1)),(F,([(143,48),(214,62),(200,82),(222,96),(196,112),(212,132),(136,124)],.8)),(F,([(140,86),(200,96),(196,112),(212,132),(136,124)],.55))])
# rovo storto
def br(x,y,L,a,w,dep,o):
    x2=x+math.sin(a)*L; y2=y-math.cos(a)*L; nx,ny=math.cos(a),math.sin(a)
    o.append((P,([(x-nx*w,y-ny*w),(x+nx*w,y+ny*w),(x2+nx*w*.55,y2+ny*w*.55),(x2-nx*w*.55,y2-ny*w*.55)],[.45,.65,.85][dep%3])))
    if dep<3:
        for s in(-1,1): br(x2,y2,L*random.uniform(.62,.78),a+s*random.uniform(.35,.65)+.22,w*.58,dep+1,o)
o=[]; br(100,250,72,.12,11,0,o); cell(7,o)
sheet.save('art/moor/plants.png')

# La Quercia folgorata: tronco aperto in due, rami morti, la ferita accesa.
random.seed(23)
N=1024; K=2
oak=Image.new('RGBA',(N*K,N*K),(0,0,0,0)); od=ImageDraw.Draw(oak)
limbs=[]
def limb(x,y,L,a,w,dep):
    """Un ramo a tratti storti; dal fondo partono i figli."""
    pts=[(x,y,w)]
    for i in range(4):
        a+=random.uniform(-.2,.2); x+=math.sin(a)*L/4; y-=math.cos(a)*L/4; pts.append((x,y,w*(1-.12*(i+1))))
    limbs.append((dep,pts))
    if dep<5 and w>4:
        n=3 if dep<2 else 2
        for i in range(n):
            s=(i/(n-1)*2-1) if n>1 else 0
            limb(x,y,L*random.uniform(.6,.8),a+s*random.uniform(.4,.75)+random.uniform(-.12,.12),w*random.uniform(.5,.62),dep+1)
limb(478,1012,300,-.13,112,0); limb(540,1012,240,.2,96,0)
for x,a in((436,-1.0),(580,1.05),(500,-.4),(550,.5)): limbs.append((0,[(x,1000,34),(x+math.sin(a)*90,1016,12)]))
def strip(d,pts,grow,fill,cut=1.0,side=0):
    L=[];R=[]
    for i,(x,y,w) in enumerate(pts):
        q=pts[min(i+1,len(pts)-1)]; p=pts[max(i-1,0)]
        dx,dy=q[0]-p[0],q[1]-p[1]; n=math.hypot(dx,dy) or 1; nx,ny=-dy/n,dx/n; h=w/2*cut+grow
        ox,oy=nx*w*side,ny*w*side
        L.append(((x+ox+nx*h)*K,(y+oy+ny*h)*K)); R.append(((x+ox-nx*h)*K,(y+oy-ny*h)*K))
    d.polygon(L+R[::-1],fill=fill)
    for i,(x,y,w) in enumerate(pts):
        r=(w/2*cut+grow)*K
        if side==0: d.ellipse((x*K-r,y*K-r,x*K+r,y*K+r),fill=fill)
for dep,pts in limbs: strip(od,pts,5,(20,0,0,255))
for dep,pts in sorted(limbs,key=lambda q:-q[0]):
    strip(od,pts,0,(140,0,0,255)); strip(od,pts,0,(205,0,0,255),.42,.22)
    if dep<3: strip(od,pts,0,(95,0,0,255),.3,-.32)
# La ferita: una saetta chiara lungo il tronco spaccato.
x,y=510,1006; bolt=[(x,y)]
while y>640: x+=random.choice((-1,1))*random.uniform(8,24)-1.5; y-=random.uniform(26,44); bolt.append((x,y))
od.line([(a*K,b*K) for a,b in bolt],fill=(150,255,0,255),width=17*K,joint='curve')
od.line([(a*K,b*K) for a,b in bolt],fill=(255,255,0,255),width=7*K,joint='curve')
oak.resize((N,N),Image.LANCZOS).save('art/moor/oak.png')

# La zampa e il braccio del gigante (docs/PIANO_TANA.md): lo shader del boss ne fa una
# sagoma viola, contano la forma e tre toni. La zampa è piantata, vista dal davanti: dita
# larghe, artigli chiari in avanti; il polso esce in alto. Il braccio è steso da sinistra
# (la spalla) a destra (il polso), col pelo che pende.
random.seed(31)
FUR=[(28,24,30,255),(58,50,60,255),(112,98,110,255)]
def fur(d,pts,tone,grow=0):
    """Una striscia di ciuffi lungo pts (x, y, raggio, verso in gradi)."""
    for x,y,r,a in pts:
        a=math.radians(a); nx,ny=math.cos(a+math.pi/2),math.sin(a+math.pi/2); r+=grow
        tip=(x+math.cos(a)*r*1.9,y+math.sin(a)*r*1.9)
        d.polygon([((x+nx*r)*K,(y+ny*r)*K),(tip[0]*K,tip[1]*K),((x-nx*r)*K,(y-ny*r)*K)],fill=tone)
        d.ellipse(((x-r)*K,(y-r)*K,(x+r)*K,(y+r)*K),fill=tone)
def paw():
    im=Image.new('RGBA',(512*K,512*K),(0,0,0,0)); d=ImageDraw.Draw(im)
    def oval(x,y,rx,ry,tone): d.ellipse(((x-rx)*K,(y-ry)*K,(x+rx)*K,(y+ry)*K),fill=tone)
    sides=[(256+s*(78+k*3+random.uniform(-6,6)),56+k*20,16,90-s*random.uniform(28,52)) for k in range(10) for s in (-1,1)]
    # In cima il polso finisce in un ciuffo: sotto ci entra il braccio.
    sides+=[(256+k*13,58-abs(k)**1.5*-1.6,15,-90+k*7+random.uniform(-9,9)) for k in range(-7,8)]
    def wrist(tone,grow):
        d.polygon([((256-88-grow)*K,62*K),((256+88+grow)*K,62*K),((256+122+grow)*K,280*K),((256-122-grow)*K,280*K)],fill=tone); fur(d,sides,tone,grow)
    wrist(FUR[0],7); oval(256,300,176,128,FUR[0])
    toes=[(92,392,62),(172,424,70),(262,434,74),(350,422,70),(426,388,60)]
    for x,y,r in toes: oval(x,y,r+8,r*.9+8,FUR[0])
    wrist(FUR[1],0); oval(256,296,164,116,FUR[1])
    for x,y,r in toes: oval(x,y,r,r*.86,FUR[1])
    for x,y,r in toes: oval(x-r*.16,y-r*.3,r*.6,r*.36,FUR[2])
    oval(236,250,104,52,FUR[2])
    fur(d,[(146+k*20,206+abs(k-5)*5,15,96+random.uniform(-14,14)) for k in range(10)],FUR[1])
    fur(d,[(196+k*30+(j%2)*14,92+j*40,9,90+random.uniform(-16,16)) for j in range(3) for k in range(4)],FUR[2])
    for (x,y,r),lean in zip(toes,(-26,-13,0,13,26)):
        for grow,tone in ((8,FUR[0]),(0,(226,206,196,255))):
            w=r*.4+grow
            d.polygon([((x-w)*K,(y+r*.12)*K),((x+w)*K,(y+r*.12)*K),((x+lean+grow*.2)*K,min(y+r*1.18+grow,508)*K)],fill=tone)
    im.resize((512,512),Image.LANCZOS).save('art/moor/giant_paw.png')
def arm():
    """Piegato ad arco: la spalla in basso a sinistra, il gomito in alto, il polso in basso a destra."""
    W,H=512,256
    im=Image.new('RGBA',(W*K,H*K),(0,0,0,0)); d=ImageDraw.Draw(im)
    def spot(t): return 56+t*(W-104), 178-math.sin(math.pi*t**.85)*92
    def half(t): return 50-15*t+9*math.sin(math.pi*t)
    def slope(t):
        a,b=spot(max(t-.02,0)),spot(min(t+.02,1)); return math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]))
    steps=[k/60 for k in range(61)]
    hang=[]; top=[]
    for k in range(27):
        t=k/26; x,y=spot(t); a=math.radians(slope(t)); h=half(t)
        hang.append((x-math.sin(a)*h*.72,y+math.cos(a)*h*.72,h*.3,slope(t)+random.uniform(48,84)))
        top.append((x+math.sin(a)*h*.78,y-math.cos(a)*h*.78,h*.24,slope(t)+random.uniform(-38,-10)))
    for grow,tone in ((7,FUR[0]),(0,FUR[1])):
        for t in steps:
            x,y=spot(t); h=half(t)+grow; d.ellipse(((x-h)*K,(y-h)*K,(x+h)*K,(y+h)*K),fill=tone)
        fur(d,hang,tone,grow); fur(d,top,tone,grow)
    fur(d,[(spot(t)[0]+random.uniform(-6,6),spot(t)[1]-half(t)*.3+random.uniform(-9,9),half(t)*.17,slope(t)+random.uniform(8,34)) for t in [k/16 for k in range(1,16)]],FUR[2])
    im.resize((W,H),Image.LANCZOS).save('art/moor/giant_arm.png')
paw(); arm()
