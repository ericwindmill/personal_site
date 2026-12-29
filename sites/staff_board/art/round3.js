// Third round: the moon and star teacher while writing, the star's flight and the constellation while playing.
// H and I are set in the violet clouds, J and K at the observatory; the first of each pair is writing, the second playing.
const lit3=(b,t)=>b<1||b==1&&t<=1,waiting=st=>mix(pc(st),hex('#77719c'),.5);
function pitchKey(sc,ph){for(let i=0;i<7;i++)sc.star(ph?17+i*27:176+i*48,ph?46:58,ph?8:12,{key:.5,cols:[.45,0,.3,.6].map((t,k)=>mix(hex(PITCH[i]),k?[255,255,255]:[60,30,80],t)),out:'#2a2240'})}
function staff3(sc,m,ph,{line,rest,out,play}){const s=ph?6:9,W=sc.W,f=frames(ph?{x:7,y:76,w:181,s,per:1,pitch:58}:{x:30,y:92,w:580,s,per:2,pitch:84}),base={s,line,rest,out,ink:'#f6f0ff'};
 if(!play){pitchKey(sc,ph);const{h:[x,y]}=tune(m,f,{...base,held:pc(4),color:pc});rainbow(sc,[[x+2,y],[x+s*2,y+s*(ph?4:6)],[x+s*6,y+s*(ph?5:8.5)],[x+s*(ph?14:13),y+s*(ph?4.6:8.5)]],s*2.1,{from:.045});return}
 const dim='#b7afd6',{notes,X}=tune(m,f,{...base,stem:'#fff3c0',dim,lit:lit3,held:waiting(4),heldStem:dim,color:(st,b,t)=>lit3(b,t)?pc(st):waiting(st)});
 const L=TUNE.map((n,i)=>[...notes[i],n[2]]).filter(n=>lit3(n[2],n[3])),h=c=>'#'+c.map(v=>Math.round(v).toString(16).padStart(2,'0')).join('');
 for(const n of L)sc.glow(n[0]|0,n[1]|0,s*2.2|0,h(pc(n[4])),.8);
 for(let i=1;i<L.length;i++){const[a,b]=[L[i-1],L[i]],D=Math.hypot(b[0]-a[0],b[1]-a[1]);if(f[a[2]].y!=f[b[2]].y||D<s*5)continue;for(let d=s*1.7;d<D-s*1.5;d++)if((d|0)%4<2)sc.set(a[0]+(b[0]-a[0])*d/D,a[1]+(b[1]-a[1])*d/D,hex('#fff3c0'))}
 const px=X(1,1),t=f[1].y,by=t-s*(ph?1.9:2.9),l=ph?Math.min(px,110):px-24;for(let j=by|0;j<t+s*5;j++)if(j&1)sc.set(px,j,hex('#ffe066'),.8);
 rainbow(sc,[[px-4,by+1],[px-l*.3,by-s*1.4],[px-l*.6,by+s*.9],[px-l,by-s*.1]],s*1.9,{fade:.45,grow:.1});buddy(sc,px|0,by|0,ph?10:18,{pose:'fly',glow:.4,rot:.12})}
const clear3=ph=>{const f=offStaff(ph?76:92,ph?58:84,ph);return(x,y)=>f(x,y)||!ph&&y<45&&x<370};
const cloudsBoard=play=>ph=>{const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H),bg='#130a2e';solid(sc,bg);
 dots(sc,ph?60:120,21,H*.72,['#a78bf0','#ffe9a8','#d9c8ff'],clear3(ph));ph?moon(sc,24,294,8):moon(sc,76,266,17);
 const cl=(y,r,seed,body,rim,dip=ph?-5:-16)=>clouds(sc,{y,r,seed,body,rim,dip,depth:12});
 cl(ph?334:314,ph?17:30,31,'#2a1460','#6a3fc0');cl(ph?348:332,ph?20:36,33,'#3a1c86','#8a58e0');if(!play)buddy(sc,ph?160:556,ph?320:280,ph?20:36,{pose:'teach'});
 cl(ph?368:356,ph?18:34,38,'#432296','#a878f4');jars(sc,ph,ph?399:368);clouds(sc,{y:ph?400:371,r:ph?9:14,seed:44,body:'#4e2ca6',rim:'#bb92ff',depth:5});
 staff3(sc,m,ph,{line:'#9484c8',rest:'#b3a4de',out:bg,play});if(play)ph?shooting(sc,120,306,26,-.5,3):shooting(sc,452,262,60,-.4,4);else if(!ph)shooting(sc,372,34,44,-.35,3);
 tray2(m,ph,'#ffe9a0','#241c30',ph?389:354);return[sc,m]};
const observatoryBoard=play=>ph=>{const W=ph?195:640,H=ph?422:400,sc=new Scene(W,H),m=new Music(W,H),bg='#0a0714';solid(sc,bg);
 dots(sc,ph?64:140,51,H*.72,['#8f78d8','#c86f8a','#6fc8a8','#ffe9a8'],clear3(ph));ph?moon(sc,178,290,7):moon(sc,76,262,17);
 clouds(sc,{y:ph?338:300,r:ph?14:26,seed:62,body:'#1c1040',rim:'#4c3190',dip:ph?-3:-8,depth:9});
 land(sc,x=>(ph?346:302)+Math.sin(x/W*7+1)*(ph?4:9),'#191236','#3d2f78');observatory(sc,ph?168:584,ph?349:300,ph?.5:1);if(!play)buddy(sc,ph?112:478,ph?326:276,ph?17:30,{pose:'teach'});
 land(sc,x=>(ph?358:328)+Math.cos(x/W*6)*(ph?3:8),'#211746','#5a449c');shelf(sc,ph);jars(sc,ph,ph?400:366);
 staff3(sc,m,ph,{line:'#8379ae',rest:'#a79dcb',out:bg,play});if(play)ph?shooting(sc,60,312,28,-.5,3):shooting(sc,300,258,64,-.4,4);else if(!ph)shooting(sc,372,34,44,-.35,3);
 tray2(m,ph,'#ffe9a0','#241c30',ph?389:350);return[sc,m]};
Object.assign(BO,{H:cloudsBoard(0),I:cloudsBoard(1),J:observatoryBoard(0),K:observatoryBoard(1)});
