// ---- A: la sciarpa
const SQ=[{k:'furetto_mascherato3',n:'Fioretto',c:EL.fire,l:1,lv:15,m:1,cd:[1,1,1,1]},{k:'tasso_occhi3',n:'Rampasso',c:EL.cor,l:.82,lv:16,m:.3,cd:[1,1,0,1]},{k:'medusa_ciclope3',n:'Ciclomeda',c:EL.water,l:1,lv:15,m:0,cd:[1,1,1,1]}];
function radarPage(cx,cy,r,o={}){const s=5;const pth=(k=0)=>{g.beginPath();for(let i=0;i<=90;i++){const a=i/90*Math.PI*2,q=r+k+noise(i/3.2%28,2,s)*13-6+(hash(i%90,4,s)>.9?5:0);i?g.lineTo(cx+Math.cos(a)*q,cy+Math.sin(a)*q*.94):g.moveTo(cx+Math.cos(a)*q,cy+Math.sin(a)*q*.94)}g.closePath()};
 g.save();g.translate(4,7);pth();g.fillStyle='rgba(0,0,0,.6)';g.fill();g.restore();g.save();pth(4);g.fillStyle='#8f836c';g.fill();pth();g.clip();g.imageSmoothingEnabled=true;g.drawImage(IM.page,o.sx??900,o.sy??900,820,820,cx-r-10,cy-r-10,2*r+20,2*r+20);const q=g.createRadialGradient(cx,cy,r*.4,cx,cy,r*1.05);q.addColorStop(0,'rgba(20,14,10,.12)');q.addColorStop(1,'rgba(20,12,8,.72)');g.fillStyle=q;g.fillRect(cx-r-20,cy-r-20,2*r+40,2*r+40);
 // sguardo
 g.fillStyle='rgba(236,217,182,.13)';g.beginPath();g.moveTo(cx,cy+8);g.lineTo(cx-62,cy-92);g.lineTo(cx+62,cy-92);g.closePath();g.fill();
 const f=rnd(9);for(let i=0;i<64;i++){const a=f()*6.3,d=22+f()*(r-34);const x=cx+Math.cos(a)*d,y=cy+Math.sin(a)*d*.9;g.fillStyle='#150b18';g.beginPath();g.arc(x,y,4,0,7);g.fill();g.fillStyle='#ff3a34';g.fillRect(x-2.5,y-1,2,2);g.fillRect(x+1,y-1,2,2)}
 g.restore();
 g.fillStyle=OC;g.beginPath();g.moveTo(cx,cy-9);g.lineTo(cx+7,cy+7);g.lineTo(cx,cy+3);g.lineTo(cx-7,cy+7);g.closePath();g.fill();g.strokeStyle='#1a0f08';g.lineWidth=2;g.stroke();
 (o.marks||[[-112,EL.water],[-70,EL.cor],[-40,EL.earth],[35,EL.nature]]).forEach(([a,c])=>{const t=a*Math.PI/180;dia(cx+Math.cos(t)*(r+2),cy+Math.sin(t)*(r+2)*.94,9,c)})}
