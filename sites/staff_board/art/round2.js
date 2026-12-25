// Second round: four boards, from closest to the first round (D) to the freest (G).
const INK='#0a0714',RAIN=['#ff5a78','#ff9a3c','#ffe14a','#7be86a','#4fb4ff','#a45cff'].map(hex);
const VIOLET=R(['#4a2a86','#7044b8','#9a6be0','#c9a2ff']),MINT=R(['#4fae9e','#8fe6cf','#dcfff0']),BUTTER=R(['#c9762c','#eda63e','#ffd159','#ffe894','#fffbe0']);
const steps=(r,t,x,y,d=.55)=>ramp(r,t,x,y,d);
// A bank of cloud: overlapping puffs, a bright rim that breaks up into dither, then one flat color.
function clouds(sc,{y,r,seed,body,rim,dip=0,depth=9}){const W=sc.W,cs=[];for(let x=-r,i=0;x<W+r;i++){const q=r*(.62+h2(i,seed)*.6),yy=y+(h2(i,seed+9)-.5)*r*.7+Math.cos((x/W-.5)*Math.PI*2)*dip;cs.push([x,yy+q*.45,q]);x+=q*1.15}
 const b=hex(body),k=hex(rim);for(let j=0;j<sc.H;j++)for(let i=0;i<W;i++){let e=-1,up=0;for(const[a,c,q]of cs){const d=q-Math.hypot(i-a,j-c);if(d>e){e=d;up=(c-j)/q}if(j>c&&Math.abs(i-a)<q)e=Math.max(e,j-c+q*.6)}if(e<0){if(j>y+r*1.2)sc.set(i,j,b);continue}
  const t=e<1.6?1:up>-.1&&e<depth?(1-e/depth)*.62:0;sc.set(i,j,t==1?k:t+bay(i,j)*.8>.42?mix(b,k,.55):b)}}
const DOTCOLS=['#8f9be8','#ffe9a8','#bff0dc'];
function dots(sc,n,seed,y1,cols=DOTCOLS,skip=()=>0){for(let i=0;i<n;i++){const x=h2(i,seed+11)*sc.W|0,y=h2(i,seed+23)*y1|0,b=h2(i,seed+5),c=hex(cols[i%cols.length]);if(skip(x,y))continue;if(b>.82){for(let q=1;q<3;q++)for(const[a,e]of[[q,0],[-q,0],[0,q],[0,-q]])sc.set(x+a,y+e,c,q==1?.85:.4);sc.set(x,y,[255,255,255])}else sc.set(x,y,c,.35+b*.6)}}
// Six bands along a curve, breaking up toward the far end.
function rainbow(sc,P,w,{from=0,fade=.5,grow=.5}={}){const at=t=>{const u=1-t;return[0,1].map(i=>u*u*u*P[0][i]+3*u*u*t*P[1][i]+3*u*t*t*P[2][i]+t*t*t*P[3][i])},N=1600;for(let i=from*N|0;i<N;i++){const t=i/N,[x,y]=at(t),[X2,Y2]=at(t+.002);let dx=X2-x,dy=Y2-y;const m=Math.hypot(dx,dy)||1;dx/=m;dy/=m;const b=w*(1+t*grow)/6;for(let k=0;k<6;k++)for(let q=0;q<b;q+=.4){const o=(k-3)*b+q,X=Math.floor(x+dy*o),Y=Math.floor(y-dx*o);if((1-t)/(1-fade)+bay(X,Y)*.95>.5)sc.set(X,Y,RAIN[k])}}}
function shooting(sc,x,y,len,ang,r=4,col='#ffe894'){const c=hex(col),dx=Math.cos(ang),dy=Math.sin(ang);for(let i=0;i<len;i+=.5){const t=i/len,w=(1-t)*r*.75;for(let o=-w;o<=w;o+=.5){const X=Math.floor(x+dx*i-dy*o),Y=Math.floor(y+dy*i+dx*o);if(1-t+bay(X,Y)*.9>.35)sc.set(X,Y,mix(c,hex('#ff9a6a'),t))}}sc.star(x|0,y|0,r+2,{key:.5,cols:R(['#ffd159','#ffe894','#fffbe0']),out:'#fffbe0'})}
function moon(sc,x,y,r,bg){for(const[q,a]of[[2.9,.05],[1.9,.08]])for(let j=-r*q|0;j<=r*q;j++)for(let i=-r*q|0;i<=r*q;i++)if(Math.hypot(i,j)<r*q)sc.set(x+i,y+j,hex('#fff0b0'),a);sc.glow(x,y,r*2|0,'#e8c860',.35);
 const p=(g,e)=>{g.beginPath();g.arc(x,y,r+e,0,7);g.fill();g.globalCompositeOperation='destination-out';g.beginPath();g.arc(x-r*.42,y-r*.32,r*.8-e,0,7);g.fill()};sc.layer(g=>p(g,1.3),INK);sc.layer(g=>p(g,0),(X,Y)=>steps(R(['#f0c65a','#ffe58a','#fff7c8']),.75-(Y-y)/r*.3+(X-x)/r*.2,X,Y))}
