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
FIRST=list(B)
B.update(
 fedele=("IL FEDELE","Gli hanno detto di aspettare. Il guinzaglio è ancora teso, e dall'altra parte non c'è nessuno.",[("Gli occhi","Non batte le palpebre. Ti ha riconosciuto, o spera di averlo fatto."),("Di spalle","È seduto lì da così tanto che gli è cresciuto addosso un albero."),("L'agguato","Il corpo resta seduto. È solo il collo che arriva."),("Sotto metà vita","Si alza in piedi. Come una persona."),("A terra","Si sdraia, finalmente. Il guinzaglio cade.")]),
 sottana=("LA SOTTANA","Tiene i piccoli al sicuro, qui sotto. Le zampe che vedi non sono le sue.",[("Il velo","Non ha una faccia da mostrarti. Ha due luci e molta pazienza."),("Sotto l'orlo","Conta le zampe. Sono di bestie diverse, e vanno tutte a passo."),("La carezza","Lei si copre il viso. Qualcosa esce da sotto e ti cerca."),("Sotto metà vita","Alza la gonna, e ti guardano tutti."),("A terra","La stoffa si affloscia sulle gobbe. Lei le accarezza.")]),
 esca=("L'ESCA","Il tuo domatore ti saluta. Non è il tuo domatore.",[("Chi saluta","Cappotto, sciarpa, la mano alzata. Al posto della faccia, luce."),("Di fianco","Tutto il resto è buio. Due occhi piccoli, troppo lontani fra loro."),("L'invito","Smette di salutare e ti porge la mano."),("Sotto metà vita","Si accendono anche gli altri. Salutano tutti con lo stesso gesto."),("A terra","L'esca cade e continua a brillare.")]),
 coro=("IL CORO","Tante maschere, la stessa faccia. Si girano tutte insieme.",[("La voce","Aprono la bocca nello stesso momento, e ripetono l'ultimo ordine che hai dato."),("Di fianco","Sono gusci sottili. Dietro non c'è nessuno."),("Il richiamo","Si allunga verso uno dei tuoi e lo chiama per nome."),("Sotto metà vita","Il corpo cade vuoto. Le maschere restano su, e insieme fanno un volto solo."),("A terra","Un mucchio di facce. Guardano ancora te.")]),
 giostra=("LA GIOSTRA","Le ha rifatte di legno, così non se ne va più nessuna.",[("Le bestie","I corpi girano in tondo. Le teste restano ferme su di te."),("Più veloce","Il sorriso è dipinto. Gli occhi no."),("Tocca a te","Una si stacca dal giro col suo palo, e viene a prenderti."),("Sotto metà vita","Gira al contrario, così forte che le bestie volano fuori."),("A terra","Si spegne tutto. La musica continua per un po'.")]),
 veglia=("LA VEGLIA","Una candela per ogni creatura che ha perso. Per tenerle accese si sta sciogliendo.",[("Il volto","Gli è scivolato sul petto. Gli occhi sono ancora aperti."),("Di spalle","Sono tutte lì. Le conta ogni notte."),("L'offerta","Ti porge una fiamma, e vuole che la tenga tu."),("Sotto metà vita","Brucia più forte, e si consuma più in fretta."),("A terra","È quasi una pozza. Con le mani ripara l'ultima.")]))
SECOND=[b for b in B if b not in FIRST]
CROP=dict(fedele_hero=dict(cx=.42),fedele_back=dict(cy=.36),fedele_face=dict(cy=.42),esca_order=dict(cy=.40,zoom=1.14),coro_back=dict(cy=.40),veglia_back=dict(cy=.40),veglia_face=dict(cy=.42),appeso_back=dict(cy=.40),appeso_split=dict(cy=.42),appeso_face=dict(cy=.42),conciatrice_back=dict(cy=.42),conciatrice_face=dict(cy=.42),branco_face=dict(cy=.42),carcassa_face=dict(cy=.40))
from testi import THIRD_B
B.update(THIRD_B); THIRD=list(THIRD_B)
def one(b):
    name,line,c=B[b]; p=Page(1960); p.d.text((40,18),name,font=big,fill=(236,228,216)); p.wrap(44,112,line,2300,idea,(200,170,150)); z=lambda n:CROP.get(b+"_"+n,{})
    p.shot(b+"_hero",40,180,1480,1060,**z("hero")); x=1550; w=810
    p.shot(b+"_face",x,180,w,400,**z("face")); p.cap(x,590,*c[0],w); p.shot(b+"_back",x,730,w,370,**z("back")); p.cap(x,1110,*c[1],w)
    w=750; g=(W-80-3*w)//2
    for i,(n,q) in enumerate(zip(("order","split","down"),c[2:])): x=40+i*(w+g); p.shot(b+"_"+n,x,1270,w,500,**z(n)); p.cap(x,1782,*q,w)
    p.im.crop((0,0,W,1950)).save("tav_%s.jpg"%b,quality=90)
def together(first=True):
    p=Page(1860); p.d.text((40,18),"SEI BOSS" if first else "SEI BOSS, SENZA SANGUE",font=big,fill=(236,228,216)); p.wrap(44,112,"Tutti nella radura del duello, dalla vista generale: stesso posto, stessa camera, la tua squadra davanti.",2300,idea,(200,170,150))
    for i,b in enumerate(FIRST if first else SECOND): x=40+(i%2)*1175; y=180+(i//2)*555; p.shot(b+"_wide",x,y,1145,500,cy=.36); p.d.text((x+22,y+14),"%d. %s"%(i+1,B[b][0]),font=h,fill=(236,228,216))
    p.im.save("tav_insieme.jpg" if first else "tav_insieme2.jpg",quality=90)
def before_after():
    p=Page(180+6*425+10); p.d.text((40,18),"ALTRI SEI BOSS, SENZA SANGUE",font=big,fill=(236,228,216)); p.wrap(44,112,"Nella radura del duello, stessa camera. A sinistra all'inizio, a destra dopo metà vita.",2300,idea,(200,170,150))
    for i,b in enumerate(THIRD):
        y=180+i*425
        for k,n in enumerate(("wide","wide2")): p.shot(b+"_"+n,40+k*1165,y,1155,410,cx=.62,cy=.30,zoom=1.12)
        p.d.text((62,y+12),"%d. %s"%(i+1,B[b][0]),font=h,fill=(236,228,216))
    p.im.save("tav_insieme3.jpg",quality=90)
if __name__=="__main__":
    for b in sys.argv[1:]: together() if b=="insieme" else together(False) if b=="insieme2" else before_after() if b=="insieme3" else one(b)
