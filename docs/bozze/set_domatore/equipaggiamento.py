"""BOZZA, fuori dal gioco e dal forno: equipaggiamento urban / dark fantasy per Corvi e Abissi.

    python3 docs/bozze/set_domatore/equipaggiamento.py magpie <cartella>     (anche bones, angler, wreck)
"""
import sys; import os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..','tools'))
import numpy as np, tamer_wardrobe as w, tamer_model as tm, wardrobe_crows as cr
from PIL import Image
from wardrobe_core import *
V=lambda *a: np.array(a,float); CH={"chest":1}; HIP={"hips":1}
NIGHT=hexes("050607 0a0c0e 121518 1b2024 283036 3d474e"); INKC=hexes("060606 0c0c0d 151517 202023 2e2f32 45474b")
PALE=hexes("17191a 303436 535856 7a7d77 a19f94"); STEEL=hexes("08090a 15181a 282d30 434a4e 697277 98a1a3")
BONEC=hexes("0f0e0c 24221e 45413a 6b665b 928b7c b8b09d"); LEATH=hexes("070504 120c09 21160f 352419 4d3726")
OIL=hexes("060807 0d1110 171d1b 232b28 343f3a 505d55"); RUB=hexes("050606 0b0d0d 141717 1f2424 2e3535"); BRASSC=hexes("0f0c07 2a2213 4d3f22 786334 a58a4c")
ROPE=hexes("120d08 33271a 5a4730 84694a"); GLOW=V(140,220,190); BLUE=hexes("0a1218 15262f 24414d 3c6272 5f8a99")
tm.GLOWS+=[GLOW]
def cloth(sc,base=.20,seed=1,am=.5): return paint_plain(sc,base,seed,(9,5,9),am,.70)
def metal(sc,seed,base=.20):
    def go(t):
        p=t["p"]; o=shade(t,sc,base+t["lit"]*.62+(noise(p*26,seed)-.5)*.30+(noise(p*V(8,60,8),seed+1)-.5)*.16)
        e=(t["u"]<.05)|(t["u"]>.95)|(t["v"]<.07)|(t["v"]>.93); return line(sc[-1],o,e&(noise(p*20,seed+2)>.35),.55)
    return go
tm.PAINTERS.update(night=cloth(NIGHT,.20,1201),ink=cloth(INKC,.16,1202),pale=cloth(PALE,.26,1203,.35),steel=metal(STEEL,1204,.12),bonep=metal(BONEC,1205,.16),leath=cloth(LEATH,.22,1206,.3),oil=cloth(OIL,.20,1207,.65),rub=cloth(RUB,.22,1208,.3),brassg=metal(BRASSC,1209,.10),ropeg=cloth(ROPE,.2,1210,.2),blue=cloth(BLUE,.2,1211),dark2=cloth(INKC,.02,1212,.1),
 glowg=lambda t: np.tile(GLOW,(len(t["p"]),1)))
tm.PAINTERS["cargo"]=tm.PAINTERS["ink"]
# --- attrezzi
def wsleeve(m,s,spots,paint): tm.sleeve(m,s,spots,paint)
def torso(m,levels,paint,n=14): shell(m,"jacket",levels,paint,n)
def ribbon(m,path,wide,wt,paint="leath",thick=.006,front=(0,0,1)):
    path=[V(*p) for p in path]; snake(m,"strap",path,[(wide,thick)]*len(path),4,(lambda k:wt(path[k][1])) if callable(wt) else (lambda k:wt),paint,front=front)
B=lambda y: blend(BODY,y)
def around(rx,rz,y0,y1,deg0,deg1,out,cz=0,n=7,tilt=0,lift=0,rows=3):
    """Una lastra curva sul busto."""
    a=np.radians(np.linspace(deg0,deg1,n)); g=[]
    for k in np.linspace(0,1,rows):
        y=y0+(y1-y0)*k; o=out+lift*k
        g.append([V((np.interp(y,rx[0],rx[1])+o)*np.sin(q),y+tilt*np.sin(q)**2,cz+(np.interp(y,rz[0],rz[1])+o)*np.cos(q)) for q in a])
    return np.array(g)