// The star in the nightcap. pose: 'sleep', 'teach' (awake, with a baton) or 'fly'.
function buddy(sc,cx,cy,r,{pose='sleep',glow=.3,rot=0,out='#2a1230'}={}){const s=r/30;if(glow)sc.glow(cx,cy,r*2.1|0,'#ffcf5a',glow);
 const T=g=>{g.translate(cx,cy);g.rotate(rot);g.scale(s,s);g.lineCap=g.lineJoin='round'},pts=g=>{g.beginPath();for(let i=0;i<10;i++){const a=-Math.PI/2+i*Math.PI/5+(pose=='sleep'?.1:0),q=i&1?14.5:27;g.lineTo(Math.cos(a)*q,Math.sin(a)*q)}g.closePath()};
 const L=(f,c,a)=>sc.layer(g=>{T(g);f(g)},c,a),px=1/s;
 if(pose=='teach'){L(g=>{g.lineWidth=2.2+px*2;g.beginPath();g.moveTo(-27,-9);g.lineTo(-45,-27);g.stroke()},out);L(g=>{g.lineWidth=2.2;g.beginPath();g.moveTo(-27,-9);g.lineTo(-45,-27);g.stroke()},'#fff6d8')}
 L(g=>{pts(g);g.lineWidth=9+px*2.6;g.stroke();g.fill()},out);
 L(g=>{pts(g);g.lineWidth=9;g.stroke();g.fill()},(x,y)=>{const u=(x-cx)/r,v=(y-cy)/r;return steps(BUTTER,.66-u*.24-v*.36,x,y)});
 const dk='#4a2230';
 if(pose=='sleep')L(g=>{g.lineWidth=2.2;for(const e of[-7.5,7.5]){g.beginPath();g.arc(e,-1,3.8,.2,Math.PI-.2);g.stroke()}g.lineWidth=1.8;g.beginPath();g.arc(0,6,2.2,.3,Math.PI-.3);g.stroke()},dk);
 else{L(g=>{for(const e of[-7.5,7.5]){g.beginPath();g.ellipse(e,0,2.9,4.4,0,0,7);g.fill()}g.beginPath();g.arc(0,6,4,0,Math.PI);g.fill()},dk);L(g=>{for(const e of[-8.4,6.6]){g.beginPath();g.arc(e,-1.8,1.35,0,7);g.fill()}},'#ffffff')}
 L(g=>{for(const e of[-14,14]){g.beginPath();g.ellipse(e,5.5,3,1.9,0,0,7);g.fill()}},'#ff8f7a',.85);
 const cap=pose=='fly'?g=>{g.beginPath();g.moveTo(-12,-14);g.bezierCurveTo(-14,-28,-22,-34,-40,-31);g.bezierCurveTo(-31,-40,-6,-43,4,-33);g.bezierCurveTo(9,-28,11,-22,11,-14);g.closePath()}:g=>{g.beginPath();g.moveTo(-12,-14);g.bezierCurveTo(-12,-29,-4,-39,9,-38);g.bezierCurveTo(23,-37,30,-27,28,-14);g.bezierCurveTo(24,-23,17,-25,13,-22);g.lineTo(12,-14);g.closePath()};
 const ball=pose=='fly'?[-41,-29]:[28,-12];
 L(g=>{cap(g);g.lineWidth=px*2.6;g.stroke();g.fill()},out);L(g=>{cap(g);g.fill()},(x,y)=>steps(VIOLET,.72-(x-cx)/r*.3-(y-cy+r)/r*.5,x,y));
 for(const e of[px*2.6,0])L(g=>{g.lineWidth=6.5+e;g.beginPath();g.moveTo(-12,-13);g.quadraticCurveTo(0,-17,12.5,-13);g.stroke();g.beginPath();g.arc(...ball,5+e/2,0,7);g.fill()},e?out:(x,y)=>steps(MINT,.8-(((y-cy)/s+14)/9)*.35,x,y))}
