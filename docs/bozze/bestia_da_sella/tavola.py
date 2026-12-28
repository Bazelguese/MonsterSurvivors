from PIL import Image, ImageDraw, ImageFont
F="/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-%s.ttf"
W=2400; H=2360; im=Image.new("RGB",(W,H),(13,13,17)); d=ImageDraw.Draw(im)
big=ImageFont.truetype(F%"Bold",76); h=ImageFont.truetype(F%"Bold",50); t=ImageFont.truetype(F%"SemiBold",32); s=ImageFont.truetype(F%"Bold",36)
def wrap(x,y,text,w,fill=(200,196,204)):
    line=""
    for word in text.split():
        if d.textlength(line+" "+word,font=t)>w: d.text((x,y),line,font=t,fill=fill); y+=37; line=word
        else: line=(line+" "+word).strip()
    d.text((x,y),line,font=t,fill=fill); return y+37
def shot(n,x,y,w,hh,zoom=1.0,dy=0,dx=0):
    a=Image.open(f"f_{n}.png").convert("RGB"); k=max(w/a.width,hh/a.height)*zoom; a=a.resize((round(a.width*k),round(a.height*k)),Image.LANCZOS)
    l=max(0,min(a.width-w,(a.width-w)//2+dx)); u=(a.height-hh)//2+dy; im.paste(a.crop((l,u,l+w,u+hh)),(x,y))
d.text((40,18),"LA BESTIA DA SELLA",font=big,fill=(236,228,216)); d.text((720,50),"tre bozze in 3D, fotografate nella brughiera col domatore in groppa",font=t,fill=(150,146,160))
w=760; g=20
for i,(n,a,b) in enumerate((("veltro_fuoco","1. IL VELTRO","Lungo, magro, nero come il cappotto. Il mostro diventa la sua criniera, la coda e la maschera. Fatto per correre."),
    ("mole_terra","2. LA MOLE","Bassa di testa, spalle enormi. Il mostro le cresce sulla gobba. Fatta per sfondare l'orda."),
    ("bardatura_acqua","3. LA BARDATURA","Finimenti vuoti, vecchi e arrugginiti. Il mostro ci entra e diventa il corpo che li muove."))):
    x=40+i*(w+g); shot(n+"_132",x,125,w,640,1.0,0,55); shot(n+"_18",x,775,w,440,1.12,-24)
    d.text((x,1228),a,font=h,fill=(233,176,72)); wrap(x,1290,b,w-20)
d.text((40,1440),"UN CORPO, OTTO SEGNI",font=h,fill=(236,228,216)); d.text((560,1454),"qui sulla Bardatura, ma funziona con tutti e tre i corpi",font=t,fill=(150,146,160))
w=565
for i,(n,a) in enumerate((("fuoco","Furetto: fiamme"),("acqua","Medusa: tentacoli"),("terra","Talpa: cristalli"),("natura","Lumaca: felce a ricciolo"),("aria","Colibrì: piume e ali chiuse"),("fulmine","Lemure: coda ad anelli"),("metallo","Tartaruga: punte d'acciaio"),("corruzione","Tasso: occhi sui fianchi"))):
    x=40+(i%4)*(w+g); y=1515+(i//4)*420; shot(f"bardatura_{n}_52",x,y,w,360,1.15,-10); d.text((x+4,y+364),a,font=s,fill=(236,228,216))
im.save("bestie_da_sella.png")
