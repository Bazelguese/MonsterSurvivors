# Bozzetto del libro: pagina dipinta (page.png) e geometria a colori per vertice (book.bin). Solo per guardare.
import json, re, sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
L='/tmp/claude-0/s/199750628405/scratchpad/libro/'; G='/home/user/MonsterSurvivors/'
sys.path.insert(0,G+'tools')
from model_core import noise, smooth
R=np.random.RandomState(7)
d=json.load(open(L+'moor.json')); raw=np.fromfile(L+'moor.bin',np.float32)
hills=np.array([[float(x) for x in v.split(',')] for v in re.findall(r'Vector4\(([^)]*)\)',re.search(r'hills = .*',open(G+'data/terrain/moor.tres').read()).group())])
cfg=open(G+'data/config/zones_spike.tres').read()
paths=[[float(x) for x in v.split(',')] for v in re.findall(r'Vector4\(([^)]*)\)',re.search(r'\npaths = .*',cfg).group())]
W,D,PX=6.0,5.25,512            # il libro aperto, e quanti pixel ogni unità
K=.0100                        # quanto è piccola la mappa
places={p['id']:p for p in d['places']}
LAIR=(0.,-179.)
def height(x,z):               # il rilievo vero, in unità della brughiera
    h=np.zeros(np.shape(x))
    for a,b,r,t in hills:
        q=np.clip(1-((x-a)**2+(z-b)**2)/r**2,0,1); h=np.maximum(h,t*q*q*(3-2*q))
    return h
def flat(x,z):                 # sotto un luogo la carta è piana
    f=np.ones(np.shape(x))
    for p in d['places']:
        r=np.hypot(x-p['at'][0],z-p['at'][1]); f=np.minimum(f,smooth(34,58,r))
    return np.minimum(f,smooth(50,80,np.hypot(x-LAIR[0],z-LAIR[1])))
def page(x):                   # il dorso: le pagine scendono nella piega
    a=np.abs(x); return .20*(1-np.exp(-a/.10))+.10*np.exp(-((a-.55)/.55)**2)-.012*a
def ground(X,Z):               # X,Z del libro
    x,z=X/K,Z/K; inside=smooth(240,215,np.maximum(abs(x),abs(z)))
    return page(X)+(height(x,z)*.044*flat(x,z)*inside)