RX=((.90,1.0,1.12,1.24,1.34,1.41),(.150,.150,.150,.176,.160,.10)); RZ=((.90,1.0,1.12,1.24,1.34,1.41),(.118,.116,.110,.128,.110,.085))
def lama(m,y0,y1,a,b,out,paint,wt=None,thick=.014,**k):
    o=around(RX,RZ,y0,y1,a,b,out+thick,**k); i=around(RX,RZ,y0,y1,a,b,out,**k)
    slab(m,"plate",o,i,(lambda r,c:wt) if wt else (lambda r,c:B(o[r,c,1])),paint,"dark2",paint,False)
def shoulder(m,s,n,paint,size=1.0,flare=.016,start=-.01,step=.055,half=74,point=0):
    """Spallaccio a lame sovrapposte, ognuna sopra la successiva."""
    for k in range(n)[::-1]:
        d=start+step*k; r=(.098-.006*k)*size
        spots=[(d,r*.86,r*.98),(d+.045,r,r*1.06),(d+.088+point*.4,r+flare,r*1.08+flare*.7)]
        wt=mixed({"chest":.75,"arm"+s:.25},{"arm"+s:1},min(1,.25+k*.38)); outside(m,"plate",s,spots,half-4*k,wt,paint,"dark2",paint,7,.012)
def trouser(m,paint="ink",f=1.0,low=.375):
    for s in "LR":
        k=1 if s=="L" else -1
        rows=[ring((x*k,y,z),rx*f,rz*f,9,20) for x,y,z,rx,rz in ((.066,.955,0,.078,.104),(.086,.82,.002,.086,.098),(.100,.66,.008,.086,.096),(.107,.53,.014,.082,.092),(.109,.455,.010,.080,.090),(.110,.405,.002,.096,.102),(.110,low,0,.090,.096))]
        ww=[(.40,{"shin"+s:1}),(.475,{"shin"+s:.5,"thigh"+s:.5}),(.55,{"thigh"+s:1}),(.84,{"thigh"+s:1}),(.95,{"hips":.7,"thigh"+s:.3})]
        m.sheet("cargo",rows,lambda r,c,rows=rows,ww=ww:blend(ww,rows[r][c][1]),True,s=="R",paint=paint)
def pocket(m,s,y=.68,paint="ink"):
    k=1 if s=="L" else -1; tm.box(m,(.188*k,y,.012),(.016,.070,.050),{"thigh"+s:1},paint,turn=6*k)
def thighstrap(m,s,y,paint="leath"):
    k=1 if s=="L" else -1; c=V(.100*k,y,.006); loop(m,"strap",c,(.087,0,0),(0,0,.098),.0085,lambda p:{"thigh"+s:1},paint,12,4)
def knee(m,s,paint,y=.475,big=1.0):
    k=1 if s=="L" else -1; a=np.radians(np.linspace(-62,62,5)); g=[]
    for less in (0,.012): g.append([[V(.107*k+(.094*sc-less)*np.sin(q),y+dy,.012+(.108*sc-less+pz)*np.cos(q)) for q in a] for dy,sc,pz in ((.085*big,.92,0),(.03,1.0,.016),(-.04,.98,.012),(-.105*big,.94,-.004))])
    slab(m,"plate",g[0],g[1],lambda r,c:{"shin"+s:.55,"thigh"+s:.45} if r<2 else {"shin"+s:1},paint,"dark2",paint)
def greave(m,s,paint):
    k=1 if s=="L" else -1; a=np.radians(np.linspace(-80,80,6)); g=[[[V(.110*k+(r-l)*np.sin(q),y,-.004+(r-l)*1.06*np.cos(q)) for q in a] for y,r in ((.40,.100),(.30,.094),(.17,.080),(.12,.086))] for l in (0,.012)]
    slab(m,"plate",g[0],g[1],lambda r,c:{"shin"+s:1},paint,"dark2",paint)
def glove(m,s,paint,cuff=(.40,.070),plates=None):
    fo={"fore"+s:1}; d,r=cuff; tm.cuffed(m,"bracer",s,[(d,r-.006,r-.002),(d+.006,r+.006,r+.010),(.470,.060,.064),(.525,.038,.050)],lambda q:fo,paint,1.2); bare_hand(m,s,palm=paint)
    if plates: 
        for k in range(3): outside(m,"plate",s,[(.33+.055*k,.082-.007*k,.086-.007*k),(.395+.055*k,.084-.008*k,.088-.008*k)],62,fo,plates,"dark2",plates,5,.010)
