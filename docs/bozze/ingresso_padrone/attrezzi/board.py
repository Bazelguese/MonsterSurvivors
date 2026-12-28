from PIL import Image, ImageDraw, ImageFont
S="/tmp/claude-0/s/030121839073/scratchpad/padrone/"; R="/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-"
T=S+"g.ttf"
W,H,G,C=1100,619,28,118
cells=[
("Qualcuno","In fondo, fra i corrotti, c'è qualcuno. Non si muove."),
("Più vicino","La luna si spegne per un attimo. Quando torna, è più vicino. Fermo, uguale."),
("Il buio","Si spegne ancora. Stavolta si accendono due occhi, e sono qui davanti."),
("Non sono piedi","Torna la luce. I corrotti sono spariti. Quelle non sono gambe da persona."),
("Non finisce mai","La camera sale lungo il corpo, e il corpo continua. In cima, gli occhi."),
("Si china","Senza un rumore, le mani dietro la schiena. Il domatore non arretra."),
("Il muso","La testa scende fino a lui. Lo annusa, a lungo."),
("La faccia","È la faccia di un uomo, ed è ferma. Gli occhi dentro si muovono. Se la liscia."),
("Non c'è più","Buio. Poi la luna torna, e davanti non c'è più niente. Silenzio."),
("Dietro","È alle sue spalle. Il domatore se ne accorge dal respiro. Non si volta subito."),
("Il colpo","All'improvviso, senza preavviso. Il suo mostro gli prende la mano in volo."),
("Il nome","Buio. È di nuovo laggiù, fermo, le mani dietro la schiena. Com'era all'inizio.")]
rows=6; im=Image.new("RGB",(W*2+G*3,150+rows*(H+C+G)),(12,12,13)); d=ImageDraw.Draw(im)
ft=ImageFont.truetype(T,76); d.text((G,20),"L'ingresso del Padrone",font=ft,fill=(238,228,205))
d.text((G+d.textlength("L'ingresso del Padrone",font=ft)+30,60),"solo paura, circa 45 secondi, INVIO salta",font=ImageFont.truetype(R+"SemiBold.ttf",34),fill=(165,158,145))
f1=ImageFont.truetype(R+"Bold.ttf",38); f2=ImageFont.truetype(R+"SemiBold.ttf",30)
for k,(h,t) in enumerate(cells):
    x=G+(k%2)*(W+G); y=130+(k//2)*(H+C+G)
    im.paste(Image.open(f"{S}tav/ingresso_{k+1:02d}_0.jpg").convert("RGB").resize((W,H),Image.LANCZOS),(x,y))
    d.text((x,y+H+8),f"{k+1}. {h}",font=f1,fill=(238,228,205)); d.text((x,y+H+56),t,font=f2,fill=(180,174,162)); assert d.textlength(t,font=f2)<W,t
im.save(S+"tavola_padrone.jpg",quality=88); im.resize((im.width//2,im.height//2)).save(S+"t_small.jpg"); print(im.size)