function zs(sc,x,y,k,c){for(const[a,b,q]of[[0,0,3],[5,-7,4],[12,-16,6]].map(v=>v.map(n=>Math.round(n*k)))){for(let i=0;i<q;i++){sc.set(x+a+i,y+b,hex(c));sc.set(x+a+q-1-i,y+b+i,hex(c));sc.set(x+a+i,y+b+q-1,hex(c))}}}
// The tune, one frame for each bar. f: {x, y, w, clef, time, end}; X and Y give a note's place.
function frames({x,y,w,s,per,pitch}){const lead=s*3.6,time=s*2.6,bw=(w-lead-time)/per;return[0,1,2,3].map(b=>{const c=b%per,r=b/per|0,first=c==0;return{x:x+(first?0:lead+time+c*bw),y:y+r*pitch,w:bw+(first?lead+time:0),pad:first?lead+time:0,clef:first,time:b==0,end:b==3}})}
function tune(m,fs,o){const{s,line,ink,rest,held,out,stem=ink,lit}=o,X=(b,t)=>fs[b].x+fs[b].pad+s*1.5+t*(fs[b].w-fs[b].pad-s*1.6)/4,Y=(b,st)=>fs[b].y+(8-st)*s/2,only=o.only??[0,1,2,3],has=b=>only.includes(b);
 for(const b of only){const f=fs[b];m.put(g=>{for(let i=0;i<5;i++)g.fillRect(Math.round(f.x),f.y+i*s,Math.round(f.x+f.w)-Math.round(f.x),1);if(!o.cards)g.fillRect(Math.round(f.x+f.w)-(f.end?3:1),f.y,f.end?3:1,s*4+1)},line);
  if(f.clef)m.put(g=>{g.translate(f.x+s*1.7,f.y+s*3+.5);g.scale(s,s);g.lineWidth=.23;g.lineCap='round';g.stroke(new Path2D(CLEF));g.beginPath();g.arc(-.27,1.95,.24,0,7);g.fill()},ink,{out});
  if(f.time)m.put(g=>{for(const q of[0,2]){g.save();g.translate(f.x+s*4.4,f.y+s*q);g.scale(s,s);g.fill(new Path2D('M.15 .08L.6 .08L.6 1.15L.95 1.15L.95 1.5L.6 1.5L.6 1.92L.2 1.92L.2 1.5L-.95 1.5L-.95 1.15zM.2 .62L-.38 1.15L.2 1.15z'),'evenodd');g.restore()}},ink,{out})}
 for(const[b,t,v]of RESTS)if(has(b)){const rx=X(b,t),ry=Y(b,4);m.put(g=>{if(v=='q'){g.translate(rx,ry);g.scale(s,s);g.fill(new Path2D('M-.3 -1.5L.4 -.6C.05 -.2 .05 0 .5 .65C-.1 .4 -.35 .75 .1 1.4C-.75 .95 -.65 .2 0 .3L-.45 -.35C0 -.7 0 -1 -.3 -1.5z'))}else g.fillRect(rx-.6*s,Math.round(v=='w'?ry-s+1:ry-s*.5),1.3*s,Math.round(s*.5))},rest)}
 const C=(st,b,t)=>o.color?o.color(st,b,t):ink,tip=Y(1,3)-3.3*s,joined=fs[1].y==fs[2].y&&!o.cards;
 m.put(g=>{g.lineWidth=1.3;const cv=(x1,x2,yy)=>{g.beginPath();g.moveTo(x1,yy-s*.75);g.quadraticCurveTo((x1+x2)/2,yy-s*1.6,x2,yy-s*.75);g.stroke()};if(joined)cv(X(1,3),X(2,0),Y(1,5));else{if(has(1))cv(X(1,3)+2,fs[1].x+fs[1].w,Y(1,5));if(has(2))cv(X(2,0)-s*(o.cards?1.4:2.2),X(2,0),Y(2,5))}},ink);
 if(has(1))m.put(g=>{const x1=X(1,0),k=Math.round(.6*s);g.fillRect(Math.round(x1)+k,tip,Math.round(X(1,.5)-x1)+1,Math.max(2,s*.45))},lit?lit(1,0)?stem:o.dim:stem,{out});
 for(const[b,t,st,v,bm]of TUNE)if(has(b)){const nx=X(b,t),ny=Y(b,st),k=lit&&!lit(b,t)?o.dim:stem;if(st==-2)m.put(g=>g.fillRect(nx-s,ny,s*2.1,1),k);m.note(v,nx,ny,s,C(st,b,t),{up:st<4,out,stem:k,flag:!bm,...(bm?{tip:tip-Math.round(ny)}:{})})}
 const h=[X(...HELD),Y(HELD[0],HELD[2])];if(has(2))m.note('q',h[0],h[1],s,held,{up:false,out,stem:o.heldStem??held});return{X,Y,h,notes:TUNE.map(n=>[X(n[0],n[1]),Y(n[0],n[2]),n[0],n[1]]).concat([[...h,HELD[0],HELD[1]]])}}