def collar_up(m,high,paint,lining,open_=48,flare=.05,w0=.094):
    a=np.linspace(open_,360-open_,13); f=lambda k,o:[V((w0+flare*k-o)*np.sin(np.radians(t)),1.395+high*k*(1 if 75<t<285 else .72),-.006+(w0*.96+flare*k-o)*np.cos(np.radians(t))) for t in a]
    slab(m,"plate",[f(k,0) for k in (0,.5,1)],[f(k,.010) for k in (0,.5,1)],lambda r,c:CH,paint,lining,paint,True)
def tanks(m): pass
# ================= CORVI
def hood_beak(m):
    """Cappuccio di tela aderente con la visiera d'acciaio a becco, alzata sulla fronte."""
    own_head(m)
    a=np.radians(np.linspace(62,298,13)); rows=[]
    for y,rx,rz,cz in ((1.808,.02,.03,-.03),(1.796,.075,.090,-.022),(1.750,.120,.138,-.016),(1.680,.128,.150,-.022),(1.590,.114,.140,-.030),(1.510,.104,.122,-.030),(1.44,.140,.146,-.024)):
        rows.append([V(rx*np.sin(q),y,cz+rz*np.cos(q)) for q in a])
    f=lambda r,c:HEAD if r<5 else {"head":.5,"neck":.3,"chest":.2}
    slab(m,"hoodx",rows,[[p*V(.93,1,.93) for p in r] for r in rows],f,"night","dark2","ink")
    # calotta sopra la fronte e visiera a becco
    g=[]
    for less in (0,.012):
        g.append([[V((wd-less)*np.sin(q),y-dy*abs(np.sin(q))**2,z0+(ln-less)*np.cos(q)**(1.0 if ln<.17 else 2.1)) for q in np.radians(np.linspace(-88,88,9))] for y,wd,ln,z0,dy in ((1.822,.050,.050,-.02,0),(1.800,.118,.132,-.014,.02),(1.748,.140,.166,-.010,.03),(1.718,.146,.235,-.010,.022),(1.668,.142,.330,-.010,-.030))])
    slab(m,"plate",g[0],g[1],lambda r,c:HEAD,"steel","dark2","steel")
    for s in (1,-1): puck(m,"plate",(.142*s,1.722,.010),(s,0,.1),.022,.012,HEAD,"brassg",8,.5)
def hands_mag(m):
    glove(m,"L","leath",(.36,.074),"steel"); glove(m,"R","leath",(.43,.066))
def dress_mag(m):
    """Giubbotto corto nero e bianco sporco, spallaccio a lame, tracolla, due code di tela."""
    tm.legs(m,.86); trouser(m,"ink",.93); tm.trunk(m)
    torso(m,[(1.415,.102,.092,-.005),(1.355,.166,.118,0),(1.25,.190,.140,.004),(1.15,.186,.138,.004),(1.085,.172,.130,.004),(1.075,.160,.120,.004),(1.03,.158,.119,.004)],"night")
    # carré bianco: la gazza è nel taglio
    lama(m,1.375,1.215,28,152,.018,"pale",thick=.006,n=9,rows=4); lama(m,1.375,1.215,208,332,.018,"pale",thick=.006,n=9,rows=4)
    for y in (1.36,1.28,1.20,1.12): tm.box(m,(.012,y,np.interp(y,(1.12,1.2,1.28,1.36),(.146,.148,.144,.128))),(.007,.026,.006),B(y),"steel")
    collar_up(m,.15,"night","ink",40,.045)
    sl=[(-.03,.044,.064),(.015,.080,.088),(.09,.086,.090),(.18,.078,.082),(.255,.072,.076),(.30,.070,.074),(.36,.068,.072),(.43,.064,.068),(.445,.056,.060)]
    for s in "LR": tm.sleeve(m,s,sl,"night")
    shoulder(m,"R",4,"steel",1.16,.026,-.03,.054,82)
    tm.cuffed(m,"band","L",[(.02,.084,.092),(.10,.091,.095),(.19,.083,.087)],lambda d:{"armL":1},"pale")
    for d in (.215,.235): loop(m,"strap",tm.along(d),INWARD*.078,(0,0,.083),.006,lambda p:{"armL":1},"pale",10,4)
    # tracolla con la borsa dietro il fianco
    ribbon(m,[(.140,1.375,-.02),(.112,1.33,.120),(.040,1.23,.156),(-.050,1.12,.152),(-.140,1.01,.100),(-.180,.96,.0)],.020,B)
    tm.box(m,(-.175,.935,-.090),(.060,.085,.095),{"hips":.8,"spine":.2},"leath",turn=28); tm.box(m,(-.200,.975,-.095),(.045,.040,.100),{"hips":.8,"spine":.2},"ink",turn=28)
    for s in "LR": thighstrap(m,s,.74)
    pocket(m,"L"); thighstrap(m,"R",.64); knee(m,"L","steel"); knee(m,"R","steel")
    # le code, strette, dalla cintura dietro
    for s in "LR":
        k=1 if s=="L" else -1; ys=(.985,.80,.62,.44,.28); rows=[]
        for less in (.0,.010): rows.append([[skirt_at(y,dg,s,.004+.012*(j/4)-less) for dg in ((128+6*j,143+4*j,158+2*j,172-1*j))] for j,y in enumerate(ys)])
        rows=[[[p-V(0,.09*(c==1)+.05*(c==2),0)*(j==4) for c,p in enumerate(r)] for j,r in enumerate(g)] for g in rows]
        W=[[hung(max(ys[j],.22),dg,s) for dg in (131,146,160,172)] for j in range(5)]
        slab(m,"coattail",rows[0],rows[1],lambda r,c,W=W:W[r][c],"night","pale","ink",s=="R")
