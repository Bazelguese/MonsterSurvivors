// scritte senza contorno: al massimo un'ombra netta
const Y=(t,x,y,sz,c=WH,f='Bar',al='left',o={})=>{if(o.sh){X(t,x+o.sh,y+o.sh,sz,K,f,al,{o:0,r:o.r})}X(t,x,y,sz,c,f,al,{o:0,r:o.r})};
const inp=(P,fn)=>{g.save();g.beginPath();P.forEach((p,j)=>j?g.lineTo(...p):g.moveTo(...p));g.closePath();g.clip();fn();g.restore()};
// lama che si svuota, con la scritta che si inverte
function blade(P,f,c,back,t,tx,ty,sz,font='Bar',al='left',ink=K){const xs=P.map(p=>p[0]),a=Math.min(...xs),b=Math.max(...xs),e=a+(b-a)*f;poly(P,back);if(t)inp(P,()=>Y(t,tx,ty,sz,c,font,al));const cut=[[a-60,-20],[e+26,-20],[e-26,1100],[a-60,1100]];const ys=P.map(p=>p[1]),m=(Math.min(...ys)+Math.max(...ys))/2,h=Math.max(...ys)-Math.min(...ys);const C=[[a-60,m-h],[e+h*.2,m-h],[e-h*.2,m+h],[a-60,m+h]];inp(P,()=>{poly(C,c);if(t)inp(C,()=>Y(t,tx,ty,sz,ink,font,al))})}
const BX={fire:[0,40,256,216],cor:[14,0,226,200],water:[2,14,252,200],bolt:[0,0,256,256],fire1:[0,0,256,256],water1:[0,0,256,256],earth1:[0,0,256,256]};
const DB={fire:['furetto_mascherato3',262,'fire',24],cor:['tasso_occhi3',216,'cor',44],water:['medusa_ciclope3',206,'water',22],bolt:['lemure3',176,'bolt',2],fire1:['furetto_mascherato1',178,'fire',0],water1:['medusa_ciclope1',178,'water',0],earth1:['talpa_geode1',180,'earth',4]};
function hudD(o){const n=o.sq.length,x0=560,st=238;
 poly([[-10,936],[x0+n*st+60,968],[x0+n*st+10,1090],[-10,1090]],K);
 poly([[-10,872],[206,830],[252,1090],[-10,1090]],WH);poly([[-10,886],[194,846],[236,1090],[-10,1090]],OR);spr(o.face,104,1080,238,{box:[20,o.face=='hat'?14:30,230,o.face=='hat'?242:226]});
 blade([[238,944],[520,953],[508,1010],[250,1006]],o.life,o.life<.4?'#ff3b2e':GR,'#3a3342',Math.round(o.life*100)+'',266,1000,62);
 blade([[252,1018],[440,1021],[434,1058],[258,1056]],o.foc,CY,'#2b3a4c');Y((o.fl||Math.round(o.foc*100))+'',500,1056,46,CY,'Bar','right');
 o.sq.forEach((m,i)=>{const d=DB[m.e],x=x0+i*st+(i%2?4:0),y=914+i*7+(i%2?-10:6);const c=V[d[2]];const P=[[x-14,y+(i%2?10:0)],[x+212,y-14+(i%2?-8:6)],[x+196,y+108],[x-26,y+114]];
  poly([[P[0][0]-8,P[0][1]-9],[P[1][0]+12,P[1][1]-10],[P[2][0]+9,P[2][1]+34],[P[3][0]-12,P[3][1]+34]],K);poly(P,m.ko?'#2a2531':'#443c50');if(!m.ko)inp(P,()=>poly([[x-60,y-60],[x-20+226*m.l+12,y-60],[x-20+226*m.l-14,y+160],[x-60,y+160]],m.off?mix(c,'#1a1622',.62):c));
  const b=BX[m.e],w=d[1],h=w*b[3]/b[2],top=y+118-h+(d[3]||0);const clip=[[x-70,y-260],[P[1][0]+2,y-260],[P[1][0],P[1][1]],[P[2][0],P[2][1]-22],[P[3][0],P[3][1]-22],[P[0][0],P[0][1]],[x-14,y-10]];
  head(d[0],b,x+(['fire','cor'].includes(m.e)?122:108)+14,top+h/2,w,{clip,flt:m.ko?'grayscale(1) brightness(.4)':m.off?'brightness(.45)':null});
  poly([[x-26,y+(i%2?0:-10)],[x+24,y-12+(i%2?6:0)],[x+18,y+40],[x-32,y+44]],m.off?'#6b6474':WH);Y(i+1+'',x-4,y+35,52,K,'Bar','center');
  if(m.ko)Y('A TERRA',x+100,y+66,46,WH,'Bar','center',{r:-.05});
  m.cd.forEach((q,j)=>{const a=x-22+j*(216/m.cd.length),bb=y+118,ww=216/m.cd.length-9;poly([[a,bb],[a+ww,bb-1],[a+ww-5,bb+17],[a-5,bb+18]],m.ko?'#3a3342':q?(m.off?'#8a8494':WH):'#5b5366')})});
 (o.res||[]).forEach((k,i)=>{const x=x0+n*st+34+i*92,y=996;poly([[x,y-4],[x+76,y-8],[x+68,y+58],[x-8,y+60]],k?'#6b6474':'#2b2633');if(k)spr(k,x+34,y+58,72)});
 g.fillStyle=K;g.fillRect(0,1066,1920,14);g.fillStyle=YE;g.fillRect(0,1070,1920*o.xp,10)}