function scarfHud(o={}){const life=o.life??.91,foc=o.foc??.2,sq=o.sq||SQ,mid=x=>1000+Math.sin((x-120)/210)*9+(x-150)*.006,x1=300+sq.length*190+40;
 vig(330,1080,760,250,.62);
 // sciarpa = vita del domatore
 ribbon(120,x1,mid,x=>50-Math.max(0,300-x)*.02,{frac:life,seed:4,band:1});
 // filo cucito = Focus
 const y=x=>mid(x)+46,L=[];for(let x=205;x<x1;x+=8)L.push([x,y(x)]);line(L,'rgba(6,5,8,.8)',9);line(L,'rgba(169,207,220,.22)',3,[14,8]);line(L.slice(0,Math.round(L.length*foc)),COLD,5,[14,8]);
 // domatore
 spr(o.face||'bare',112,1080,246,{box:[20,14,230,242]});
 g.save();T(Math.round(life*100)+'',222,mid(222)+13,40,life<.5?'#ffe3b5':'#1a0c05','left',{flat:life>=.5});g.restore();
 R('Focus '+Math.round(foc*(o.fm||100)),x1+16,y(x1)+7,21,COLD);if(o.cost){const a=Math.round(L.length*(foc-o.cost)),b=Math.round(L.length*foc);line(L.slice(a,b),'#fff',7,[14,8])}
 if(o.xp!=null){g.fillStyle='rgba(6,5,8,.8)';g.fillRect(0,1073,1920,7);g.fillStyle='rgba(236,217,182,.16)';g.fillRect(0,1075,1920,5);g.fillStyle='#d9a441';g.fillRect(0,1075,1920*o.xp,5);R(o.lv||'Livello 3',1872,1064,20,DIM,'right')}
 // mostri in piedi sulla sciarpa
 sq.forEach((m,i)=>{const on=o.on==null||o.on==i;if(!on)m={...m,flt:'brightness(.45) saturate(.6)'};if(o.on==i)vig(392+i*190,mid(392+i*190)-70,110,90,-0);const x=392+i*190,yy=mid(x)-20;g.fillStyle='rgba(0,0,0,.45)';g.beginPath();g.ellipse(x,yy+2,52,8,0,0,7);g.fill();if(m.ko){g.save();g.translate(x,yy+2);g.rotate(1.5);spr(m.k,-2,52,92,{flt:'grayscale(1) brightness(.42)'});g.restore();R('a terra',x,yy-66,22,RED,'center')}else spr(m.k,x,yy+8,m.h||112,{a:m.a??1,flt:m.flt});
  const top=yy-(m.h||112)-6;R((i+1)+'',x-72,yy-70,26,OC);
  // vita: filo sotto i piedi, sulla stoffa
  bar(x-62,mid(x)+0,124,8,m.l,m.l<.35?'#ff5a3a':BONE,{back:'rgba(20,8,4,.7)'});
  m.cd.forEach((c,j)=>dia(x-36+j*24,mid(x)+20,7.5,m.c,c));
  if(m.m)dia(x+62,yy-30,m.m>=1?13:9,m.c,m.m>=.3);if(m.note)R(m.note,x,top-4,20,m.c,'center')});
 // riserva appesa in fondo
 (o.res||[0,0]).forEach((k,i)=>{const x=x1+50+i*62,yy=mid(x1);{line([[x1-6,yy-4+i*5],[x-16,yy-9],[x,yy-14]],'#8a4a12',3);if(k)spr(k,x+4,yy+24,60,{flt:'brightness(.6) saturate(.7)'});else{g.strokeStyle='#8a4a12';g.lineWidth=3;g.setLineDash([6,5]);g.beginPath();g.arc(x+8,yy+2,17,0,7);g.stroke();g.setLineDash([])}}});
}
function place(n,foes,f,o={}){vig(230,70,620,230,.7);T(n,48,82,68,o.c||BONE);const w=Math.max(300,tw(n,68)+16);ribbon(50,50+w,x=>106+Math.sin(x/60)*2,()=>13,{frac:f,seed:8,fringe:0});let y=146;(o.rows||[]).forEach(r=>{W(r,50,y,25);y+=33});if(foes)W(foes,50,y,25)}
function clock(t,x,y){R(t,x,y,34,BONE,'right')}
function allout(f,o={}){const x=1872,y=1000;vig(1740,1040,420,210,.6);const on=f>=1;T('All-Out',x,y,on?70:50,on?'#ffb347':BONE,'right');const w=on?232:166;ribbon(x-w,x,q=>y+22+Math.sin(q/40)*2,()=>on?18:12,{frac:f,seed:12,fringe:on?1:0});R('Q',x-w-16,y,30,OC,'right');if(o.sub)R(o.sub,x,y+58,20,DIM,'right')}
function notice(t,rows,y,o={}){vig(1700,y+20,420,110,.55);T(t,1872,y,38,o.c||BONE,'right');rows.forEach((r,i)=>W(r,1872,y+34+i*30,24,'right'))}

function strip(x,y,ang,len,w0,w1,o){g.save();g.translate(x,y);g.rotate(ang);ribbon(0,len,q=>Math.sin(q/90+o.seed)*3,q=>w0+(w1-w0)*Math.min(1,q/(len*.55)),o);const sz=o.sz||44;T(o.t,o.tx||150,sz*.32,sz,o.on?'#180b05':'#e3cfa8','left',{flat:1});if(o.k)R(o.k,(o.tx||150)-28,o.on?14:10,o.on?34:26,o.on?'#180b05':OC,'right',{flat:1});if(o.right)R(o.right,len-64,o.on?11:8,o.on?32:23,o.on?'#180b05':'#c9ad82','right',{flat:1});g.restore()}
function patch(x,y,w,h,rot,pal,s,o={}){g.save();g.translate(x,y);g.rotate(rot);const P=[];const add=(ax,ay,bx,by,k)=>{const L=Math.hypot(bx-ax,by-ay),n=Math.round(L/6);for(let i=0;i<n;i++){const t=i/n,j=noise(i/6,k,s)*9-4.5+(hash(i,k,s)>.9?5:0);P.push([ax+(bx-ax)*t+(ay==by?0:j),ay+(by-ay)*t+(ay==by?j:0)])}};add(0,4,w,-3,1);add(w,-3,w-6,h,2);add(w-6,h,5,h-4,3);add(5,h-4,0,4,4);const pth=()=>{g.beginPath();P.forEach((p,i)=>i?g.lineTo(...p):g.moveTo(...p));g.closePath()};
 g.save();g.translate(7,11);pth();g.fillStyle='rgba(0,0,0,.65)';g.fill();g.restore();for(let i=0;i<w/9;i++){g.strokeStyle=pal[1];g.lineWidth=2.5;g.beginPath();g.moveTo(8+i*9,h-6);g.lineTo(8+i*9+hash(i,3,s)*8-4,h+4+hash(i,8,s)*12);g.stroke()}
 g.save();pth();g.clip();put(tex(w+20,h+20,s,pal,3,.75),-10,-10);g.restore();g.strokeStyle=o.on?'#ffe2ae':'rgba(236,217,182,.42)';g.lineWidth=3.5;g.setLineDash([15,10]);g.strokeRect(15,15,w-34,h-32);g.setLineDash([]);if(o.draw)o.draw();g.restore()}
const RUST=['#3a120b','#6a2213','#98351d','#bb4a2a'],RUSTD=['#1f0d0a','#331510','#491e16','#5c281d'],INDD=['#0e1424','#182238','#243352','#304368'],BOLTD=['#241a08','#3b2c0e','#544016','#6b5220'];