def head_bone(m):
    """Mezzo elmo di cranio: corto, chiuso sulla testa, il becco fa da visiera."""
    own_head(m)
    up=axis_rot((1,0,0),6); at=lambda x,y,z: up@V(x,y,z)+V(0,1.722,-.012); g=[]
    for less in (0,.012):
        rows=[]
        for z,wd,hi,dp in ((-.158,.045,.030,.10),(-.130,.112,.070,.10),(-.060,.142,.098,.075),(.030,.148,.104,.050),(.105,.132,.088,.028),(.165,.090,.062,.020),(.230,.058,.040,.022),(.300,.030,.018,.034),(.345,.006,-.010,.036)):
            rows.append([at((wd-less)*np.sign(np.sin(q))*abs(np.sin(q))**.85,(hi-less)*np.cos(q) if np.cos(q)>0 else dp*np.cos(q)*1.0,z) for q in np.radians(np.linspace(-118,118,11))])
        g.append(rows)
    slab(m,"plate",g[0],g[1],lambda r,c:HEAD,"bonep","dark2","bonep")
    for s in (1,-1):
        puck(m,"socketx",at(.128*s,.030,.088),(s,.30,.42),.036,.012,HEAD,"dark2",8,.80,sunk=.4)
        ribbon(m,[at(.138*s,-.03,.0),(.112*s,1.60,.035),(.080*s,1.53,.070)],.011,HEAD,thick=.005)
    # tela nera sulla nuca
    a=np.radians(np.linspace(84,276,10)); rows=[[V(rx*np.sin(q),y,-.02+rz*np.cos(q)) for q in a] for y,rx,rz in ((1.74,.124,.138),(1.62,.112,.134),(1.52,.104,.120),(1.42,.140,.142))]
    slab(m,"hoodx",rows,[[p*V(.94,1,.94) for p in r] for r in rows],lambda r,c:HEAD if r<2 else {"head":.4,"neck":.3,"chest":.3},"ink","dark2","ink")
def hands_bone(m):
    for s in "LR": glove(m,s,"leath",(.33,.074),"bonep")