const tray2=(m,ph,c,out,y=ph?380:342)=>VAL.forEach((v,i)=>m.note(v,(ph?19+i*31.4:155+i*66)-(v[1]=='.'?2:0),y,ph?5:7,hex(c),{out}));
// true where a background star would sit on a staff and could be taken for part of the music
const offStaff=(y0,pitch,ph)=>(x,y)=>{if(ph?y<52:y<50&&(x<275||x>475))return 1;for(let r=0;r<(ph?4:2);r++){const t=y0+r*pitch;if(y>t-(ph?8:12)&&y<t+(ph?32:48))return 1}return 0};
const solid=(sc,c)=>{c=hex(c);for(let i=0;i<sc.p.length;i++)sc.p[i]=c[i%3]};
// Ground: a flat shape with an ink outline and a grassy, dithered edge.
function land(sc,fn,body,rim){const a=hex(body),b=hex(rim),m=mix(a,b,.4).map(Math.round),k=hex(INK);for(let x=0;x<sc.W;x++){const y=Math.round(fn(x)),g=h2(x>>1,7)*3|0;for(let j=y-1-g;j<sc.H;j++){const d=j-y+g;sc.set(x,j,d<0?k:d<2?b:d<7&&bay(x,j)>d/7-.35?m:a)}}}
function observatory(sc,ox,oy,k){
  const Q=(fn,c,e=0)=>sc.layer(g=>{g.translate(ox,oy);g.scale(k,k);g.lineJoin='round';fn(g);if(e){g.lineWidth=e/k;g.stroke()}g.fill()},c),box=(x,y,w,h)=>g=>{g.beginPath();g.rect(x,y,w,h)},dome=g=>{g.beginPath();g.arc(0,-14,40,Math.PI,0);g.closePath()};
  sc.glow(ox-14*k|0,oy-46*k|0,60*k|0,'#ffc85a',.35);
  const TA=-2.45,along=(a,b,w)=>g=>{g.save();g.translate(-8,-34);g.rotate(TA);g.beginPath();g.rect(a,-w/2,b-a,w);g.restore()},tube=along(-12,44,11);
  Q(dome,INK,3);Q(dome,(x,y)=>steps(R(['#2a2f78','#3f4cb4','#6278ea','#93a8ff']),.72-(x-ox)/(40*k)*.35-(y-oy+34*k)/(40*k)*.3,x,y));
  const slit=g=>{g.beginPath();g.moveTo(-26,-14);g.bezierCurveTo(-26,-36,-18,-50,-10,-53);g.lineTo(6,-54);g.bezierCurveTo(-4,-44,-6,-30,-6,-14);g.closePath()};Q(slit,INK,2);Q(slit,'#ffd977');
  Q(tube,INK,3);Q(tube,'#c99a50');Q(along(-12,44,4),'#f4d08a');for(const[a,b,w]of[[40,50,16],[14,19,13],[-16,-10,8]]){Q(along(a,b,w),INK,3);Q(along(a,b,w),a==40?'#93a8ff':'#8c5f34')}
  Q(box(-46,-14,92,9),INK,3);Q(box(-46,-14,92,9),'#8c7ad0');Q(box(-39,-5,78,40),INK,3);Q(box(-39,-5,78,40),(x,y)=>steps(R(['#2c2558','#4a3f8c','#5f52ac']),.85-(x-ox)/(40*k)*.45,x,y));Q(g=>{g.beginPath();g.arc(16,12,7,Math.PI,0);g.lineTo(23,24);g.lineTo(9,24);g.closePath()},'#ffd977',2);}
