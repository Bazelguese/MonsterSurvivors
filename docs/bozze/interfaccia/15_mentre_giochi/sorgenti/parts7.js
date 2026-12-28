// Lo schermo pulito: tre gradi, stessi pezzi di smalto
const MAG=location.search=='?mag';
const sfondo=()=>{if(MAG){g.fillStyle='#f0f';g.fillRect(0,0,1920,1080)}else bg('f');begin()};
const N1=['furetto_mascherato1',[0,44,140,140],'fire'],N2=['medusa_ciclope1',[20,0,220,190],'water'],N3=['talpa_geode1',[6,0,200,186],'earth'];
const TP=[N1,N2,N3];
const barra=(x,y,w,h,pal,f,a=-.035,b=2)=>plate(lama(x,y,w,h,a,h*.8),b,{pal,f,h:h-4,axis:[[x+4,y],[x+w-h*.6,y+a*w]]});
// barra sottile: un filo di smalto col suo bordo, senza cornice
const filo=(x,y,w,h,pal,f,a=0)=>{const P=(e,k)=>rot([[x-e,y-e],[x+w*k+e-h*.5*(k>=1),y-e],[x+w*k+e,y+h+e],[x-e-3,y+h+e]],x,y,a);flat(P(4,1),'#07050a');flat(P(0,1),'#3b3746');if(f>0){const c=q=>'#'+pal[q].map(v=>v.toString(16).padStart(2,'0')).join('');flat(P(0,f),c(2));flat(rot([[x,y],[x+w*f,y],[x+w*f,y+3],[x,y+3]],x,y,a),c(4))}};
const rombo=(cx,cy,r,pal)=>raggi([[cx,cy-r],[cx+r,cy],[cx,cy+r],[cx-r,cy]],pal,cx,cy,.2,r*.9);
const volto=(cx,cy,r,low)=>{plate([[cx,cy-r],[cx+r,cy],[cx,cy+r],[cx-r,cy]],4,{pal:low?E5.life:E5.bolt,h:r*1.5,axis:[[cx-r,cy-r*.7],[cx+r,cy-r*.7]]});flush();const w=r*1.96;cut('bare',[20,14,230,204],cx+2,cy-r*.13,w,{clip:[[cx-r*1.3,cy-r*1.6],[cx+r*1.5,cy-r*1.6],[cx+r*.94,cy],[cx,cy+r*.86],[cx-r*.94,cy]]})};
const muso=(m,cx,cy,w,o={})=>{const h=w*m[1][3]/m[1][2];cut(m[0],m[1],cx,cy-h/2,w,{r:-.03,...o})};
const disco=(cx,cy,r,o={})=>{const N=[];for(let i=0;i<10;i++){const a=i/10*6.283+.16,q=r+(i%2?2:-2);N.push([cx+Math.cos(a)*q,cy+Math.sin(a)*q])}plate(N,3.6,{pal:E5.off,f:0,back:['#0a080e','#1c1926','#1c1926','#2a2638','#3a3450'].map(hex),h:r*2,axis:[[cx-r,cy],[cx+r,cy]]});flat([[cx,cy+3],[cx-r*.5,cy-r*.72],[cx+r*.5,cy-r*.72]],'#3a3456');const f=rnd(9);for(let i=0;i<46;i++){const a=f()*6.3,d=(.2+f()*.55)*r;const x=cx+Math.cos(a)*d,y=cy+Math.sin(a)*d;flat([[x,y],[x+5,y],[x+5,y+5],[x,y+5]],'#b36bff')}flat([[cx,cy-12],[cx+9,cy+9],[cx,cy+4],[cx-9,cy+9]],'#fffaf0');[[-2.45,'water'],[-1.35,'cor'],[-.35,'earth'],[1.05,'nature']].forEach(([a,e])=>gem(cx+Math.cos(a)*(r-1),cy+Math.sin(a)*(r-1),10,E5[e],1,{m:4}));flush()};
const nastro=(x,y,w,h,c='#0b0910',a=-.02)=>shard(rot([[x+8,y],[x+w,y-3],[x+w-8,y+h],[x-6,y+h+3]],x,y,a),c);
// lastra gialla piena: All-Out pronto, pericolo
const oro=(x,y,w,h,a,t,sz,al='left')=>{const P=rot([[x,y],[x+w,y],[x+w-10,y+h],[x-14,y+h]],x,y,a);plate(P,3.8,{pal:E5.bolt,h:h-10,frame:GOLD,axis:[P[0],P[1]]});flush();const q=rot([[al=='left'?x+34:x+w-40,y+h*.5+sz*.27]],x,y,a)[0];Gz(t,q[0],q[1],sz,'#120b02',al,{r:a,sh:.01})};
const YL='#ffe15a',GR2='#cfcad8';