def dress_bone(m):
    """Corazza a lame d'osso su un gilè nero: spallacci larghi, vita stretta, scarselle, schinieri."""
    tm.legs(m,.86); trouser(m,"ink",.92); tm.trunk(m)
    torso(m,[(1.415,.100,.090,-.005),(1.35,.160,.114,0),(1.24,.180,.132,.006),(1.12,.154,.114,.004),(1.02,.152,.118,.0),(.95,.166,.128,0)],"night")
    for k,(y,dy) in enumerate(((1.360,.050),(1.290,.046),(1.222,.043),(1.156,.040),(1.094,.036))):
        o=.014+.002*(4-k)
        for a,b in ((9,100-9*k),(260+9*k,351)): lama(m,y,y-dy,a,b,o+.006,"bonep",thick=.014,lift=.004,tilt=.052,n=7)
    lama(m,1.375,1.03,-7,7,.030,"bonep",thick=.016,n=3,rows=5)
    for y in (1.33,1.24,1.15,1.06): lama(m,y,y-.075,164,196,.018,"bonep",thick=.018,n=3,lift=.012)
    collar_up(m,.10,"bonep","dark2",58,.035,.104)
    sl=[(-.03,.044,.062),(.015,.066,.074),(.09,.066,.070),(.20,.058,.062),(.27,.056,.060),(.33,.058,.062),(.44,.056,.060)]
    for s in "LR": tm.sleeve(m,s,sl,"night"); shoulder(m,s,4 if s=="R" else 2,"bonep",1.30 if s=="R" else 1.10,.034,-.04,.062,84); knee(m,s,"bonep")
    # cintura larga e scarselle
    loop(m,"strap",(0,.985,0),(.170,0,0),(0,0,.134),.017,lambda p:HIP,"leath",14,5)
    for k,(a,b) in ((1,(276,326)),):
        s="LR"[k]; 
        for j,(y,l) in enumerate(((.965,.115),(.870,.125))): lama(m,y,y-l,a+4*j,b-4*j,.030-.006*j+.02*j,"bonep",wt={"hips":.45-.2*j,"thigh"+s:.55+.2*j},thick=.012,lift=.030,n=5)
    # drappo dietro, stretto e lungo, strappato
    ys=(.97,.78,.58,.40,.26); dg=(150,165,180); R=[]
    for less in (0,.010): R.append([[skirt_at(y-.05*(j==4)*(c in(1,3)),d,"L" if c>=2 else "R",.006-less) for c,d in enumerate((150,165,180,165,150))] for j,y in enumerate(ys)])
    W=[[hung(max(y,.22),min(d,178),"L" if c>=2 else "R") for c,d in enumerate((150,165,180,165,150))] for y in ys]
    slab(m,"coattail",R[0],R[1],lambda r,c:W[r][c],"night","dark2","ink",True)
# ================= ABISSI
def head_dive(m):
    """Cuffia da immersione, e la maschera tonda a due vetri tirata su sulla fronte."""
    own_head(m)
    a=np.radians(np.linspace(58,302,13)); rows=[[V(rx*np.sin(q),y,cz+rz*np.cos(q)) for q in a] for y,rx,rz,cz in ((1.806,.02,.03,-.02),(1.794,.078,.092,-.014),(1.748,.119,.136,-.012),(1.68,.124,.142,-.014),(1.59,.108,.128,-.020),(1.50,.094,.110,-.022),(1.43,.104,.112,-.02))]
    slab(m,"hoodx",rows,[[p*V(.94,1,.94) for p in r] for r in rows],lambda r,c:HEAD if r<5 else {"head":.5,"neck":.3,"chest":.2},"rub","dark2","rub")
    # fronte chiusa
    f=np.radians(np.linspace(-66,66,8)); g=[[[V((rx-l)*np.sin(q),y,-.012+(rz-l)*np.cos(q)) for q in f] for y,rx,rz in ((1.812,.02,.03),(1.796,.080,.094),(1.750,.122,.140),(1.716,.127,.147))] for l in (0,.012)]
    slab(m,"hoodx",g[0],g[1],lambda r,c:HEAD,"rub","dark2","rub")
    for s in (1,-1):
        puck(m,"plate",(.056*s,1.762,.116),(.28*s,.36,1),.052,.042,HEAD,"brassg",12,.78,sunk=.45)
        puck(m,"plate",(.056*s+.009*s,1.774,.146),(.28*s,.36,1),.038,.002,HEAD,"blue",10,.5,sunk=0)
    loop(m,"strap",(0,1.735,-.008),(.137,0,0),(0,.02,.152),.010,lambda p:HEAD,"leath",16,4)
def hands_dive(m):
    for s in "LR": 
        fo={"fore"+s:1}; f=tm.sided(s); glove(m,s,"rub",(.36,.074)); 
        for d in (.385,.445): loop(m,"plate",f(tm.along(d)),f(INWARD*(.082-(d-.385)*.15)),(0,0,.086-(d-.385)*.15),.0085,lambda p:fo,"brassg",12,4)