function shelf(sc,ph){const sy=ph?400:366,sx=ph?0:118,sw=ph?sc.W:404;for(let j=-1;j<(ph?22:26);j++)for(let i=0;i<sw;i++)sc.set(sx+i,sy+j,hex(j<0||j==(ph?21:25)?INK:j<2?'#a87a58':'#5a3a3e'))}
// A jar for each note value, standing on y = sy.
function jars(sc,ph,sy){
  VAL.forEach((v,i)=>{const x=Math.round(ph?19+i*31.4:155+i*66),w=ph?12:20,h=ph?32:44,top=sy-h;sc.glow(x,top+h*.55|0,w*1.9|0,'#ffc85a',.38);const J=e=>g=>{g.beginPath();g.roundRect(x-w-e,top+4-e,w*2+e*2,h-5+e,ph?5:8);g.fill()};sc.layer(J(1),INK);sc.layer(J(0),'#8fb4e8');sc.layer(J(-1),(X,Y)=>Math.hypot(X-x,(Y-top-h*.55)*.8)/w+bay(X,Y)*.4<.72?hex('#4a3a3a'):hex('#1d2348'));
   sc.layer(g=>g.fillRect(x-w+2,top+9,1,h*.45),'#dcebff');sc.layer(g=>g.fillRect(x-w*.72-1,top-3,w*1.44+2,8),INK);sc.layer(g=>g.fillRect(x-w*.72,top-2,w*1.44,6),'#c99a6a');sc.layer(g=>g.fillRect(x-w*.72,top-2,w*1.44,2),'#eac69a')});}