// ---- 1: gli stessi pezzi, piccoli, senza il nero dietro
function uno(T){sfondo();const L=T?.62:.88;
 barra(124,26,320,38,E5.life,L,-.035,2.6);barra(130,74,230,28,E5.focus,1,-.035,2.4);volto(84,86,74);begin();[0,1].forEach(i=>gem(176+i*48,130,15,i?E5.off:E5.nature,1,{m:5}));flush();
 num(T?'62':'88',420,62,54,WH,'right',-.035);num('100',326,97,36,WH,'right',-.035);
 const st=236;TP.forEach((m,i)=>{const x=34+i*st,y=986+[0,8,-4][i],p=E5[m[2]],l=T?[.24,1,.7][i]:1;raggi([[x-8,y-24],[x+30,y-48],[x+92,y-52],[x+88,y+6],[x+94,y+58],[x+18,y+66],[x-14,y+60]],p,x+42,y+14,i*.3,72);barra(x+80,y+16,132,28,p,l,-.05,2.4);[1,1,T?.5:1].forEach((q,j)=>gem(x+116+j*26,y+60-j*1.4,8,E5.aria,q,{m:4}))});flush();
 TP.forEach((m,i)=>{const x=34+i*st,y=986+[0,8,-4][i];muso(m,x+44,y+62,124,{clip:[[x-40,y-140],[x+140,y-140],[x+104,y+4],[x+90,y+58],[x+18,y+64],[x-40,y+60]]});num((T?['17','55','49']:['70','55','70'])[i],x+202,y+10,48,T&&!i?'#ff5236':WH,'right',-.05)});
 begin();TP.forEach((m,i)=>gem(34+i*st+4,986+[0,8,-4][i]+54,18,E5[m[2]],1,{m:5}));flush();TP.forEach((m,i)=>num(i+1+'',34+i*st+4,986+[0,8,-4][i]+65,32,WH,'center'));
 const ax=1590,ay=984;if(T)oro(ax,ay,320,68,-.04,'All-Out',66,'right');else{const P=rot([[ax,ay],[ax+320,ay],[ax+310,ay+68],[ax-14,ay+68]],ax,ay,-.04);plate(P,3.6,{pal:E5.bolt,f:.55,h:58,axis:[P[0],P[1]]});flush();num('All-Out',ax+284,ay+42,62,WH,'right',-.04)}begin();gem(ax,ay+4,24,E5.life,1,{m:5});flush();num('Q',ax,ay+18,38,WH,'center');
 disco(1826,98,78);num('7:24',1724,54,42,WH,'right',-.02);
 const cx=T?690:760,W1=T?560:430;begin();barra(cx,72,W1,28,E5.metal||IRON,.62,-.02,2.4);flush();num(T?'La guerra fra corrotti':'Torre caduta',cx+6,62,T?42:50,WH,'left',-.02);num(T?'200':'371',cx+W1-6,54,58,T?YL:'#ff5236','right',-.02);
 begin();nastro(cx+20,112,T?396:276,34);flush();Gz(T?'Colpisci chi resta: 45 secondi':'Premio: Evoluzione',cx+34,137,28,YL,'left',{r:-.02});
 if(T){oro(-20,250,380,64,-.05,'Attenzione',60);begin();nastro(20,318,300,34,'#0b0910',-.05);flush();num('Morso della terra',34,338,30,WH,'left',-.05);
  [['Una colonna di 120','Va alla Torbiera',null],['La grande carica','Campo a est','41 s']].forEach(([t,s,n],i)=>{const y=236+i*100;begin();shard([[1536,y+6],[1590,y-6],[1930,y-12],[1930,y+84],[1580,y+86],[1524,y+80]],'#fffaf0');shard([[1546,y+12],[1594,y],[1930,y-5],[1930,y+77],[1584,y+79],[1535,y+73]]);flush();num(t,1572,y+36,34,WH,'left',-.02);Gz(s,1572,y+68,27,'#c9a4ff','left',{r:-.02});if(n)num(n,1900,y+66,32,YL,'right',-.02)});
  begin();nastro(700,806,520,54);gem(700,832,22,E5.life,1,{m:5});flush();num('E',700,845,36,WH,'center');num('Vai tu, Scintillo! (15 secondi)',740,842,36,WH);
  ['Temporale: esperienza x2','Ginestra in fiore'].forEach((t,i)=>num(t,1700,96+i*32,26,WH,'right'))}}

