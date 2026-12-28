from PIL import Image, ImageDraw, ImageFont
S="/tmp/claude-0/s/030121839073/scratchpad/"; O="/home/user/MonsterSurvivors/docs/bozze/caduta_e_venti_padrone/"; R="/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-"; T=S+"padrone/g.ttf"
W,H,G,C=1100,619,28,118
A=[("fall/01_2","Cede","Decima tacca: le ginocchia mollano, crolla. L'urto fa volare via l'orda."),
("fall/02_2","Gli occhi restano aperti","Da vicino. Non respira, non si muove. Ma non ha chiuso gli occhi."),
("fall/03_0","Silenzio","Campo largo. Restano solo loro, piccoli, e quella cosa piegata a terra."),
("fall/04_0","È finita","Alle spalle del domatore, che fa due passi avanti. La testa gli penzola."),
("fall/05_0","Buio","La luna si spegne per mezzo secondo. Nessun rumore."),
("fall/06_0","Ti guarda","Stessa inquadratura. Non si è mosso niente, tranne la testa."),
("fall/07_1","Il rosso","Il volto del domatore, fermo: la luce di quegli occhi gli sale in faccia."),
("fall/08_0","Dentro gli occhi","La camera ci si butta dentro. Da lì, senza stacchi, comincia il duello.")]
B=[("rise/01_0","Tutti fermi","L'orda smette di attaccare. Tutti guardano dalla stessa parte: verso di te."),
("rise/02_0","Dietro non c'è nessuno","Il domatore di fronte, la luna alle spalle. Tieni a mente il posto."),
("rise/03_1","Buio","La luna si spegne. Restano solo gli occhi dei corrotti."),
("rise/04_1","Non eri solo","Torna la luce. Stessa inquadratura. Adesso è in mezzo alle sue gambe."),
("rise/05_2","Era sopra di te","La camera sale lungo il corpo. In cima, la faccia sta già guardando giù."),
("rise/06_1","Dall'alto","Coi suoi occhi: il domatore alza la testa e lo guarda. Non scappa."),
("rise/07_0","Buio ancora","Mezzo secondo."),
("rise/08_0","Il nome","È laggiù davanti, le mani dietro la schiena. E si combatte.")]
def make(title,sub,cells,name):
    n=(len(cells)+1)//2; im=Image.new("RGB",(W*2+G*3,150+n*(H+C+G)),(12,12,13)); d=ImageDraw.Draw(im)
    ft=ImageFont.truetype(T,76); d.text((G,20),title,font=ft,fill=(238,228,205))
    d.text((G+d.textlength(title,font=ft)+30,60),sub,font=ImageFont.truetype(R+"SemiBold.ttf",34),fill=(165,158,145))
    f1=ImageFont.truetype(R+"Bold.ttf",38); f2=ImageFont.truetype(R+"SemiBold.ttf",30)
    for k,(p,h,t) in enumerate(cells):
        x=G+(k%2)*(W+G); y=130+(k//2)*(H+C+G)
        im.paste(Image.open(f"{S}fall/b/{p}.jpg").convert("RGB").resize((W,H),Image.LANCZOS),(x,y)); d.rectangle((x,y,x+W-1,y+H-1),outline=(45,44,42))
        d.text((x,y+H+8),f"{k+1}. {h}",font=f1,fill=(238,228,205)); d.text((x,y+H+56),t,font=f2,fill=(180,174,162)); assert d.textlength(t,font=f2)<W,t
    im.save(O+name+".jpg",quality=86); return im
a=make("La caduta","dalla tana al duello, circa 13 secondi",A,"caduta"); b=make("Le 20:00","il tempo è finito e arriva lui, circa 14 secondi",B,"venti")
s=Image.new("RGB",(a.width+b.width,a.height)); s.paste(a,(0,0)); s.paste(b,(a.width,0)); s.resize((s.width//2,s.height//2)).save(S+"fall/t.jpg",quality=85); print(s.size)
