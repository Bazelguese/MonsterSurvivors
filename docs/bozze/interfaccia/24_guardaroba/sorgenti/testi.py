import subprocess,sys
CSS='''@font-face{font-family:G;src:url(GG)}@font-face{font-family:R;src:url(RB)}@font-face{font-family:RS;src:url(RSS)}
*{margin:0;box-sizing:border-box}body{width:1920px;height:1080px;position:relative;overflow:hidden;font:28px RS;color:#f6e8cf}
.g{font-family:G}.a{position:absolute;white-space:nowrap}.t{font-size:88px;line-height:1}.n{font-size:128px;line-height:1}
.br{position:absolute;height:12px;background:#e08a24;clip-path:polygon(0 45%,34% 10%,100% 0,96% 62%,40% 78%,1% 100%)}
.k{font-family:R;color:#ff9d3c}.tab{font-size:44px}.off{color:OFF}.s{display:block;font:27px RS}'''
def tab(items,x,y,on,off):
    out='';
    for i,(a,b) in enumerate(items): out+='<div class="a" style="left:%dpx;top:%dpx"><span class="g tab" style="color:%s;%s">%s</span><span class="s" style="color:%s">%s</span></div>'%(x+i*XS[i] if 0 else x+XS[i],y,'#f6e8cf' if i==on else off,'border-bottom:7px solid #e08a24' if i==on else '',a,'#f6e8cf' if i==on else off,b)
    return out
XS=[0,170,340,510]
KEYS='<span class="k">A D</span> %s&emsp;&ensp;<span class="k">W S</span> tutto o un pezzo&emsp;&ensp;<span class="k">N</span> a caso&emsp;&ensp;<span class="k">INVIO</span> va bene così'
def page(n,bg,body,off):
    p='/home/user/MonsterSurvivors/'
    fonts=subprocess.run("find %s -name 'GrenzeGotisch-Bold.woff2' -o -name 'Rajdhani-Bold.ttf' -o -name 'Rajdhani-SemiBold.ttf' | grep -v godot/ | sort"%p,shell=True,capture_output=True,text=True).stdout.split()
    g=[f for f in fonts if 'Grenze' in f][0]; b=[f for f in fonts if '-Bold.ttf' in f][0]; s=[f for f in fonts if 'Semi' in f][0]
    c=CSS.replace('GG','file://'+g).replace('RSS','file://'+s).replace('RB','file://'+b).replace('OFF',off)
    open(n+'.html','w').write('<meta charset=utf-8><style>%s</style><body style="background:url(%s)">%s'%(c,bg,body))
def filo(n,bg,nome,frase,tabs,on,nomi):
    b='<div class="a g t" style="left:1440px;top:44px;font-size:72px">Cosa ti metti?</div>'
    b+='<div class="a g n" style="left:640px;top:836px;font-size:116px">%s</div><div class="br" style="left:640px;top:952px;width:%dpx"></div>'%(nome,40+52*len(nome))
    b+='<div class="a" style="left:1210px;top:826px;font-size:29px;white-space:normal;width:660px;line-height:1.15">%s</div>'%frase+tab(tabs,1210,908,on,'#a48a82')
    b+='<div class="a" style="left:640px;top:1024px">'+KEYS%'scorri il filo'+'</div>'
    for t,x,y,l in nomi: b+='<div class="a g" style="left:%dpx;top:%dpx;transform:translateX(-50%%);font-size:36px;color:%s">%s</div>'%(x,y,'#fff3dc' if l else '#f0812e',t)
    page(n,bg,b,'#a48a82')
filo('a1h','a1.png','Corvo','Un becco lungo, un cappello piatto e un mantello di penne nere.',[('Tutto','Corvo'),('Testa','Corvo'),('Mani','Corvo'),('Vestito','Corvo')],0,[('Di classe',770,640,0),('Palombaro',1632,650,0)])
filo('a2h','a2.png','Palombaro',"Elmo d'ottone con la luce accesa dentro, tuta cerata, piombi sul petto.",[('Tutto','Mescolato'),('Testa','Palombaro'),('Mani','Cervo'),('Vestito','Corvo')],1,[('Di classe',720,420,0),('Corvo',880,470,0),('Cervo',1530,470,0),('Fornaciaio',1690,500,0),('Minatore',1846,420,0)])
def campo(n,bg,nome,frase,tabs,on):
    sh='text-shadow:0 3px 0 #0b0f12,0 0 22px #0b0f12cc'
    b='<div class="a g t" style="left:1180px;top:48px;font-size:60px;color:#c9c7a4">Cosa ti metti?</div>'
    b+='<div class="a g n" style="left:1176px;top:110px;font-size:136px;%s">%s</div><div class="br" style="left:1180px;top:246px;width:%dpx"></div>'%(sh,nome,50+60*len(nome))
    b+='<div class="a" style="left:1180px;top:272px;font-size:30px;white-space:normal;width:700px;line-height:1.2">%s</div>'%frase
    b+='<div style="position:absolute;inset:820px 0 0 0;background:linear-gradient(#0d0b0600,#0d0b06d8 34%,#0d0b06f4 62%)"></div>'
    b+=tab(tabs,1180,892,on,'#cbbb8c').replace('class="a"','class="a" ')+'<div class="a" style="left:640px;top:1024px">'+KEYS%'un altro palo'+'</div>'
    page(n,bg,b,'#b9a878')
campo('b1h','b1.png','Corvo','Un becco lungo, un cappello piatto e un mantello di penne nere.',[('Tutto','Corvo'),('Testa','Corvo'),('Mani','Corvo'),('Vestito','Corvo')],0)
campo('b2h','b2.png','Palombaro',"Elmo d'ottone con la luce accesa dentro, tuta cerata, piombi sul petto.",[('Tutto','Mescolato'),('Testa','Palombaro'),('Mani','Cervo'),('Vestito','Corvo')],1)
