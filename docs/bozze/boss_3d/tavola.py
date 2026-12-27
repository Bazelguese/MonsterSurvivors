from PIL import Image, ImageDraw, ImageFont
F="/home/user/MonsterSurvivors/art/fonts/rajdhani/Rajdhani-%s.ttf"
W=2400; bg=(13,11,20); im=Image.new("RGB",(W,2130),bg); d=ImageDraw.Draw(im)
big=ImageFont.truetype(F%"Bold",78); h=ImageFont.truetype(F%"Bold",40); t=ImageFont.truetype(F%"SemiBold",31)
def wrap(x,y,text,w,font=t,fill=(196,190,206)):
    line=""
    for word in text.split():
        if d.textlength(line+" "+word,font=font)>w: d.text((x,y),line,font=font,fill=fill); y+=36; line=word
        else: line=(line+" "+word).strip()
    d.text((x,y),line,font=font,fill=fill); return y+36
def shot(n,x,y,w,hh,crop=None):
    a=Image.open(f"f_{n}.png").convert("RGB")
    if crop: a=a.crop(crop)
    k=max(w/a.width,hh/a.height); a=a.resize((round(a.width*k),round(a.height*k)),Image.LANCZOS)
    l=(a.width-w)//2; u=(a.height-hh)//2; im.paste(a.crop((l,u,l+w,u+hh)),(x,y))
def cap(x,y,title,text,w):
    d.text((x,y),title,font=h,fill=(226,84,60)); return wrap(x,y+48,text,w)
d.text((40,22),"L'ULTIMO DOMATORE",font=big,fill=(236,228,216))
d.text((40+d.textlength("L'ULTIMO DOMATORE",font=big)+28,57),"nome provvisorio, bozza in 3D fotografata nella radura del duello",font=t,fill=(150,142,164))
shot("near",40,130,1500,1000,(210,0,1830,1080))
shot("back",1570,130,790,480,(330,60,1690,900)); y=cap(1570,622,"Da dietro","Il mantello e la sciarpa ocra sono quelli del domatore, marciti.",790)
notes=[("Quattro braccia per zampe","Non ha gambe: cammina sulle mani, coi gomiti sopra le spalle."),("Due anelli spezzati","Il segno del legame, rotto, dietro la testa."),("Due braccia da persona","Tengono stretta la gabbia, come se cullassero.")]
y+=14
for a,b in notes:
    y=cap(1570,y,a,b,790)+10
w=560; g=(W-80-4*w)//3
row=[("cage","Nella gabbia","Una creatura presa e mai lasciata andare. È lei a dare gli elementi.",(300,0,1500,1080)),("order","L'ordine","Comanda col gesto del domatore: una mano piccola indica, una enorme afferra.",(430,40,1430,933)),("split","Sotto metà vita","La faccia si apre in due. Dietro ci sono denti da persona.",(330,0,1530,1080)),("down","A terra","Le costole si spalancano e la creatura si affaccia: è il momento di colpire.",(360,0,1560,1080))]
for i,(n,a,b,c) in enumerate(row):
    x=40+i*(w+g); shot(n,x,1170,w,500,c); cap(x,1684,a,b,w)
im=im.crop((0,0,W,1870)); im.save("tavola.png")