Object.assign(BO,{
 // 1. The first round's night, solid, with clouds where the hills were
 D(ph){const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H);solid(sc,'#05072e');dots(sc,ph?70:150,3,H*.75,DOTCOLS,offStaff(ph?60:76,ph?58:88,ph));
  const f=frames(ph?{x:7,y:60,w:181,s:6,per:1,pitch:58}:{x:30,y:76,w:580,s:9,per:2,pitch:88}),s=ph?6:9,cl=(y,r,seed,body,rim)=>clouds(sc,{y,r,seed,body,rim,dip:ph?4:12});
  cl(ph?318:298,ph?17:32,4,'#0d1250','#2c3aa0');cl(ph?340:328,ph?20:38,7,'#131b6e','#3c50c8');
  buddy(sc,ph?152:548,ph?306:276,ph?21:36);zs(sc,ph?174:590,ph?283:240,ph?.8:1.4,'#fff2b0');
  cl(ph?362:362,ph?22:42,12,'#1a2590','#5570ee');cl(ph?398:392,ph?22:36,15,'#0d1250','#2c3aa0');
  const o={s,line:'#7f92e8',ink:'#fff6d8',rest:'#aab6f5',held:'#ffd84a',out:'#05072e'},{h:[x,y]}=tune(m,f,o);
  rainbow(sc,[[x,y],[x+s*2,y+s*(ph?4:6)],[x+s*7,y+s*(ph?5.5:9)],[x+s*(ph?14:15),y+s*(ph?5:8)]],s*2.1,{from:.045});
  ph?shooting(sc,76,298,22,-.6,3):shooting(sc,52,258,58,-.4,4);
  tray2(m,ph,'#fff6d8','#05072e');return[sc,m]},
 // 2. Moon, violet cloud bank, colored notes, and the star awake and teaching
 E(ph){const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H);solid(sc,'#130a2e');dots(sc,ph?60:120,21,H*.72,['#a78bf0','#ffe9a8','#d9c8ff'],offStaff(ph?76:92,ph?52:84,ph));
  const s=ph?6:9,f=frames(ph?{x:7,y:76,w:181,s,per:1,pitch:52}:{x:30,y:92,w:580,s,per:2,pitch:84});
  ph?moon(sc,24,291,9):moon(sc,76,266,17);
  const cl=(y,r,seed,body,rim,dip=ph?-5:-16)=>clouds(sc,{y,r,seed,body,rim,dip,depth:12});
  cl(ph?334:318,ph?17:30,31,'#2a1460','#6a3fc0');cl(ph?350:340,ph?20:36,33,'#3a1c86','#8a58e0');
  buddy(sc,ph?160:556,ph?318:284,ph?20:36,{pose:'teach'});
  cl(ph?368:366,ph?22:40,38,'#4a28a4','#a878f4');cl(ph?404:396,ph?20:30,41,'#5a36bc','#bb92ff');
  const o={s,line:'#9484c8',ink:'#f6f0ff',stem:'#f6f0ff',rest:'#b3a4de',held:pc(4),color:pc,out:'#130a2e'},{h:[x,y]}=tune(m,f,o);
  rainbow(sc,[[x,y],[x+s*2,y+s*(ph?4:6)],[x+s*6,y+s*(ph?5:8.5)],[x+s*(ph?14:13),y+s*(ph?4.6:8.5)]],s*2.1,{from:.045});
  if(!ph)shooting(sc,372,34,44,-.35,3);
  tray2(m,ph,'#f6f0ff','#130a2e',ph?386:342);for(let i=0;i<7;i++)sc.star(ph?17+i*27:176+i*48,ph?46:58,ph?8:12,{key:.5,cols:[.45,0,.3,.6].map((t,k)=>mix(hex(PITCH[i]),k?[255,255,255]:[60,30,80],t)),out:'#2a2240'});
  return[sc,m]},
 // 3. Playing: the star flies over the tune and the notes light up into a constellation
 F(ph){const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H);solid(sc,'#08070f');dots(sc,ph?64:140,51,H*.7,['#6f78c8','#c86f8a','#6fc8a8','#ffe9a8'],offStaff(ph?72:98,ph?60:90,ph));
  const s=ph?6:9,f=frames(ph?{x:7,y:72,w:181,s,per:1,pitch:60}:{x:30,y:98,w:580,s,per:2,pitch:90}),lit=(b,t)=>b<1||b==1&&t<=1;
  land(sc,x=>(ph?338:292)+Math.sin(x/W*7+1)*(ph?5:12),'#12122a','#2a2c5c');observatory(sc,ph?154:548,ph?345:300,ph?.52:1);
  land(sc,x=>(ph?356:326)+Math.cos(x/W*6)*(ph?3:8),'#17183a','#3a4a8c');shelf(sc,ph);jars(sc,ph,ph?400:366);
  const o={s,line:'#767a9e',ink:'#f4f0ff',stem:'#fff3c0',rest:'#9a9cc0',dim:'#b4b6d6',held:'#b4b6d6',out:'#08070f',lit,color:(st,b,t)=>lit(b,t)?hex('#ffe066'):hex('#b4b6d6')},{notes,X}=tune(m,f,o);
  const L=notes.filter(n=>lit(n[2],n[3]));for(const n of L)sc.glow(n[0]|0,n[1]|0,s*2.1|0,'#ffc040',.85);
  for(let i=1;i<L.length;i++){const[a,b]=[L[i-1],L[i]];const D=Math.hypot(b[0]-a[0],b[1]-a[1]);if(f[a[2]].y!=f[b[2]].y||D<s*5)continue;for(let d=s*1.7;d<D-s*1.5;d+=1)if((d|0)%4<2)sc.set(a[0]+(b[0]-a[0])*d/D,a[1]+(b[1]-a[1])*d/D,hex('#fff3c0'))}
  const px=X(1,1),t=f[1].y,by=t-s*(ph?1.9:2.9);for(let j=by|0;j<t+s*5;j++)if(j&1)sc.set(px,j,hex('#ffe066'),.8);
  const l=ph?Math.min(px,110):px-24;rainbow(sc,[[px-4,by+1],[px-l*.3,by-s*1.4],[px-l*.6,by+s*.9],[px-l,by-s*.1]],s*1.9,{fade:.45,grow:.1});buddy(sc,px|0,by|0,ph?11:18,{pose:'fly',glow:.4,rot:.12});
  tray2(m,ph,'#ffe9a0','#241c30',ph?389:350);return[sc,m]},
 // 4. A deck: every bar is a card, and so is every note value
 G(ph){const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H);solid(sc,'#241a45');for(let i=0;i<(ph?26:60);i++){const x=h2(i,71)*W|0,y=h2(i,72)*H|0,q=1+h2(i,73)*2.2|0,c=hex(['#4a3a80','#4a3a80','#f0c65a','#bba6ff'][i%4]);for(let a=0;a<q;a++)for(let b=0;b<q;b++)sc.set(x+a,y+b,c)}
  ph?shooting(sc,172,46,22,-2.75+Math.PI*2,3):shooting(sc,470,34,60,-.3+Math.PI*0,4);
  buddy(sc,ph?38:92,ph?280:318,ph?20:44,{pose:'teach',glow:0});return[sc,null]}});