def hose(m,path,wt,r=.024,paint="rub"):
    P=np.array(path,float); t=np.linspace(0,len(P)-1,17); q=np.array([[np.interp(u,range(len(P)),P[:,k]) for k in range(3)] for u in t]); q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
    snake(m,"hose",q,[r*(1.0 if k%2 else .80) for k in range(17)],6,lambda k:wt,paint)
def dress_dive(m):
    """Muta stagna a pannelli, imbracatura, due bombole corte, collare d'ottone e la lampada sul braccio snodato."""
    tm.legs(m,.9); trouser(m,"rub",.90); tm.trunk(m)
    torso(m,[(1.42,.106,.096,-.005),(1.355,.166,.116,0),(1.24,.184,.134,.006),(1.12,.160,.120,.004),(1.0,.160,.124,0),(.92,.172,.132,0),(.88,.168,.128,0)],"rub")
    lama(m,1.34,.98,58,122,.012,"oil",thick=.006,rows=5); lama(m,1.34,.98,238,302,.012,"oil",thick=.006,rows=5)
    sl=[(-.03,.044,.062),(.015,.072,.080),(.09,.072,.076),(.20,.064,.068),(.27,.062,.066),(.33,.064,.068),(.43,.062,.066)]
    for s in "LR": tm.sleeve(m,s,sl,"rub"); outside(m,"plate",s,[(-.005,.092,.104),(.05,.102,.110),(.115,.090,.098)],80,{"arm"+s:.8,"chest":.2},"brassg","dark2","brassg",8,.014)
    # collare: un anello imbullonato, aperto davanti sulla sciarpa
    a=np.linspace(0,360,17)[:-1]; R=[[V(rx*np.sin(np.radians(t)),y+.022*np.cos(np.radians(t))*-1,-.008+rz*np.cos(np.radians(t))) for t in a] for y,rx,rz in ((1.375,.150,.128),(1.392,.196,.158),(1.418,.200,.162),(1.432,.176,.146),(1.418,.140,.120))]
    m.sheet("collarring",R,lambda r,c:CH,True,paint="brassg")
    for t in range(20,360,40): q=np.radians(t); puck(m,"plate",(.186*np.sin(q),1.428-.022*np.cos(q),-.008+.153*np.cos(q)),(.2*np.sin(q),1,.2*np.cos(q)),.012,.010,CH,"steel",6,.4)
    # imbracatura
    for k in (1,-1):
        ribbon(m,[(.120*k,1.375,-.10),(.128*k,1.40,.0),(.112*k,1.33,.122),(.090*k,1.20,.150),(.095*k,1.05,.136)],.018,B)
    ribbon(m,[(-.165,1.165,.030),(-.100,1.165,.132),(0,1.165,.150),(.100,1.165,.132),(.165,1.165,.030)],.004,B,thick=.018)
    tm.box(m,(0,1.185,.166),(.046,.050,.024),CH,"brassg"); puck(m,"plate",(0,1.185,.190),(0,0,1),.032,.012,CH,"steel",10,.7)
    # bombole: corte, spostate a destra per la sciarpa
    for x,z in ((-.045,-.215),(-.165,-.200)):
        rows=[ring((x,y,z),r,r,9) for y,r in ((1.415,.012),(1.405,.030),(1.385,.052),(1.35,.060),(.98,.060),(.955,.050),(.945,.012))]; m.sheet("tank",rows,lambda r,c:B(max(1.12,rows[r][c][1])),True,paint="oil")
        for y in (1.30,1.06): loop(m,"strap",(x,y,z),(.063,0,0),(0,0,.063),.007,lambda p:CH,"steel",10,4)
        puck(m,"plate",(x,1.415,z),(0,1,0),.020,.034,CH,"brassg",7,.5,up=(0,0,1))
    hose(m,[(-.045,1.435,-.215),(-.020,1.50,-.19),(-.140,1.485,-.10),(-.205,1.42,.03),(-.150,1.30,.130),(-.040,1.20,.180)],CH)
    # la lampada: braccio snodato dalla spalla destra
    snake(m,"rodx",[(-.165,1.40,-.13),(-.215,1.58,-.13),(-.225,1.76,-.07),(-.215,1.83,.03)],[.013,.011,.011,.012],6,lambda k:CH,"steel")
    puck(m,"plate",(-.224,1.665,-.10),(1,0,0),.022,.02,CH,"brassg",8,.5)
    L=V(-.212,1.825,.045); way=V(.03,-.22,1); way/=np.linalg.norm(way)
    snake(m,"lampx",[L-way*.05,L-way*.02,L+way*.05,L+way*.085],[.022,.040,.046,.054],9,lambda k:CH,"brassg",front=(0,1,0)); puck(m,"glowx",L+way*.084,way,.044,.004,CH,"glowg",9,.9,sunk=0)
    # cintura di piombi, stivali con le cinghie
    loop(m,"strap",(0,.945,0),(.180,0,0),(0,0,.142),.013,lambda p:HIP,"leath",14,5)
    for t in (38,66,-38,-66,120,-120): q=np.radians(t); tm.box(m,(.186*np.sin(q),.945,.147*np.cos(q)),(.034,.036,.018),HIP,"steel",turn=t)
    for s in "LR":
        k=1 if s=="L" else -1; thighstrap(m,s,.72)
        for y,r in ((.33,.082),(.22,.074)): loop(m,"strap",(.110*k,y,-.004),(r,0,0),(0,0,r*1.08),.009,lambda p:{"shin"+s:1},"brassg",10,4)
