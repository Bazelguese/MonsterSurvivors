# Piante della brughiera: contorno scuro e tre toni. R = tono (0 = contorno), G = fiore, A = forma.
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
sheet.save('piante.png'); bg=Image.new('RGBA',sheet.size,(90,90,90,255)); bg.alpha_composite(sheet); bg.convert('RGB').save('piante_anteprima.png')