# ---- la pagina dipinta
w,h=int(W*PX),int(D*PX)
s=3; yy,xx=np.mgrid[0:h//s,0:w//s]; X=(xx*s/PX-W/2); Z=(yy*s/PX-D/2)
P=np.stack([X.ravel(),Z.ravel(),0*X.ravel()],1)
def nz(f,seed): return noise(P*f+seed*17.3,seed).reshape(X.shape)
grain=nz(60,1)*.5+nz(150,2)*.5; cloud=nz(1.3,3)*.6+nz(3.7,4)*.4
base=np.array([140,132,118.]); dark=np.array([78,72,64.])
t=np.clip(cloud*.9+.12*(grain-.5),0,1)[...,None]; img=base*(1.06-.22*t)+0
edge=np.minimum(W/2-abs(X),D/2-abs(Z)); worn=smooth(.42,0,edge+.22*(nz(6,5)-.5))[...,None]
img=img*(1-.55*worn)+dark*.6*worn
gut=np.exp(-(abs(X)/.12)**1.2)[...,None]; img*=1-.5*gut
# la terra: acquerello torbido, più scuro nelle conche, rilievi segnati a china
x,z=X/K,Z/K; H=height(x,z); out=np.maximum(abs(x),abs(z)); wob=9*(nz(5,6)-.5)
land=smooth(238,226,out+wob)[...,None]
wash=smooth(.35,.65,nz(2.2,7)*.6+nz(7,8)*.4)[...,None]
peat,moss=np.array([86,84,76.]),np.array([82,98,84.]); heath=np.array([104,88,100.])
hue=peat*(1-wash)+moss*wash; hm=smooth(.56,.74,nz(1.7,9)*.7+nz(9,10)*.3)[...,None]; hue=hue*(1-.55*hm)+heath*.55*hm
hue=hue*(.80+.34*nz(26,11)[...,None])+(H/4)[...,None]*np.array([34,32,26])
img=img*(1-.80*land)+hue*.80*land
rim=np.exp(-((out+wob-232)/2.2)**2)[...,None]; img*=1-.55*rim
img=np.array(Image.fromarray(np.clip(img,0,255).astype(np.uint8)).resize((w,h),Image.LANCZOS),float)
im=Image.fromarray(img.astype(np.uint8)); dr=ImageDraw.Draw(im,'RGBA')
def px(x,z): return ((x*K+W/2)*PX,(z*K+D/2)*PX)
for a,b,r,t in hills:          # tratteggio a china dalla parte in ombra
    for k in range(int(r*2.2)):
        an=R.uniform(-.5,2.2); r0=r*R.uniform(.45,.95); r1=r0+r*.22
        dr.line([px(a+np.cos(an)*r0,b+np.sin(an)*r0),px(a+np.cos(an)*r1,b+np.sin(an)*r1)],fill=(24,20,18,110),width=3)
for a,b,c,e in paths:          # i sentieri: battuti, chiari, con l'orlo a china
    n=26; q=np.linspace(0,1,n); wv=np.sin(q*np.pi)*np.sin(q*9+a)*4; L2=np.hypot(c-a,e-b); nx,nzv=-(e-b)/L2,(c-a)/L2
    pts=[px(a+(c-a)*u+nx*o,b+(e-b)*u+nzv*o) for u,o in zip(q,wv)]
    dr.line(pts,fill=(30,25,20,150),width=26,joint='curve'); dr.line(pts,fill=(166,158,140,240),width=18,joint='curve')
    for j in range(0,n-1): dr.line([pts[j],(np.array(pts[j])*.45+np.array(pts[j+1])*.55).tolist()],fill=(98,82,62,200),width=4)
# margini: righe di appunti (segni, non parole), rosa dei venti, macchia di tazza
for side in (-1,1):
    for r in range(9):
        y=(-1.9+r*.13 if side<0 else 1.0+r*.13); x0=side*2.72-.2; ln=R.uniform(.26,.40)
        xs=np.linspace(x0,x0+ln,26); ys=y+.012*np.sin(xs*150+r)+.008*R.randn(26)
        dr.line([((a+W/2)*PX,(b+D/2)*PX) for a,b in zip(xs,ys)],fill=(40,32,28,170),width=4)
cx,cy=(2.70+W/2)*PX,(-1.85+D/2)*PX
for k in range(8):
    a=k*np.pi/4-np.pi/2; l=112 if k%2==0 else 62; tip=(cx+np.cos(a)*l,cy+np.sin(a)*l)
    for sg,col in ((1,(34,27,24,230)),(-1,(120,104,82,230))): dr.polygon([(cx,cy),(cx+np.cos(a+sg*.39)*26,cy+np.sin(a+sg*.39)*26),tip],fill=col,outline=(34,27,24,230))
im=im.filter(ImageFilter.GaussianBlur(.6)); im.save(L+'page.png')
# ---- la geometria
tri,col=[],[]
def add(p,c):                  # p: n x 3 x 3
    p=np.asarray(p,float).reshape(-1,3,3); c=np.asarray(c,float); c=np.broadcast_to(c,(len(p),3)) if c.ndim<2 or len(c)!=len(p) else c
    tri.append(p); col.append(c*(1+.12*(R.rand(len(p),1)-.5)))
def box(a,b,c):
    a,b=np.array(a,float),np.array(b,float); v=np.array([[(a,b)[i>>k&1][k] for k in range(3)] for i in range(8)])
    f=[(0,2,3),(0,3,1),(4,5,7),(4,7,6),(0,1,5),(0,5,4),(2,6,7),(2,7,3),(0,4,6),(0,6,2),(1,3,7),(1,7,5)]; add(v[np.array(f)],c)
def tube(pts,rad,c,n=7,flat=1.0,up=(0,1,0)):
    pts=np.array(pts,float); up=np.array(up,float); rows=[]
    for k in range(len(pts)):
        t=pts[min(k+1,len(pts)-1)]-pts[max(k-1,0)]; t/=np.linalg.norm(t); sd=np.cross(t,up); sd/=np.linalg.norm(sd); u=np.cross(sd,t)
        a=np.arange(n)*2*np.pi/n+np.pi/n; rows.append(pts[k]+rad[k]*(np.cos(a)[:,None]*sd+flat*np.sin(a)[:,None]*u))
    f=[]
    for k in range(len(rows)-1):
        for j in range(n):
            a,b,cc,e=rows[k][j],rows[k][(j+1)%n],rows[k+1][j],rows[k+1][(j+1)%n]; f+=[(a,b,e),(a,e,cc)]
    for end,sgn in ((0,1),(-1,-1)):
        m=rows[end].mean(0)
        for j in range(n): f.append((m,rows[end][(j+1)%n],rows[end][j]) if sgn>0 else (m,rows[end][j],rows[end][(j+1)%n]))
    add(np.array(f),c)
# copertina di cuoio e blocco delle pagine
LEA=np.array([74,48,36.]); 
for sg in (-1,1):
    box((min(0,sg*(W/2+.13)),-.10,-D/2-.13),(max(0,sg*(W/2+.13)),-.01,D/2+.13),LEA)
    for u in range(7):          # i fogli sotto, sfalsati
        f0=.012*R.rand(); xs=np.linspace(0,W/2-.02*u+f0,14)*sg; y=page(xs)*(1-u/7.5)-.012-.0*u
        for zed,sn in ((D/2-.012*u,1),(-D/2+.012*u,-1)):
            q=[]
            for a in range(13):
                p=[(xs[a],y[a],zed),(xs[a+1],y[a+1],zed),(xs[a+1],-.01,zed),(xs[a],-.01,zed)]; q+=[(p[0],p[1],p[2]),(p[0],p[2],p[3])]
            add(q,np.array([128,113,90.])*(.95-.07*(u%2)))
        a=xs[-1]; add([[(a,y[-1],-D/2),(a,y[-1],D/2),(a,-.01,D/2)],[(a,y[-1],-D/2),(a,-.01,D/2),(a,-.01,-D/2)]],np.array([132,117,94.])*(.95-.07*(u%2)))
for sx in (-1,1):               # angoli d'ottone
    for sz in (-1,1):
        cx,cz=sx*(W/2+.14),sz*(D/2+.14); add([[(cx,-.0,cz),(cx-sx*.42,-.0,cz),(cx,-.0,cz-sz*.42)]],[122,92,46])
# i luoghi: un cartoncino incollato, e la costruzione vera sopra
PAINT=dict(moor_rocks=(108,110,108),moor_stone=(126,128,128),moor_wood=(112,86,58),moor_iron=(74,76,84),moor_shell=(178,170,150),moor_dead=(70,56,48),moor_reeds=(136,122,74))
FREE={'mill','tower'}; SCALE=2.25*K
GONE={}
def ring(at,rad,c,lift=.035,n=26,seed=0,edge=(142,132,114)):
    q=np.random.RandomState(seed); a=np.arange(n)*2*np.pi/n; r=rad*(1+.09*(q.rand(n)-.5)); x=at[0]*K+np.cos(a)*r; z=at[1]*K+np.sin(a)*r
    y=np.full(n,max(ground(x,z).max(),ground(np.array([at[0]*K]),np.array([at[1]*K]))[0])+lift*.6); m=np.array([at[0]*K,y.mean(),at[1]*K]); f,g=[],[]
    for j in range(n):
        k=(j+1)%n; A,B=np.array([x[j],y[j],z[j]]),np.array([x[k],y[k],z[k]]); i=.955; Ai,Bi=m+(A-m)*i,m+(B-m)*i
        f+=[(m,Bi,Ai)]; g+=[(A,Ai,Bi),(A,Bi,B),(A,B,B-[0,.06,0]),(A,B-[0,.06,0],A-[0,.06,0])]
    add(f,c); add(g,edge); return y.mean()
SIZE=dict(stones=.47,oak=.44,springs=.40,tower=.46,ridge=.52,mill=.46,bog=.52,nest=.46)
tops={k:ring(p['at'],SIZE[k],(70,96,72) if k in FREE else ((60,46,58) if k not in ('ridge','springs') else (98,94,84)),seed=n) for n,(k,p) in enumerate(places.items())}
lt=ring(LAIR,.66,(60,40,52),seed=9)
for sp in range(3):             # le pozze della Fonte
    a=sp*2.1+.5; c=np.array(places['springs']['at'])*K+np.array([np.cos(a),np.sin(a)])*.21
    for rr,cc,l in ((.13,(150,146,132),.012),(.095,(52,112,116),.02)):
        an=np.arange(9)*2*np.pi/9; m=np.array([c[0],tops['springs']+l,c[1]]); P2=m+np.stack([np.cos(an)*rr,0*an,np.sin(an)*rr],1); add([(m,P2[(j+1)%9],P2[j]) for j in range(9)],cc)
an=np.arange(20)*2*np.pi/20
for rr,cc,l in ((.50,(46,20,36),.008),(.36,(74,20,46),.014),(.2,(118,30,70),.02)):
    m=np.array([LAIR[0]*K,lt+l,LAIR[1]*K]); P2=m+np.stack([np.cos(an)*rr,0*an,np.sin(an)*rr],1); add([(m,P2[(j+1)%20],P2[j]) for j in range(20)],cc)
for kind,off,n,at,_ in d['parts']:
    if kind=='moor_oak': continue
    v=raw[off//4:off//4+n*3].reshape(-1,3).astype(float); c0=np.array(PAINT[kind],float); best=None
    for k,p in places.items():
        if np.hypot(at[0]-p['at'][0],at[1]-p['at'][1])<p['r']+3: best=(p['at'],tops[k],k)
    if np.hypot(at[0]-LAIR[0],at[1]-LAIR[1])<40: best=(LAIR,lt,'lair')
    hh=height(np.array([at[0]]),np.array([at[1]]))[0]
    if best:
        c,top,k=best; s=SCALE if k!='ridge' else 1.45*K
        if k=='lair': s=1.95*K
        p=np.stack([c[0]*K+(v[:,0]-c[0])*s,top+(v[:,1]-hh)*s*1.35,c[1]*K+(v[:,2]-c[1])*s],1)
        if k in FREE: c0=c0*.8+np.array([96,150,104])*.25
        add(p,c0)
    elif max(abs(at[0]),abs(at[1]))<246:
        g=ground(np.array([at[0]*K]),np.array([at[1]*K]))[0]; s=1.5*K if max(abs(at[0]),abs(at[1]))>225 else 2.0*K
        add(np.stack([at[0]*K+(v[:,0]-at[0])*s,g+(v[:,1]-hh)*s*1.5,at[1]*K+(v[:,2]-at[1])*s],1),c0*.72)
# il quarto in fiore: cespugli di carta, non un rettangolo
def bush(x,z,r,green,top):
    g=ground(np.array([x]),np.array([z]))[0]; a=np.arange(5)*2*np.pi/5+R.rand()*6; b=np.stack([x+np.cos(a)*r,np.full(5,g-.01),z+np.sin(a)*r],1); m=np.stack([x+np.cos(a+.6)*r*.8,np.full(5,g+r*.9),z+np.sin(a+.6)*r*.8],1); t=np.array([x,g+r*1.6,z]); f=[];q=[]
    for j in range(5):
        k=(j+1)%5; f+=[(b[j],m[j],b[k]),(b[k],m[j],m[k])]; q.append((m[j],t,m[k]))
    add(f,green); add(q,top)
near=lambda x,z,m=.62:any(np.hypot(x-p['at'][0]*K,z-p['at'][1]*K)<SIZE[k]+.06 for k,p in places.items()) or np.hypot(x-LAIR[0]*K,z-LAIR[1]*K)<.75
def onpath(x,z):
    for a,b,c,e in paths:
        A,B=np.array([a,b])*K,np.array([c,e])*K; u=np.clip(np.dot([x-A[0],z-A[1]],B-A)/np.dot(B-A,B-A),0,1); q=A+(B-A)*u
        if np.hypot(x-q[0],z-q[1])<.075: return True
    return False
n=0
while n<420:
    x,z=R.uniform(-2.32,-.35),R.uniform(-.33,2.32)
    if near(x,z) or onpath(x,z) or noise(np.array([[x*2.2,z*2.2,3.]]),5)[0]<.40: continue
    bush(x,z,R.uniform(.024,.050),(64,78,44),(158,122,44) if R.rand()<.8 else (122,94,42)); n+=1
n=0
while n<230:                    # erica e ciuffi altrove
    x,z=R.uniform(-2.3,2.3),R.uniform(-2.3,2.3)
    if (x<-.3 and z>-.4) or near(x,z) or onpath(x,z) or noise(np.array([[x*2.,z*2.,9.]]),6)[0]<.5: continue
    bush(x,z,R.uniform(.022,.04),(58,64,48),(104,72,92) if R.rand()<.45 else (82,90,62)); n+=1
# la mano destra: guanto di cuoio, indice teso
GL=np.array([70,50,40.]); TIP=np.array([1.31+.02,0,-.83+.33]); TIP[1]=ground(np.array([TIP[0]]),np.array([TIP[2]]))[0]+.10
GR=np.array([58,68,80.])
def hand(tip,yaw,s,mirror=1,c=GR,point=True):
    first=len(tri)
    # locale: le dita verso -z, il palmo sotto; la punta dell'indice nell'origine
    F=lambda pts,rad,cc=c,**k:tube(pts,rad,cc,**k)
    F([(0,0,0),(0,.035,.10),(0,.095,.30),(0,.17,.52),(.01,.20,.74)],[.040,.066,.072,.080,.088])
    for k,(xo,l) in enumerate(((.17,.0),(.335,.03),(.475,.09))):   # le altre dita, chiuse
        F([(xo-.01,-.02+.02*k,.66+l),(xo,-.05,.52+l),(xo,.05,.40+l),(xo,.17,.44+l),(xo,.215,.74)],[.052,.066,.074,.080,.086])
    F([(.22,.10,.50),(.08,.02,.50),(-.09,.02,.60),(-.13,.09,.80),(-.02,.13,1.02)],[.050,.066,.074,.084,.10])  # il pollice
    F([(.21,.16,.66),(.22,.17,.80),(.21,.16,1.05),(.20,.16,1.26)],[.26,.30,.285,.20],flat=.50,n=9)             # il palmo
    F([(.20,.16,1.20),(.20,.17,1.34),(.20,.19,1.62)],[.215,.235,.27],flat=.80,n=9,cc=np.array([74,86,98.]))   # il polsino
    F([(.20,.18,1.50),(.20,.24,2.1),(.20,.34,4.6)],[.29,.32,.37],flat=.9,n=9,cc=np.array([36,50,60.]))        # la manica
    F([(.20,.175,1.36),(.20,.18,1.40)],[.25,.25],flat=.80,n=9,cc=np.array([150,112,50.]))
    ca,sa=np.cos(yaw),np.sin(yaw)
    for k in range(first,len(tri)):
        p=tri[k]*[mirror,1,1]*s; p=p if mirror>0 else p[:,::-1]
        tri[k]=np.stack([p[...,0]*ca+p[...,2]*sa,p[...,1],-p[...,0]*sa+p[...,2]*ca],-1)+tip
import os
if not os.environ.get('SHUT'): hand(TIP,.20,.92)
# il pollice sinistro che tiene il libro
if not os.environ.get('SHUT'): tube([(-2.52,.32,1.92),(-2.70,.36,2.02),(-2.98,.34,2.16),(-3.28,.18,2.30),(-3.6,-.05,2.5)],[.075,.125,.13,.145,.17],GL,n=8)
# il filo della strada, dal domatore al segnale
def thread(pts,c=(214,128,34),r=.021):
    q=[]
    for (a,b),(c1,e) in zip(pts[:-1],pts[1:]):
        for u in np.linspace(0,1,14,endpoint=False): q.append((a+(c1-a)*u,b+(e-b)*u))
    q.append(pts[-1]); q=np.array(q)*K; y=np.maximum(ground(q[:,0],q[:,1]),.26)+.04; tube(np.stack([q[:,0],y,q[:,1]],1),[r]*len(q),c,n=5)
ME=(66,-32); thread([ME,(30,-50),(0,-75),(131*.45,-79.4),(131*.76,-82)])
p=np.array([131*K-.38,0,-82*K]); p[1]=ground(p[:1],p[2:])[0]
tube([p,p+[0,.42,0]],[.012,.012],(190,180,160),n=5,up=(1,0,0)); f0,f1=p+[0,.42,0],p+[0,.25,0]
add([[f0,p+[.24,.335,.02],f1],[f0,f1,p+[.24,.335,.02]]],(214,92,30))
T=np.concatenate(tri); C=np.concatenate(col)/255
N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
np.concatenate([T[:,::-1].reshape(-1,3),np.repeat(N,3,0),np.repeat(np.clip(C,0,1),3,0)],1).astype(np.float32).tofile(L+'book.bin')
# la pagina, a faccette
gx=np.unique(np.concatenate([np.linspace(-W/2,W/2,62),[-.03,0,.03,-.09,.09,-.18,.18]])); gz=np.linspace(-D/2,D/2,54)
A,B=np.meshgrid(gx,gz); J=(abs(A)>.2)&(abs(A)<W/2-.01)&(abs(B)<D/2-.01); A2=A+J*(R.rand(*A.shape)-.5)*.06; B2=B+J*(R.rand(*A.shape)-.5)*.06; Y=ground(A2,B2); v=np.stack([A2,Y,B2],-1); f=[]
for i in range(len(gz)-1):
    for j in range(len(gx)-1):
        a,b,c,e=v[i,j],v[i,j+1],v[i+1,j],v[i+1,j+1]; f+=[(a,b,c),(b,e,c)] if (i+j)%2 else [(a,b,e),(a,e,c)]
f=np.array(f).reshape(-1,3); q=f.reshape(-1,3,3); n=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0]); n/=np.linalg.norm(n,axis=1,keepdims=True); up=n[:,1]<0; n[up]*=-1; q[~up]=q[~up][:,::-1]; f=q.reshape(-1,3)
np.concatenate([f,np.repeat(n,3,0),(f[:,0:1]+W/2)/W,(f[:,2:3]+D/2)/D],1).astype(np.float32).tofile(L+'page.bin')
json.dump(dict(tops={k:float(v) for k,v in tops.items()},lair=float(lt),me=[ME[0]*K,float(ground(np.array([ME[0]*K]),np.array([ME[1]*K]))[0]),ME[1]*K],size=SIZE),open(L+'info.json','w'))
print(len(T),len(f)//3)
