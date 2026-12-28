// ---- H: i momenti forti, con gli stessi pezzi della dose 2
const TUTTO=[0,0,256,256],velo=a=>{g.fillStyle=`rgba(9,7,14,${a})`;g.fillRect(0,0,1920,1080)};
const spento=(p,k=.42)=>p.map(c=>c.map(v=>v*k|0));
// lettere ritagliate, per i momenti forti
function ritagli(t,x,y,sz,o={}){let X=x;const L=[...t].map((c,i)=>{const s=sz*[1.12,.86,1,.92,1.08,.88,1.04][i%7],b=(o.b||[2,1,0,3,1,2,0])[i%7],w=c==' '?sz*.3:gw(c,s)+sz*.2,q={c,s,b,w,x:X,y:y+(hash(i,3,o.s||7)-.5)*sz*.16-i*(o.su||0),r:(hash(i,5,o.s||3)-.5)*.22};X+=w+sz*.02;return q});
 const P=l=>rot([[l.x-sz*.05,l.y-l.s*.52],[l.x+l.w-2,l.y-l.s*.57],[l.x+l.w+sz*.04,l.y+l.s*.42],[l.x-sz*.08,l.y+l.s*.47]],l.x+l.w/2,l.y,l.r);
 L.forEach(l=>l.c!=' '&&flat(P(l).map(q=>[q[0]+sz*.06,q[1]+sz*.09]),'#07050a'));L.forEach(l=>{if(l.c==' ')return;flat(P(l),l.b==1?'#0b0910':'#fffaf0');const p=P(l),cx=l.x+l.w/2,cy=l.y,k=1-7/(sz*.5);flat(p.map(q=>[cx+(q[0]-cx)*k,cy+(q[1]-cy)*k]),['#0b0910','#fffaf0','#f01a0c','#ffd000'][l.b])});flush();
 L.forEach(l=>l.c!=' '&&Gz(l.c,l.x+l.w/2,l.y+l.s*.3,l.s,l.b==1||l.b==3?'#120b10':WH,'center',{r:l.r,sh:.01}));return X}
// strappo a raggi col bordo bianco (raggi() già lo fa); tasto su gemma
const tasto=(k,x,y,r,pal,ink=WH)=>{gem(x,y,r,pal,1);flush();num(k,x-1,y+r*.52,r*1.5,ink,'center',0)};
const riga=(t,x,y,sz,c,al)=>Gz(t,x,y,sz,c||WH,al||'left',{r:-.02});
function righe(t,x,y,sz,w,c,h=1.12){let r='',n=0;t.split(' ').forEach(p=>{if(gw(r+' '+p,sz)>w){Gz(r,x,y+n*sz*h,sz,c,'left',{sh:/^#2/.test(c)?.01:undefined});r=p;n++}else r=r?r+' '+p:p});Gz(r,x,y+n*sz*h,sz,c,'left',{sh:/^#2/.test(c)?.01:undefined});return n+1}
// creatura ancora corrotta: sagoma viola con gli occhi rossi
function corrotto(k,x,y,w,clip,occhi){g.save();const c=document.createElement('canvas');c.width=c.height=256;const q=c.getContext('2d');q.drawImage(IM[k],0,0);const d=q.getImageData(0,0,256,256),a=d.data,P=['#1c0b33','#33155a','#4b2284','#6a35b0','#c79bff'].map(hex);const B=(X,Y)=>X<0||Y<0||X>255||Y>255?0:a[(Y*256+X)*4+3];const out=[];for(let Y=0;Y<256;Y++)for(let X=0;X<256;X++){const o=(Y*256+X)*4;if(a[o+3]<100)continue;const l=(a[o]*.3+a[o+1]*.59+a[o+2]*.11)/255;const e=B(X-3,Y)<100||B(X+3,Y)<100||B(X,Y-3)<100||B(X,Y+3)<100;out.push([o,e?4:Math.min(3,Math.floor(l*3.2+BAY[(Y>>1&3)*4+(X>>1&3)]/16*.8))])}out.forEach(([o,i])=>{a[o]=P[i][0];a[o+1]=P[i][1];a[o+2]=P[i][2]});q.putImageData(d,0,0);occhi.forEach(([X,Y,R])=>{q.fillStyle='#8a0000';q.beginPath();q.arc(X,Y,R+3,0,7);q.fill();q.fillStyle='#ff1a10';q.beginPath();q.arc(X,Y,R,0,7);q.fill();q.fillStyle='#ffd0b0';q.beginPath();q.arc(X,Y,R*.4,0,7);q.fill()});g.beginPath();clip.forEach((p,i)=>i?g.lineTo(...p):g.moveTo(...p));g.clip();g.imageSmoothingEnabled=false;g.drawImage(c,x-w/2,y-w/2,w,w);g.restore()}