def head_whale(m):
    """Cappuccio cerato largo, con la falda davanti."""
    own_head(m)
    a=np.radians(np.linspace(48,312,15)); rows=[]
    for y,rx,rz,cz,fz in ((1.850,.012,.02,-.03,0),(1.838,.085,.10,-.03,.0),(1.785,.140,.160,-.026,.05),(1.70,.160,.180,-.030,.055),(1.60,.146,.172,-.044,.02),(1.51,.134,.150,-.040,.0),(1.42,.196,.176,-.030,.0)):
        rows.append([V(rx*np.sin(q),y+.02*max(0,np.cos(q)),cz+rz*np.cos(q)+fz*max(0,np.cos(q))) for q in a])
    slab(m,"hoodx",rows,[[p*V(.93,1,.94)-V(0,.004,0) for p in r] for r in rows],lambda r,c:HEAD if r<5 else {"head":.45,"neck":.25,"chest":.3},"oil","dark2","leath")
    f=np.radians(np.linspace(-58,58,8)); g=[[[V((rx-l)*np.sin(q),y+dy*np.cos(q)-l*.6,-.02+(rz-l)*np.cos(q)) for q in f] for y,rx,rz,dy in ((1.846,.03,.03,0),(1.830,.100,.120,.0),(1.785,.146,.172,.004),(1.742,.166,.228,-.004))] for l in (0,.012)]
    slab(m,"hoodx",g[0],g[1],lambda r,c:HEAD,"oil","dark2","leath")
def hands_whale(m):
    glove(m,"R","leath",(.40,.070)); glove(m,"L","leath",(.33,.076),"steel")