const mix=(c,d,k)=>{const A=hex(c),B=hex(d);return'#'+A.map((v,i)=>Math.round(v+(B[i]-v)*k).toString(16).padStart(2,'0')).join('')};
function alloutD(f,x0=1540,sz=112){const P=[[x0,920],[1930,896],[1930,1034],[x0-24,1040]];poly([[x0-14,908],[1930,884],[1930,1048],[x0-42,1054]],f>=1?WH:K);blade(P,f,YE,'#2f2938','ALL-OUT',1904,1006-(112-sz)*.3,sz,'Bar','right');poly([[x0-34,892],[x0+18,888],[x0+12,940],[x0-40,944]],WH);Y('Q',x0-11,934,48,K,'Bar','center')}
function radarD(o={}){const O=[[1690,36],[1884,20],[1908,190],[1822,262],[1664,220]];poly([[1678,22],[1900,4],[1926,198],[1826,282],[1648,234]],WH);poly(O,'#1a1622');inp(O,()=>{poly([[1788,150],[1712,10],[1868,10]],'#3a3350');foes(1788,146,108,VI,o.n||80);g.fillStyle=WH});tri(1788,144,-Math.PI/2,13,WH);(o.m||[[1684,64,-2.6,'water'],[1796,14,-1.57,'cor'],[1908,110,0,'earth'],[1752,254,1.9,'nature']]).forEach(m=>tri(m[0],m[1],m[2],17,V[m[3]]));Y(o.t||'19:36',1636,92,78,WH,'Bar','right',{sh:4})}
function placeD(t,n,f,sub,c=V.fire,w){w=w||xw(t,84)+70;poly([[-10,16],[w+40,4],[w+14,126],[-10,140]],K);poly([[-10,26],[w+10,14],[w-14,116],[-10,128]],WH);Y(t,34,98,84,K);blade([[w+26,12],[w+226,6],[w+202,112],[w+4,116]],f,c,'#443c50',n,w+118,92,92,'Bar','center',WH);if(sub){const s=xw(sub,34)+50;poly([[-10,140],[s,133],[s-10,178],[-10,184]],K);Y(sub,30,171,34,YE)}}
// ------- vernice
function stro(x0,x1,y,w,c,s,f=1,o={}){brush(x0-8,x1+16,y+4,w+18,K,s+40,{...o,clean:1});if(f>0)brush(x0,x0+(x1-x0)*f,y,w,c,s,o)}
function hudE(o){const n=o.sq.length,x0=600,st=n>3?226:258;
 stro(120,520,1000,58,o.life<.4?'#ff3b2e':OR,3,o.life);stro(170,480,1050,24,CY,5,o.foc);spr(o.face,108,1080,244,{box:[20,o.face=='hat'?14:30,230,o.face=='hat'?242:226]});Y(Math.round(o.life*100)+'',262,1022,64,WH,'Kne','left',{sh:3});Y(o.fl||Math.round(o.foc*100)+'',500,1064,38,CY,'Kne','left',{sh:3});
 o.sq.forEach((m,i)=>{const d=DB[m.e],x=x0+i*st,c=m.off?mix(V[d[2]],'#1a1622',.6):V[d[2]];stro(x-4,x+st-50,1000,66,c,7+i*3,m.ko?0:m.l,{a:-.03});
  if(m.ko){Y('a terra',x+104,1016,40,'#c9c2d2','Kne','center')}else spr(d[0],x+st/2-2,1022,m.e=='fire'?150:m.e.endsWith('1')?138:158,{flt:m.off?'brightness(.5)':null});Y(i+1+'',x-6,1024,60,m.off?'#b0a9ba':WH,'Kne','left',{sh:3});m.cd.forEach((q,j)=>blot(x+44+j*36,1050,11,m.off?'#8a8494':WH,j+i*4,q&&!m.ko))});
 (o.res||[]).forEach((k,i)=>{const x=x0+n*st+10+i*78;blot(x+20,1010,34,k?'#6b6474':'#2b2633',i+3);if(k)spr(k,x+20,1042,74)});
 g.fillStyle=K;g.fillRect(0,1068,1920,12);g.fillStyle=YE;g.fillRect(0,1072,1920*o.xp,8)}
