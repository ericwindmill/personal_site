const HC=[[-.42,-.42,.3],[.38,-.05,.22],[-.1,.35,.26],[.05,-.72,.17],[-.75,.12,.18]],HD=[[.3,-.45,.3],[-.35,-.15,.24],[.6,.1,.2],[-.05,-.8,.15]],HE=[[-.15,-.5,.32],[.55,-.3,.2],[-.6,-.1,.2],[.2,.1,.22]];
const VAL=['w','h.','h','q.','q','e'];
const PITCH=['#ff8f86','#ffb36b','#ffe066','#9bee7c','#7fd8ff','#a9b0ff','#dca0ff'];// C D E F G A B
const pc=st=>hex(PITCH[(((st+2)%7)+7)%7]);
function hills(sc,ph,base,list,cr=[HC,HD,HE]){for(const[x,y,rx,ry,fog,k,sd]of list)sc.hill(x,y,rx,ry,{fog,cr:cr[k],seed:sd})}
const BO={
 // light notes in the night sky, hills below
 A(ph){const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H);sc.sky(['#02031c','#05072e','#090c44','#0f1460'],'#3b2a8c',3,1);
  if(ph){sc.lights=[{x:158,y:314,r:75,c:hex('#ff9a4a'),a:1.1},{x:28,y:330,r:34,c:hex('#a6f060'),a:.9},{x:88,y:352,r:30,c:hex('#a6f060'),a:.8}];
   hills(sc,1,0,[[30,336,48,42,.62,1,4],[120,342,60,46,.55,2,5],[186,350,56,52,.25,0,2],[26,384,54,48,.16,2,3],[96,402,56,50,.05,0,1],[176,416,58,50,0,1,6],[20,432,50,42,0,0,7]]);
   sc.flower(28,320,6);sc.flower(88,344,6);sc.flower(112,318,3,{lime:false,stalk:false});sc.flower(55,306,3,{lime:false,stalk:false});sc.sleeper(158,300,24);sc.zzz(179,284,8,'#fff2b0')}
  else{sc.lights=[{x:548,y:282,r:150,c:hex('#ff9a4a'),a:1.1},{x:92,y:292,r:60,c:hex('#a6f060'),a:.9},{x:396,y:304,r:50,c:hex('#a6f060'),a:.8}];
   hills(sc,0,0,[[60,300,90,66,.7,1,4],[250,312,110,62,.66,2,5],[430,306,90,62,.68,0,9],[612,300,90,70,.5,1,8],[150,350,110,76,.4,0,2],[340,366,120,74,.36,1,3],[540,352,118,80,.16,2,6],[40,392,110,92,.1,2,1],[230,420,120,84,.05,0,7],[430,424,120,84,.02,1,10],[618,426,104,84,0,0,12]]);
   sc.flower(92,276,9);sc.flower(396,294,8);sc.flower(272,264,4,{lime:false,stalk:false});sc.flower(184,266,4,{lime:false,stalk:false});sc.flower(462,262,4,{lime:false,stalk:false});sc.flower(24,312,7);sc.sleeper(548,266,42);sc.zzz(590,240,9,'#fff2b0')}
  const o={line:'#7f92e8',ink:'#fff6d8',rest:'#aab6f5',held:'#ffd84a',out:'#05072e',trail:(m,x,y,s)=>{sc.glow(x|0,y|0,s*4|0,'#ffc93a',.75)}};
  staff(m,ph?{...o,x:7,y:60,w:181,s:6,per:1,pitch:58}:{...o,x:30,y:76,w:580,s:9,per:2,pitch:88});tray(m,ph,'#fff6d8','#05072e');return[sc,m]},
 // dark notes on a glowing slab of star
 B(ph){const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H);sc.sky(['#05062a','#0a0d48','#141a72','#2430a0'],'#6a3fb0',8,1);
  const P=ph?[5,54,185,266]:[44,62,552,204];
  if(ph){sc.lights=[{x:97,y:300,r:130,c:hex('#e88a5a'),a:.75}];hills(sc,1,0,[[10,80,40,50,.62,1,4],[182,66,44,52,.6,2,5],[20,356,60,54,.2,2,3],[176,360,60,56,.16,0,2],[98,398,70,54,.04,1,1],[12,430,60,48,0,0,7],[186,432,60,48,0,2,6]]);sc.sleeper(150,40,26)}
  else{sc.lights=[{x:320,y:240,r:330,c:hex('#e88a5a'),a:.8}];hills(sc,0,0,[[20,150,80,80,.66,1,4],[624,170,84,90,.6,2,5],[50,290,110,96,.3,0,2],[596,300,110,96,.26,1,3],[210,372,130,90,.14,2,6],[430,376,130,90,.1,0,8],[60,424,120,84,0,1,7],[320,440,130,84,0,2,1],[586,430,120,84,0,0,12]]);sc.flower(22,232,7);sc.flower(618,236,7);sc.flower(20,72,4,{lime:false,stalk:false});sc.sleeper(520,44,40)}
  slab(sc,...P);const o={line:'#92733f',ink:'#1a1458',rest:'#7a6a9c',held:'#c8322e',heldOut:null,trail:(m,x,y,s)=>{for(let j=-s*2;j<=s*2;j++)for(let i=-s*2;i<=s*2;i++)if(Math.hypot(i,j)<s*1.7+bay(x+i|0,y+j|0)*4)sc.set(x+i,y+j,hex('#ffc56e'),.75)}};
  staff(m,ph?{...o,x:13,y:78,w:169,s:6,per:1,pitch:62}:{...o,x:62,y:100,w:516,s:9,per:2,pitch:92});tray(m,ph,'#1a1458');return[sc,m]},
 // every pitch has its own star color
 C(ph){const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H);sc.sky(['#17162a','#1a1833','#1f1c40','#26204e'],'#3a2f62',5,.7);
  for(let y=0;y<H;y++)for(let x=0;x<W;x++)sc.add(x,y,[255,255,255],(h2(x,y)-.5)*.045);
  const g=new Scene(W,H);g.p.set(sc.p);g.star(ph?98:320,ph?190:186,ph?118:178,{cols:R(['#d99a2e','#f0bc3c','#ffd65a']),key:.5,out:'#ffe58a'});for(let i=0;i<sc.p.length;i++)if(Math.abs(g.p[i-i%3]-sc.p[i-i%3])>60)sc.p[i]=Math.min(255,sc.p[i]+g.p[i]*.2);
  if(ph){hills(sc,1,0,[[20,410,56,40,.35,2,3],[110,420,60,40,.22,0,1],[186,412,46,44,.1,1,6]])}else hills(sc,0,0,[[70,404,110,62,.45,1,4],[260,420,120,62,.35,2,5],[450,416,120,66,.25,0,2],[610,404,90,74,.1,1,3]]);
  const o={line:'#8d88b8',ink:'#f4f0ff',stem:'#f4f0ff',rest:'#a7a1cf',held:pc(4),color:pc,out:'#17162a',trail:(m,x,y,s)=>comet(sc,x,y,s)};
  staff(m,ph?{...o,x:7,y:78,w:181,s:6,per:1,pitch:56}:{...o,x:30,y:92,w:580,s:9,per:2,pitch:88});tray(m,ph,'#f4f0ff','#17162a');
  const n=7;for(let i=0;i<n;i++){const x=ph?17+i*27:176+i*48,y=ph?46:58,r=ph?9:13;sc.star(x,y,r,{key:.5,cols:[0,.35,.7,1].map((t,k)=>k<1?mix(hex(PITCH[i]),[60,30,80],.45):mix(hex(PITCH[i]),[255,255,255],(k-1)*.35)),out:'#2a2240'})}
  return[sc,m]}};