def dress_whale(m):
    """Cerata corta e larga, stivali alla coscia, lamiere da scafo sulla spalla, cima a tracolla e l'arpione."""
    tm.legs(m,.9); trouser(m,"ink",.86); tm.trunk(m)
    torso(m,[(1.42,.110,.098,-.005),(1.36,.178,.128,0),(1.24,.205,.158,.002),(1.10,.206,.164,0),(.97,.212,.170,0)],"oil",16)
    skirt(m,"short",(30,58,86,114,142,172),(1.02,.90,.78,.66,.575),lambda y:.046+(1.02-y)*.16,lambda d,s:.575+.03*np.sin(d*.11+(s=="L")),"oil","dark2","leath")
    for y in (1.34,1.22,1.10): 
        for k in (1,-1): tm.box(m,(.030*k,y,np.interp(y,(1.10,1.22,1.34),(.170,.168,.144))),(.020,.009,.010),B(y),"brassg")
    collar_up(m,.09,"oil","dark2",50,.06,.112)
    sl=[(-.03,.046,.066),(.015,.088,.094),(.09,.094,.098),(.18,.088,.092),(.25,.078,.082),(.30,.070,.074),(.36,.069,.073),(.44,.066,.070)]
    for s in "LR": tm.sleeve(m,s,sl,"oil")
    # lamiere rivettate sulla spalla sinistra
    shoulder(m,"L",4,"steel",1.24,.012,-.03,.066,80)
    for k in range(4):
        d=-.03+.066*k+.05; f=tm.sided("L"); 
        for z in (-.05,0,.05): puck(m,"plate",f(tm.along(d)-INWARD*(.118-.008*k)*np.cos(z*9)+V(0,0,z*1.4)),f(-INWARD+V(0,0,z*8)),.0085,.008,{"armL":.8,"chest":.2},"brassg",5,.4)
    # stivali alla coscia
    for s in "LR":
        k=1 if s=="L" else -1; rows=[ring((x*k,y,z),rx,rz,9,20) for x,y,z,rx,rz in ((.099,.690,.007,.108,.116),(.100,.700,.007,.116,.124),(.103,.60,.010,.106,.114),(.108,.48,.012,.090,.100),(.110,.36,0,.080,.088),(.110,.22,-.008,.073,.083),(.110,.12,-.012,.068,.080))]
        ww=[(.08,{"foot"+s:.5,"shin"+s:.5}),(.16,{"shin"+s:1}),(.40,{"shin"+s:1}),(.475,{"shin"+s:.5,"thigh"+s:.5}),(.55,{"thigh"+s:1})]
        m.sheet("wader",rows,lambda r,c,rows=rows,ww=ww:blend(ww,rows[r][c][1]),True,s=="R",paint="rub"); loop(m,"strap",(.106*k,.555,.010),(.108,0,0),(0,0,.116),.009,lambda p:{"thigh"+s:1},"leath",12,4)
    # cima arrotolata a tracolla
    for j,(o,z) in enumerate(((0,0),(.026,.012),(-.022,.010))):
        P=[]; 
        for t in np.linspace(0,2*np.pi,21): 
            x=.170*np.cos(t)*1.05; y=1.165+.255*np.sin(t)*.92+x*1.10*-1*.55; P.append(V(x+o*.6,y+o,0)+V(0,0,(.178+z if np.sin(t+.6)>0 else -.190-z)*min(1,abs(np.sin(t+.6))*2.0)))
        snake(m,"rope",P,[.0125]*21,5,lambda k:B(max(1.10,P[k][1])),"ropeg",front=(.1,.2,1),closed_end=False)
    # l'arpione, in diagonale sulla schiena
    a,b=V(.150,.62,-.225),V(-.330,2.02,-.235); d=(b-a)/np.linalg.norm(b-a); s=np.cross(d,(0,0,1)); snake(m,"shaft",[a,(a+b)/2,b],[.015,.016,.014],6,lambda k:CH,"leath")
    snake(m,"plate",[b-d*.10,b+d*.10,b+d*.22],[.020,.013,.010],6,lambda k:CH,"steel")
    tip=b+d*.40
    for e in (1,-1):
        o=np.array([[tip,tip],[b+d*.24+s*.050*e,b+d*.22],[b+d*.13+s*.075*e,b+d*.21]]); slab(m,"plate",o+V(0,0,.007),o-V(0,0,.007),lambda r,c:CH,"steel","steel","steel",e>0)
SHAPES=dict(magpie=(hood_beak,hands_mag,dress_mag),bones=(head_bone,hands_bone,dress_bone),angler=(head_dive,hands_dive,dress_dive),wreck=(head_whale,hands_whale,dress_whale))
def make(n):
    tm.LOOK="bare"; m=Model(bones(),tm.DENSITY,2048,w.SLOTS); tm.scarf(m); tm.neck(m)
    for m.slot,f in zip(("head","hands","dress"),SHAPES[n]): f(m)
    m.finish(); m.solid=None; learn_soles(m); w.solid(m); return m
if __name__=="__main__":
    n,O=sys.argv[1:3]; m=make(n); tex=tm.paint(m,16); pose=lambda c,t: tm.pose_at(m,c,t)
    sh=[("idle",0,28,10),("idle",0,90,10),("idle",0,205,10),("run",.23,60,14)]
    Image.fromarray(np.concatenate([snapshot(m,tex,pose(c,t),a,ti,620,900,2.46,1.12,back=(92,98,104)) for c,t,a,ti in sh],1)).save(O+"/c_"+n+".png")
    import collections; print(n,len(m.tris),dict(collections.Counter(m.parts[m.part_of[t[0]]]["slot"] for t in m.tris)))
