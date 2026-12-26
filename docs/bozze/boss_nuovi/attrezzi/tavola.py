"""Una tavola per boss: python3 tavola.py appeso carcassa ... (oppure: insieme)"""
import sys
from PIL import Image, ImageDraw, ImageFont
F="/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-%s.ttf"; W=2400; BG=(13,11,20)
big=ImageFont.truetype(F%"Bold",82); h=ImageFont.truetype(F%"Bold",42); t=ImageFont.truetype(F%"SemiBold",32); idea=ImageFont.truetype(F%"SemiBold",40)
class Page:
    def __init__(s,hh): s.im=Image.new("RGB",(W,hh),BG); s.d=ImageDraw.Draw(s.im)
    def wrap(s,x,y,text,w,font=t,fill=(200,194,210),step=38):
        line=""
        for word in text.split():
            if s.d.textlength((line+" "+word).strip(),font=font)>w: s.d.text((x,y),line,font=font,fill=fill); y+=step; line=word
            else: line=(line+" "+word).strip()
        s.d.text((x,y),line,font=font,fill=fill); return y+step
    def shot(s,n,x,y,w,hh,cx=.5,cy=.5,zoom=1.0):
        a=Image.open(f"f_{n}.png").convert("RGB"); k=max(w/a.width,hh/a.height)*zoom; a=a.resize((round(a.width*k),round(a.height*k)),Image.LANCZOS); l=min(max(round(a.width*cx-w/2),0),a.width-w); u=min(max(round(a.height*cy-hh/2),0),a.height-hh); s.im.paste(a.crop((l,u,l+w,u+hh)),(x,y))
    def cap(s,x,y,title,text,w): s.d.text((x,y),title,font=h,fill=(226,84,60)); return s.wrap(x,y+48,text,w)
B=dict(
 appeso=("L'APPESO","L'anello del legame gli passa da tempia a tempia. Non lo porta: è l'anello che porta lui.",[("L'aureola è un gancio","Sembra un santo. Poi vedi dove entra il ferro."),("Di spalle","Alla cintura, i guinzagli vuoti di chi non c'è più."),("L'ordine","Non è lui a indicare: l'anello si inclina, la catena si tende, e il braccio sale da solo."),("Sotto metà vita","Il collo si strappa. Il corpo resta appeso alla spina."),("A terra","L'anello gli cade addosso come un giogo.")]),
 carcassa=("LA CARCASSA","Davanti è viva e sorride. Dietro l'hanno già mangiata, e nessuno gliel'ha detto.",[("Il sorriso","Denti da persona. Le rughe sono gli anni passati a sorridere."),("Di fianco","Costole vuote: la luna ci passa in mezzo."),("Lo schiaffo","La pinna senza carne è una mano. Anche le balene vere ne hanno una lì dentro."),("Sotto metà vita","La mascella si sgancia. Lì dentro ci sta un mostro intero."),("A terra","Arenata su un fianco, con la lingua fuori.")]),
 legame=("IL LEGAME","Due anelli di braccia che si tengono. Nessuna vuole più farlo, nessuna riesce a smettere.",[("Il pugno","Undici dita, di mani diverse, strette attorno a un occhio."),("Dietro","I polsi mozzati di chi ha stretto per primo."),("Il cappio","Un anello scende attorno a uno dei tuoi, e si chiude."),("Sotto metà vita","L'anello si spezza: due catene di braccia che cercano. Su ogni mano si apre un occhio."),("A terra","Le prese si allentano, il pugno si apre.")]),
 conciatrice=("LA CONCIATRICE","Ha amato le sue creature fino a indossarle.",[("La bocca cucita","Certe grandi falene, da adulte, non mangiano più. Lei la bocca se l'è cucita."),("Il rovescio","Cuoio, telaio d'osso, e i segni della lama."),("La mezzaluna","L'attrezzo con cui si raschiano le pelli. Prima misura, poi taglia."),("Sotto metà vita","Gli occhi vuoti sulle ali si accendono: le pelli guardano."),("A terra","Le ali le cadono addosso come una coperta.")]),
 coronato=("IL CORONATO","Le corna non hanno mai smesso di crescere. Gli sono rientrate in faccia.",[("Il volto","Una punta nell'occhio, una nella guancia. Ai montoni succede davvero."),("Di fianco","Niente gambe: trascina la lana e il peso di tutto."),("Lo schianto","I gomiti stanno sopra la testa. La mano arriva dall'alto."),("Sotto metà vita","Un corno si spezza, e per la prima volta alza la testa. Dal buco si accende l'altro occhio."),("A terra","Le corna si piantano nel terreno e lo tengono lì.")]),
 branco=("IL BRANCO","Cinque bestie, un nodo solo. In mezzo c'è ancora il braccio che teneva i guinzagli.",[("La mano","Non ha mollato. Se lo sono mangiato tutto, tranne quello che stringeva."),("Dall'altra parte","Non ha un dietro: c'è sempre un muso che ti guarda."),("L'ordine","Il dito indica, una bestia parte e si tira dietro le altre."),("Sotto metà vita","I guinzagli si spezzano, e si azzannano fra loro."),("A terra","Crollano insieme. La mano si apre.")]))
CROP=dict(appeso_back=dict(cy=.40),appeso_split=dict(cy=.42),appeso_face=dict(cy=.42),conciatrice_back=dict(cy=.42),conciatrice_face=dict(cy=.42),branco_face=dict(cy=.42),carcassa_face=dict(cy=.40))
def one(b):
    name,line,c=B[b]; p=Page(1960); p.d.text((40,18),name,font=big,fill=(236,228,216)); p.wrap(44,112,line,2300,idea,(200,170,150)); z=lambda n:CROP.get(b+"_"+n,{})
    p.shot(b+"_hero",40,180,1480,1060,**z("hero")); x=1550; w=810
    p.shot(b+"_face",x,180,w,400,**z("face")); p.cap(x,590,*c[0],w); p.shot(b+"_back",x,730,w,370,**z("back")); p.cap(x,1110,*c[1],w)
    w=750; g=(W-80-3*w)//2
    for i,(n,q) in enumerate(zip(("order","split","down"),c[2:])): x=40+i*(w+g); p.shot(b+"_"+n,x,1270,w,500,**z(n)); p.cap(x,1782,*q,w)
    p.im.crop((0,0,W,1950)).save("tav_%s.jpg"%b,quality=90)
def together():
    p=Page(1860); p.d.text((40,18),"SEI BOSS",font=big,fill=(236,228,216)); p.wrap(44,112,"Tutti nella radura del duello, dalla vista generale: stesso posto, stessa camera, la tua squadra davanti.",2300,idea,(200,170,150))
    for i,b in enumerate(B): x=40+(i%2)*1175; y=180+(i//2)*555; p.shot(b+"_wide",x,y,1145,500,cy=.36); p.d.text((x+22,y+14),"%d. %s"%(i+1,B[b][0]),font=h,fill=(236,228,216))
    p.im.save("tav_insieme.jpg",quality=90)
if __name__=="__main__":
    for b in sys.argv[1:]: together() if b=="insieme" else one(b)