// ---- 2: a riposo quasi niente; un pezzo parla quando gli succede qualcosa
function due(T){sfondo();const L=T?.3:.88;
 if(T)barra(96,30,330,34,E5.life,L,-.03,2.6);else filo(104,38,250,15,E5.life,L,-.03);filo(108,T?76:66,180,10,E5.focus,1,-.03);volto(62,66,54,T);
 if(T)num('30',410,62,56,'#ff5236','right',-.03);num('100',T?296:296,T?86:72,32,WH,'left',-.03);
 const st=136;let x=74;TP.forEach((m,i)=>{const big=T&&!i,y=1012,p=E5[m[2]];m.X=x;const r=big?58:42;rombo(x,y-(big?18:6),big?78:60,p);if(big)barra(x+66,y+6,130,28,p,.24,-.05,2.4);else filo(x-34,y+48,70,9,p,T?[0,1,.7][i]:1,-.03);if(T&&i==2)gem(x+42,y-22,10,E5.aria,.5,{m:4});x+=big?270:st});flush();
 TP.forEach((m,i)=>{const big=T&&!i,y=1012,w=big?122:78,X=m.X,Y=y+(big?26:34);muso(m,X,Y,w,{clip:[[X-w,y-160],[X+w,y-160],[X+(big?70:52),y-(big?18:6)],[X+6,Y+(big?30:14)],[X-6,Y+(big?30:14)],[X-(big?70:52),y-(big?18:6)]]});if(big)num('17',X+192,y+2,58,'#ff5236','right',-.05)});
 if(T){oro(1570,962,330,76,-.04,'All-Out',74,'right');begin();gem(1570,968,26,E5.life,1,{m:6});flush();num('Q',1570,983,42,WH,'center')}else{begin();gem(1850,1006,38,E5.bolt,.55,{m:7});flush();num('Q',1849,1024,50,WH,'center')}
 disco(1838,84,66);num('7:24',1752,46,36,WH,'right');
 const c=960;if(!T){const w=gw('Torre caduta',42),n=gw('371',50),X=c-(w+n+22)/2;num('Torre caduta',X,52,42,WH);num('371',X+w+22,54,50,'#ff5236');begin();filo(X,68,w+n+22,8,IRON,.62);flush()}
 else{const t='La guerra fra corrotti',w=gw(t,42),n=gw('200',50),X=c-(w+n+22)/2;num(t,X,52,42,WH);num('200',X+w+22,54,50,YL);begin();filo(X,68,w+n+22,8,IRON,.67);nastro(c-196,94,392,34,'#0b0910',0);flush();Gz('Colpisci chi resta: 45 secondi',c,120,28,YL,'center');
  oro(-20,200,400,70,-.05,'Attenzione',64);
  begin();nastro(1560,196,370,44,'#0b0910',-.01);flat([[1560,196],[1569,196],[1561,243],[1552,243]],'#c9a4ff');nastro(1560,250,370,44,'#0b0910',-.01);flat([[1560,250],[1569,250],[1561,297],[1552,297]],'#ffe15a');flush();num('Una colonna in marcia',1586,228,31,WH);num('La grande carica',1586,282,31,WH);num('41 s',1904,280,31,YL,'right');
  begin();gem(1722,86,10,E5.focus,1,{m:4});gem(1722,120,10,E5.nature,1,{m:4});gem(760,846,22,E5.life,1,{m:5});flush();num('E',760,859,36,WH,'center');num('Vai tu, Scintillo!',796,858,40,WH)}}

// ---- 3: niente negli angoli: la vita sta ai piedi di chi la perde
function arco(cx,cy,rx,ry,a0,a1,f,pal,w=9){const n=90;for(let i=0;i<n;i++){const t=i/n,a=a0+(a1-a0)*t,on=t<=f;for(let k=-w;k<=w;k+=3){const q=1+k/rx;const e=Math.abs(k)>w-3;const c=e?'#07050a':on?(k<-2?'#%'.replace('%',''):'' )||null:null;const col=e?hex('#07050a'):on?pal[k<-2?3:k<3?2:1]:DARK[1];setp(Math.round((cx+Math.cos(a)*rx*q)/PX),Math.round((cy+Math.sin(a)*ry*q)/PX),col);setp(Math.round((cx+Math.cos(a)*rx*q)/PX)+1,Math.round((cy+Math.sin(a)*ry*q)/PX),col)}}}
function tre(T){sfondo();const cx=960,cy=556;
 arco(cx,cy,118,62,Math.PI*.98,Math.PI*.53,T?.3:.88,E5.life);arco(cx,cy,118,62,Math.PI*.02,Math.PI*.47,1,E5.focus);
 [[1250,556,0],[634,196,2]].forEach(([x,y,i])=>filo(x-40,y,80,9,E5[TP[i][2]],T?[.24,1,.7][i]:1));flush();
 if(T)num('30',cx-150,cy+44,46,'#ff5236','right');
 begin();if(!T)gem(1864,1022,28,E5.bolt,.55,{m:6});flush();if(!T)num('Q',1863,1036,38,WH,'center');
 num('7:24',1890,50,36,WH,'right');
 if(!T){num('371',960,60,56,'#ff5236','center')}
 else{num('200',960,60,56,YL,'center');Gz('Colpisci chi resta: 45 secondi',960,96,28,YL,'center');oro(1590,972,310,70,-.04,'All-Out',68,'right');begin();gem(1590,978,24,E5.life,1,{m:5});flush();num('Q',1590,992,38,WH,'center');
  oro(-20,200,400,70,-.05,'Attenzione',64);num('La grande carica: a est, 41 s',1890,92,30,WH,'right');begin();gem(760,846,22,E5.life,1,{m:5});flush();num('E',760,859,36,WH,'center');num('Vai tu, Scintillo!',796,858,40,WH)}}
