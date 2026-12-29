from PIL import Image, ImageDraw, ImageFont
S="/tmp/claude-0/s/030121839073/scratchpad/"; O="/home/user/MonsterSurvivors/docs/bozze/padrone_speciale/"; R="/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-"
W,H,G,C=1100,619,28,112
F=lambda n,s: ImageFont.truetype(R+n+".ttf",s)
B=dict(
carezza=("1. La carezza","lento, zitto. Fa paura perché è gentile",[
("1a","Arriva","Cala il buio. Viene verso di te con le mani dietro la schiena, senza fretta.",0),
("1b","Si ferma","Da sotto, alle tue spalle: è altissimo e guarda solo te.",0),
("1c","Si china","Nessun ringhio. La sua faccia scende vicino alla tua.",0),
("1e","La mano","Ti posa la mano sulla testa e ti accarezza, piano. Una volta sola.",0),
("1d","Le dita si chiudono","La carezza si ferma, la mano stringe: SPAZIO adesso, non prima.",(.352,.60,.10,.052,"SPAZIO")),
("1f","Preme","A tempo sgusci via da sotto. Se no ti schiaccia in ginocchio.",0)],
[("Tu","non fai niente mentre ti accarezza. Premi una volta sola, quando stringe. Chi ha paura preme prima."),
("La camera","tutta vicina e quasi ferma. Più è calma, peggio è."),
("A quattro zampe","la stessa carezza, storta: la zampa sulla testa e la bocca aperta lì accanto.")]),
bocca=("2. Dentro la bocca","la vista che non hai mai avuto: la sua",[
("2b","Sotto c'è la bocca","In piedi: la faccia si rovescia verso il cielo e il muso si apre su di te.",0),
("2a","Si spalanca","A quattro zampe: di fronte, le mandibole che si aprono fino a terra.",0),
("2e","Ti è addosso","Un passo solo, pesante. Sei fra i suoi denti.",0),
("2h","Da dentro","Stacco: guardiamo dalla sua gola. Tu sei quella figura là in mezzo.",0),
("2d","Si chiude","La luce si stringe. Tieni SPAZIO: gli punti le mani contro i denti.",(.49,.66,.135,.075,"TIENI SPAZIO")),
("2g","Lascia","Molli al momento giusto e i denti si chiudono sul vuoto. Se no, nero.",0)],
[("Tu","tieni premuto SPAZIO per reggere, e lo lasci quando l'anello si chiude. Se molli prima, ti prende."),
("La camera","di lato, poi dentro la gola: i denti sono la cornice, e la cornice si chiude."),
("In piedi e a quattro zampe","il colpo è lo stesso, cambia solo come apre la bocca.")]),
guinzaglio=("3. Al guinzaglio","lo legavano. Adesso tocca a te",[
("3b","La prende","Allunga la mano e prende la coda della tua sciarpa. Se la gira sul pugno.",0),
("3a","Campo largo","Silenzio. Fra voi due solo una riga ocra, tesa.",0),
("3c","Primo strattone","Tira. SPAZIO a tempo e tieni i piedi a terra.",(.30,.62,.115,.06,"SPAZIO")),
("3f","Terzo strattone","Se ne sbagli troppi ti ritrovi sotto di lui, in punta di piedi.",0),
("3d","A quattro zampe","La tiene fra i denti, come faceva col suo guinzaglio.",0),
("3e","Scrolla la testa","Tre scrollate, tre volte SPAZIO. L'ultima finisce in un morso.",0)],
[("Tu","premi SPAZIO a tempo tre volte, una per strattone. Ogni volta giusta toglie un quarto del danno."),
("La camera","larga e bassa, poi si stringe a ogni strattone insieme alla distanza fra voi."),
("I mostri","chi interviene ti afferra e tira dalla tua parte: si vede che ti tengono.")]))
B["carezza_e_bocca"]=("La carezza, poi la bocca","nessun tasto: conta come giochi il giro",[
("4a","Il turno prima: arriva","È già a quattro zampe. Cala il buio e viene verso di te, piano.",0),
("4b","Ti accarezza","La zampa sulla testa. La faccia del suo padrone ti pende davanti agli occhi.",0),
("4d","E resta lì","Tutto il tuo giro, mentre scegli le mosse. Se lo mandate a terra, perde l'attacco.",0),
("5a","Il suo turno: le dita stringono","Ti piega in giù. Sopra di te si apre la bocca.",0),
("2h","Chi lo ferma?","Da dentro la sua gola. Il mondo è quasi fermo: scegli con calma chi interviene.",0),
("5e","Fra i denti","Chi interviene ci si mette in mezzo e li regge: ti arriva meno danno.",0)],
[("Il danno","metà della tua vita massima. Se un mostro interviene, da lì in giù fino a un quarto."),
("La camera","larga, poi alle tue spalle; gira piano attorno a voi mentre giochi; poi stacco dentro la gola."),
("Se ti ucciderebbe","l'ultima salvezza scatta da sola: resti con 1 di vita, una volta per duello.")])
def make(name,title,sub,cells,notes):
    n=3; im=Image.new("RGB",(W*2+G*3,150+n*(H+C+G)+3*50+30),(12,12,13)); d=ImageDraw.Draw(im)
    ft=ImageFont.truetype(S+"padrone/g.ttf",76); d.text((G,20),title,font=ft,fill=(238,228,205))
    d.text((G+d.textlength(title,font=ft)+30,60),sub,font=F("SemiBold",36),fill=(165,158,145))
    for k,(p,h,t,ring) in enumerate(cells):
        x=G+(k%2)*(W+G); y=130+(k//2)*(H+C+G)
        a=Image.open(f"{S}spec/f/{p}.jpg").convert("RGB").resize((W,H),Image.LANCZOS).point([round(255*(v/255)**.82) for v in range(256)]*3)
        if ring:
            cx,cy,r1,r2,say=ring; o=Image.new("RGBA",(W*2,H*2)); e=ImageDraw.Draw(o)
            for r,c,w in ((r1,(255,214,40,255),16),(r2,(255,255,255,255),9)): e.ellipse([2*(cx*W-r*W),2*(cy*H-r*W),2*(cx*W+r*W),2*(cy*H+r*W)],outline=c,width=w)
            o=o.resize((W,H),Image.LANCZOS); a.paste(o,(0,0),o); q=ImageDraw.Draw(a); f=F("Bold",40); l=q.textlength(say,font=f); q.text((cx*W-l/2,cy*H-r1*W-52),say,font=f,fill=(255,224,70),stroke_width=3,stroke_fill=(15,10,20))
        im.paste(a,(x,y)); d.rectangle((x,y,x+W-1,y+H-1),outline=(45,44,42))
        d.text((x,y+H+6),f"{k+1}. {h}",font=F("Bold",38),fill=(238,228,205)); f=F("SemiBold",31); d.text((x,y+H+52),t,font=f,fill=(188,182,170)); assert d.textlength(t,font=f)<W,(t,d.textlength(t,font=f))
    y=130+n*(H+C+G)+6
    for a,b in notes:
        f=F("Bold",34); d.text((G,y),a+":",font=f,fill=(226,160,50)); x=G+d.textlength(a+": ",font=f)+8; d.text((x,y),b,font=F("SemiBold",34),fill=(214,207,192)); assert x+d.textlength(b,font=F("SemiBold",34))<im.width-G,b; y+=50
    im.save(O+name+".jpg",quality=86); im.resize((im.width//2,im.height//2),Image.LANCZOS).save(f"{S}spec/{name}.jpg",quality=85); print(name,im.size)
import sys
for n,v in B.items():
    if len(sys.argv)<2 or n in sys.argv[1:]: make(n,*v)