function comet(sc,x,y,s){const cs=['#ff5a78','#ff9a3c','#ffe14a','#7be86a','#4fb4ff','#a45cff'].map(hex),N=700,ex=x+s*13,ey=y+s*7,mx=x+s*3,my=y+s*8.5;for(let i=25;i<N;i++){const t=i/N,u=1-t,px=u*u*x+2*u*t*mx+t*t*ex,py=u*u*y+2*u*t*my+t*t*ey;let dx=2*u*(mx-x)+2*t*(ex-mx),dy=2*u*(my-y)+2*t*(ey-my);const m=Math.hypot(dx,dy);dx/=m;dy/=m;const w=s*.36*(.8+t*.7);for(let k=0;k<6;k++)for(let q=0;q<w;q+=.5){const o=(k-3)*w+q,X=px+dy*o|0,Y=py-dx*o|0;if(1-t*1.02+bay(X,Y)*.55>.3)sc.set(X,Y,cs[k])}}}
function slab(sc,x,y,w,h){const cut=(i,j)=>{const c=6,a=Math.min(i,w-1-i),b=Math.min(j,h-1-j);return a+b<c};sc.glow(x+w/2|0,y+h/2|0,Math.max(w,h)*.72|0,'#ffd970',.3);
 for(let j=0;j<h+5;j++)for(let i=0;i<w;i++){if(j>=h){if(!cut(i,j-5)&&(j>=h||cut(i,j)))sc.set(x+i,y+j,hex('#7a4a2c'));continue}if(cut(i,j)){if(j>h/2&&!cut(i,j-5))sc.set(x+i,y+j,hex('#7a4a2c'));continue}const e=Math.min(i,j,w-1-i,h-1-j),lt=Math.min(i,j)==e;let c;if(e<1||cut(i-1,j)||cut(i+1,j)||cut(i,j-1)||cut(i,j+1))c=hex('#8a5a30');else if(e<4)c=hex(lt?'#fffbe2':'#e9b850');else{const f=fbm((x+i)/38,(y+j)/38);c=ramp(R(['#fde9a4','#fff0b8','#fff5cc','#fff9dc']),.35+f*.6-(j/h)*.18,x+i,y+j,.8)}sc.set(x+i,y+j,c)}}
function tray(m,ph,c,out){VAL.forEach((v,i)=>{const x=ph?19+i*31.4:155+i*66,y=ph?380:342;m.note(v,x-(v[1]=='.'?2:0),y,ph?5:7,hex(c),{out})})}
window.go=async()=>{await document.fonts.load('700 20px "Pixelify Sans"');const o={};for(const k of 'ABC')for(const ph of[0,1]){const[s,m]=BO[k](ph);const f=async c=>{const b=await c.convertToBlob({type:'image/png'}),u=new Uint8Array(await b.arrayBuffer());let t='';for(let i=0;i<u.length;i+=32768)t+=String.fromCharCode(...u.subarray(i,i+32768));return btoa(t)};o[k+(ph?'p':'d')+'-sky']=await f(s.png());o[k+(ph?'p':'d')+'-notes']=await f(m.png())}return JSON.stringify(o)};