function alloutE(f){stro(1540,1900,990,104,YE,21,f,{a:-.04});Y('All-Out!',1876,1012,88,f>=1?K:WH,'Kne','right',{r:-.04,sh:f>=1?0:4});blot(1520,944,30,WH,4);Y('Q',1520,960,44,K,'Kne','center')}
function radarE(o={}){g.fillStyle='rgba(13,11,18,.9)';g.beginPath();g.arc(1772,142,116,0,7);g.fill();for(let k=0;k<3;k++){g.strokeStyle=WH;g.lineWidth=5-k;g.beginPath();for(let i=0;i<=70;i++){const a=i/70*6.5+k*.7,r=112+k*3+noise(i/6,k,3)*7;const p=[1772+Math.cos(a)*r,142+Math.sin(a)*r];i?g.lineTo(...p):g.moveTo(...p)}g.stroke()}foes(1772,142,104,'#b07bff',80);tri(1772,142,-Math.PI/2,13,WH);(o.m||[[-2.3,V.water],[-1.3,V.cor],[-.5,V.earth],[.7,V.nature]]).forEach(([a,c],i)=>blot(1772+Math.cos(a)*114,142+Math.sin(a)*114,14,c,i));Y(o.t||'19:36',1630,100,64,WH,'Kne','right',{sh:4})}
function placeE(t,n,f,sub,c=V.fire){const w=xw(t,76,'Kne')+150+xw(n,84,'Kne');stro(20,w,84,94,c,11,f,{a:-.02});Y(t,40,108,76,WH,'Kne','left',{sh:3});Y(n,w-10,106,84,WH,'Kne','right',{sh:4});if(sub)Y(sub,46,172,34,YE,'Kne','left',{sh:3})}
const S1=[{e:'fire',l:1,cd:[1,1,1,1]},{e:'cor',l:.82,cd:[1,1,0,1]},{e:'water',l:1,cd:[1,1,1,1]}],S2=[{e:'fire',l:.62,cd:[1,0,1,1]},{e:'cor',l:0,ko:1,cd:[0,0,0,0]},{e:'water',l:.28,cd:[1,1,1,0]},{e:'bolt',l:.9,cd:[1,1,1,1]}],S3=[{e:'fire1',l:1,cd:[1,1,1]},{e:'water1',l:1,off:1,cd:[1,1,1]},{e:'earth1',l:.7,off:1,cd:[1,0,1]}];
