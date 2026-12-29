from PIL import Image, ImageDraw, ImageFont
import glob
S="/tmp/claude-0/s/012365472080/scratchpad/"; R="/home/user/MonsterSurvivors/art/fonts/"; B=S+"b/"; O="/home/user/MonsterSurvivors/docs/bozze/coro/tana/"
T=glob.glob(S+"**/g.ttf",recursive=True)
W,H,G,C=1100,619,28,118
A=[("01","Nessuno ti guarda","La conca. In mezzo c'è un mucchio di stoffa. Il domatore ci va incontro."),
("02","Sono tutti di spalle","Da vicino: decine di facce voltate dall'altra parte. Solo mani e nuche."),
("03","Una si volta","Una sola. Le altre restano di spalle."),
("04","Tutte","Un attimo dopo, tutte insieme. Nessun rumore."),
("05","Si alza","Contro la luna: non erano tante persone. È una cosa sola."),
("06 07 08","Come ti vedono","Coi loro occhi, tre stacchi veloci: ognuno lo guarda da una parte."),
("10","In mezzo a loro","Il collo gli gira attorno. Bocche aperte, ma non esce nessuna voce."),
("11","Sopra di lui","Dalle sue spalle: la testa sale, e resta lì."),
("12","Si butta","Ci si schianta dov'era. Il domatore si tuffa di lato."),
("13","Il nome","Torna al suo posto. Lo guardano tutte, orda compresa.")]
F=[("01","Mollano tutte","Decima tacca: le mani lasciano le facce, e piovono a terra."),
("03","Silenzio","Campo largo. La stoffa è vuota. Restano solo loro."),
("04","Ci cammina in mezzo","Alle spalle del domatore, fra le maschere e le braccia."),
("05","Era solo questo","Una maschera a terra, vuota. Dietro gli occhi non c'è niente."),
("06","No","Si sono rialzate, senza un rumore. Tutte verso di lui."),
("07","Il domatore","Il suo volto, fermo. Non abbassa lo sguardo."),
("08","Quella che sorride","La camera va dritta nei suoi occhi. Da lì comincia il duello.")]
V=[("01","Si voltano tutti","L'orda smette di attaccare. Tutti guardano verso di te."),
("02","Dietro non c'è nessuno","Il domatore di fronte, con la luna alle spalle. Questa inquadratura non si muove più."),
("03","Di spalle","Un battito di luna, e dietro c'è un mucchio di gente voltata. Una guarda."),
("04","Tutte","Un altro battito. Si sono girate."),
("05","Addosso","Un altro ancora. È già sopra di lui, e lui non si è voltato."),
("06","Come ti vedono","Coi loro occhi: alza la testa solo adesso."),
("07","Il nome","Si volta. E si combatte.")]
def pic(d,p):
    ims=[Image.open(f"{B}{d}/{q}.jpg").convert("RGB") for q in p.split()]
    if len(ims)==1: return ims[0].resize((W,H),Image.LANCZOS)
    im=Image.new("RGB",(W,H)); n=len(ims); w=(W-8*(n-1))//n
    for k,a in enumerate(ims):
        a=a.resize((W,H),Image.LANCZOS); x=[W//2-w//2,W//2-w//2-10,W//2-w//2+20][k]; im.paste(a.crop((x,0,x+w,H)),(k*(w+8),0))
    return im
def make(d,title,sub,cells,name):
    n=(len(cells)+1)//2; im=Image.new("RGB",(W*2+G*3,150+n*(H+C+G)),(12,12,13)); D=ImageDraw.Draw(im)
    ft=ImageFont.truetype(T[0],76); D.text((G,20),title,font=ft,fill=(238,228,205))
    D.text((G+D.textlength(title,font=ft)+30,60),sub,font=ImageFont.truetype(R+"rajdhani/Rajdhani-SemiBold.ttf",34),fill=(165,158,145))
    f1=ImageFont.truetype(R+"rajdhani/Rajdhani-Bold.ttf",38); f2=ImageFont.truetype(R+"rajdhani/Rajdhani-SemiBold.ttf",30)
    for k,(p,h,t) in enumerate(cells):
        x=G+(k%2)*(W+G); y=130+(k//2)*(H+C+G)
        im.paste(pic(d,p),(x,y)); D.rectangle((x,y,x+W-1,y+H-1),outline=(45,44,42))
        D.text((x,y+H+8),f"{k+1}. {h}",font=f1,fill=(238,228,205)); D.text((x,y+H+56),t,font=f2,fill=(180,174,162)); assert D.textlength(t,font=f2)<W,t
    im.save(O+name+".jpg",quality=86); return im
a=[make("entrance","L'ingresso","Il Coro nella tana, circa 30 secondi",A,"ingresso"),make("fall","La caduta","dalla tana al duello, circa 14 secondi",F,"caduta"),make("rise","Le 20:00","il tempo è finito e arriva lui, circa 14 secondi",V,"venti")]
s=Image.new("RGB",(sum(i.width for i in a),max(i.height for i in a))); x=0
for i in a: s.paste(i,(x,0)); x+=i.width
s.resize((s.width//3,s.height//3)).save(B+"t.jpg",quality=85); print(s.size)