// The deck's own pictures: four bars, six note values and the rainbow, each see-through.
const DECK=['#d8433c','#c2620c','#a97800','#3f9b3a','#1f86c4','#5a58d6','#a43ccc'],dpc=st=>hex(DECK[(((st+2)%7)+7)%7]);
function deck(ph){const s=ph?5:8,w=ph?88:142,h=ph?78:112,out={},ink='#1f1838',pad=ph?5:7,hs=[];
 for(let b=0;b<4;b++){const m=new Music(w,h),one=[0,1,2,3].map(i=>({x:pad,y:ph?32:44,w:w-pad*2,pad:i?0:s*6.2,clef:!i,time:!i,end:0}));const r=tune(m,one,{s,only:[b],cards:1,line:'#8a80a4',ink,rest:'#6a6088',color:dpc,held:dpc(4),heldStem:ink,out:null});if(b==2)hs.push(r.h);out['bar'+(b+1)]=m}
 VAL.forEach((v,i)=>{const m=new Music(ph?28:58,ph?34:56);m.note(v,(ph?13:28)-(v[1]=='.'?3:0),ph?26:42,ph?6:9,hex(ink));out['val'+(i+1)]=m});
 const T=new Scene(ph?195:640,ph?422:400);solid(T,'#ff00ff');const c=ph?{x:9,y:147}:{x:324,y:58},a=[c.x+hs[0][0],c.y+hs[0][1]],e=ph?[143,340]:[418,300];
 rainbow(T,[[a[0]+s*1.1,a[1]+s*.9],ph?[a[0]+22,a[1]+62]:[a[0]-14,a[1]+78],ph?[e[0]+44,e[1]-104]:[e[0]+6,e[1]-76],e],s*2,{fade:.72,grow:.25});const M=new Music(T.W,T.H);for(let i=0;i<T.W*T.H;i++){const p=T.p.subarray(i*3,i*3+3);if(!(p[0]==255&&p[1]==0&&p[2]==255)){M.d.set([p[0],p[1],p[2],255],i*4)}}out.trail=M;return out}
window.go=async(ks=Object.keys(BO).filter(k=>k>'C').join(''))=>{const o={},f=async c=>{const u=new Uint8Array(await(await c.convertToBlob({type:'image/png'})).arrayBuffer());let t='';for(let i=0;i<u.length;i+=32768)t+=String.fromCharCode(...u.subarray(i,i+32768));return btoa(t)};
 for(const k of ks)for(const ph of[0,1]){const n=k+(ph?'p':'d'),[s,m]=BO[k](ph);o[n+'-sky']=await f(s.png());if(m)o[n+'-notes']=await f(m.png());if(k=='G'){const d=deck(ph);for(const q in d)o[n+'-'+q]=await f(d[q].png())}}return JSON.stringify(o)};
