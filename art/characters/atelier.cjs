/*
 * 布衣天下 · 柳溪衣箱 / 柳溪戏班造型与动作原稿
 * Offline, deterministic pixel atlas compiler. No dependencies or external art.
 * Run with Node 18+ from this directory. Values below are native logical pixels.
 */
'use strict';
const fs=require('node:fs'),path=require('node:path'),zlib=require('node:zlib');
const {sin,cos,PI,round:R,floor:F,ceil,max,min,abs}=Math, D=PI/180;
const TAB=Array.from({length:256}, (_,i)=>{for(let j=0;j<8;j++)i=(i>>>1)^((i&1)?0xedb88320:0);return i>>>0;});
const e32=x=>{const b=Buffer.alloc(4);b.writeUInt32BE(x>>>0);return b};
function chunk(id,data){let p=Buffer.concat([Buffer.from(id),data]),v=-1;for(const b of p)v=TAB[(v^b)&255]^(v>>>8);return Buffer.concat([e32(data.length),p,e32(v^-1)])}
function png(o,dest){
 const {w,h,p}=o,B=Buffer.alloc((w*4+1)*h);
 let k=0;for(let y=0;y<h;y++){B[k++]=0;for(let i=y*w;i<w*(y+1);i++){B.writeUInt32BE(p[i],k);k+=4}}
 const head=Buffer.concat([e32(w),e32(h),Buffer.from([8,6,0,0,0])]);
 fs.writeFileSync(dest,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',head),chunk('IDAT',zlib.deflateSync(B,{level:8})),chunk('IEND',Buffer.alloc(0))]));
}
const color=s=>(parseInt(s,16)*256+255)>>>0;
const strip=txt=>txt.split(' ').map(color);
const [K,KI,H0,H1,H2,H3,BR,WOOD,GOLD,PALE,ICE,STEEL,COLD,LEATH,RED,DARK,CLOTH,COTTON,COAL,WHITE]=strip('241e2a 46323a 2b2331 44333a 654749 956863 814535 b56b43 e5ab51 fcdc94 f6f4c6 a6bebe 546075 5b3836 bc4132 6d2e35 988272 e9d4a1 171923 fff6d3');
const skin=[...['854238 c36b49 e89d67 f8c58a ffe6b3','653332 a04e39 c97b4e eca568 f7c687','ac5c48 d77956 f0ac75 fcd69c ffe9bf','7b4436 ad6248 d88d5f e4b67c f6dca5'].map(strip)];
const hair=[strip('251f2c 3b2e38 59404a 795754'),strip('382935 644945 98674c c48b58'),strip('3a3343 625359 9e8576 d0b497'),strip('393341 615966 938e8f d4cdb0'),strip('201e2b 303044 464658 747080')];
const pal={};for(const [k,v] of Object.entries({
 jade:'193341 245357 3d8280 72b29d b6d6a7', plum:'3b253a 703550 9f5668 cd827b fed6ab', tan:'593b37 8e5938 c68149 eeb662 ffdf9b', ember:'542737 8e3035 c44732 ef753b ffb449', green:'293b38 3c5943 5e8455 93ad69 d8d28d', blue:'23263d 2f3f61 465f80 718fa4 c2d7cf', oat:'5c4342 8a6754 ba966c dec696 f8dea5', lilac:'3d2d48 544468 81618b ac859e e9b99f', dusk:'282337 383347 555065 7f7082 bca28c', red:'522336 762b3b ab3938 de5942 f9a462', river:'26384b 33566c 568396 85a9af b2cfbb', white:'474357 706470 9f9992 d0c3aa fff1c8', iron:'252837 33394d 4f586a 879194 c9caad', gold:'5e3527 8e532d b77a36 e4b543 fbe289', ochre:'4f3130 794032 985139 d77d40 f4b35c', pine:'193038 244940 4a7157 729567 c7be83', sable:'302433 4d3138 754744 a77159 d2a773', sky:'1c3040 30576a 437d95 7db4c2 bde0d6', ash:'33313c 4c4b51 696765 93846d c4ac7c', black:'1e1f2b 2a2735 3e3544 634955 b18570'
}))pal[k]=strip(v);
function surface(w,h,bg=0){return {w,h,p:new Uint32Array(w*h).fill(bg)}}
let o,m=[1,0,0,1,0,0];
function begin(w,h,x=0,y=0){o=surface(w,h);m=[1,0,0,1,x,y];}
const tr=(x,y)=>[x*m[0]+y*m[2]+m[4],x*m[1]+y*m[3]+m[5]];
function at(x,y,f,rot=0,sx=1,sy=sx){const b=m, [a,c]=tr(x,y), d=cos(rot*D), e=sin(rot*D);
 m=[(b[0]*d+b[2]*e)*sx,(b[1]*d+b[3]*e)*sx,(b[2]*d-b[0]*e)*sy,(b[3]*d-b[1]*e)*sy,a,c];f();m=b;}
function pixel(x,y,c){if(x>=0&&y>=0&&x<o.w&&y<o.h)o.p[y*o.w+x]=c}
function p(c,x,y){[x,y]=tr(x,y);pixel(R(x),R(y),c)}
function line(x,y,X,Y,c,d=1){x=R(x);y=R(y);X=R(X);Y=R(Y);const dx=abs(X-x),dy=-abs(Y-y),sx=X>x?1:-1,sy=Y>y?1:-1,a=-F(d/2),b=a+d; let error=dx+dy;
 while(true){if(d===1)pixel(x,y,c);else for(let j=a;j<b;j++)for(let i=a;i<b;i++)pixel(x+i,y+j,c);if(x===X&&y===Y)break;
 const z=error*2;if(z>=dy){x+=sx;error+=dy}if(z<=dx){y+=sy;error+=dx}}
}
function cut(c,d,...v){let [x,y]=tr(v[0],v[1]);for(let i=2;i<v.length;i+=2){const [X,Y]=tr(v[i],v[i+1]);line(x,y,X,Y,c,d);x=X;y=Y}}
const L=(c,...v)=>cut(c,1,...v);
function P(c,...v){
 let y0=1e3,y1=-1e3;for(let i=0;i<v.length;i+=2){let [x,y]=tr(v[i],v[i+1]);v[i]=x;v[i+1]=y;y0=min(y,y0);y1=max(y,y1)}
 for(let y=ceil(y0);y<=F(y1);y++){const X=[];for(let j=v.length-2,i=0;i<v.length;j=i,i+=2){if((v[i+1]>y)!=(v[j+1]>y))X.push(v[i]+(y-v[i+1])*(v[j]-v[i])/(v[j+1]-v[i+1]))}
 for(let i=0;i<X.length;i++)for(let j=i+1;j<X.length;j++)if(X[i]>X[j])[X[j],X[i]]=[X[i],X[j]];
 for(let i=0;i<X.length;i+=2)for(let x=ceil(X[i]);x<=F(X[i+1]);x++)pixel(x,y,c)}
 for(let i=0,j=v.length-2;i<v.length;j=i,i+=2)line(v[i],v[i+1],v[j],v[j+1],c)
}
function E(c,x,y,r,s=r){if(!s||!r)return p(c,x,y);let v=[];for(let i=0;i<18;i++){const a=i*PI/9;v.push(x+r*cos(a),y+s*sin(a))}P(c,...v)}
function B(c,x,y,w,h){if(w===1)return L(c,x,y,x,y+h-1);if(h===1)return L(c,x,y,x+w-1,y);P(c,x,y,x+w-1,y,x+w-1,y+h-1,x,y+h-1)}
function halo(c=K){const {p:a,w,h}=o;let q=a.slice();for(let y=1;y<h-1;y++)for(let x=1,i=y*w+1;x<w-1;x++,i++)if(!q[i]&&(q[i-1]||q[i+1]||q[i-w]||q[i+w]))a[i]=c}
function trim(cx,cy){
 const {w,h,p:a}=o;let l=w,t=h,r=0,b=0; for(let y=0,i=0;y<h;y++)for(let x=0;x<w;x++,i++){if(a[i]){l=min(l,x);t=min(t,y);r=max(r,x);b=max(b,y)}}if(l<1||t<1||r>=w-1||b>=h-1)throw Error('unplanned clipping '+[l,t,r,b,w,h]);
 const out=surface(r-l+1,b-t+1); for(let y=t;y<=b;y++)out.p.set(a.subarray(y*w+l,y*w+r+1),(y-t)*out.w);out.dx=l-cx;out.dy=t-cy;return out;
}
function paste(dest,t,x,y,z=1){for(let j=0;j<t.h;j++)for(let i=0;i<t.w;i++){const c=t.p[j*t.w+i];if(c)for(let u=0;u<z;u++)for(let v=0;v<z;v++){
 const xx=x+i*z+u,yy=y+j*z+v;if(xx>=0&&yy>=0&&xx<dest.w&&yy<dest.h)dest.p[yy*dest.w+xx]=c}}}
const cast={};
function add(id,name,suit,trim,head,tool,kind,opts={}){const f={id,name,suit,trim,head,tool,kind,sz:1,hair:0,skin:0,...opts};cast[id]={...f,c:pal[suit],r:pal[trim],s:skin[f.skin],h:hair[f.hair]}}
add('hero','陈野','jade','ember','hunter','blade','hunter',{sash:true,tail:1,mark:'mend'});
add('mother','柳氏','oat','red','kerchief','basket','robe',{female:true,skin:3,hair:2,bend:4,sz:.94,apron:true});
add('1','石大牛','ochre','oat','bull','cleaver','butcher',{bulky:true,skin:1,bare:true,apron:true,sz:1.13});
add('2','柳青禾','pine','gold','ribbon','bow','huntress',{female:true,skin:2,tail:2,quiver:true});
add('3','顾怀安','white','blue','scholar','fan','robe',{tail:1,slim:true,scroll:true});
add('4','苏宛','jade','white','coils','sprig','robe',{female:true,skin:2,bag:true});
add('5','秦铁','sable','iron','smith','hammer','butcher',{bulky:true,beard:'square',hair:3,skin:1,bare:true,apron:true});
add('6','马六','tan','pine','cap','crossbow','hunter',{tail:1,sz:.97,sash:true,bag:true});
add('7','阿蛮','plum','ochre','wild','twin','hunter',{sz:.93,sash:true,tail:3,hair:1,skin:1});
add('8','周重山','blue','oat','veteran','spear','armor',{beard:'long',hair:3,skin:3,shield:true,sz:1.04});
add('9','沈青','lilac','jade','flower','pipa','robe',{female:true,skin:2,tail:2,slim:true});
add('10','裴元','iron','sky','plume','spear','armor',{tail:1,cape:true,sz:1.06});
add('11','墨羽','dusk','gold','cog','crossbow','hunter',{bag:true,gear:true,skin:2,sz:.98});
add('12','鹿鸣','white','jade','bamboo','jian','wanderer',{tail:3,slim:true,sash:true,cape:true,hair:4,sz:1.04});
add('bandit','山匪','sable','tan','rag','blade','hunter',{skin:1,beard:'scruff',sz:.94});
add('archer','山弓手','tan','red','cap','bow','hunter',{quiver:true,sz:.95});
add('fire','掷火手','ochre','red','wrap','fire','hunter',{bag:true,bend:2});
add('brute','力士','sable','ochre','bull','maul','butcher',{bare:true,skin:1,bulky:true,beard:'square',sz:1.12});
add('wolf','野狼','ash','oat','wolf','claw','wolf');
add('scout','轻足','green','oat','rag','hook','hunter',{tail:2,sz:.92});
add('shield','盾卒','iron','red','helm','blade','armor',{shield:true});
add('spear','长枪卒','iron','ochre','caphelm','spear','armor');
add('crossbow','弩手','dusk','gold','caphelm','crossbow','armor',{quiver:true});
add('captain','校尉','red','iron','plume','jian','armor',{cape:true,beard:'square',sz:1.05});
add('healer','符水使','oat','gold','priest','staff','robe',{beard:'long',hair:2});
add('fanatic','黄帻悍卒','gold','ochre','yellow','twin','hunter',{skin:1,tail:2});
add('monk','执杖力士','ash','gold','beads','staff','robe',{bare:true,beads:true,bulky:true});
add('raider','涉水悍卒','ochre','white','cap','hook','armor',{skin:1});
add('rider','朔州铁骑','iron','sky','plume','spear','armor',{mount:true,horse:'ash',cape:true});
add('lancer','阵枪军','sky','iron','wing','spear','armor',{sz:1.03,shield:true});
add('frost','雪岭死士','river','white','fur','axe','hunter',{cape:true,hair:2,beard:'scruff'});
add('assassin','潜影','black','lilac','hood','twin','hunter',{mask:true,tail:1});
add('elite','梁军精卒','black','gold','wing','jian','armor',{cape:true,sz:1.03});
add('hammer','破阵卒','iron','gold','visor','maul','armor',{bulky:true,mask:true,sz:1.12});
add('banner','掌旗使','red','black','helm','flag','armor',{tail:1});
add('guard','近卫','black','red','visor','spear','armor',{shield:true,mask:true});
add('duelist','游剑客','lilac','red','hunter','jian','wanderer',{tail:3,sash:true,hair:1});
add('cart','机弩车','sable','red','cart','bolt','cart');
add('trap','陷阱','ochre','black','trap','spring','trap');
add('supply','辎重','tan','jade','cart','store','cart');
add('poqi','跛脚七','plum','gold','pirate','hook','hunter',{skin:1,bend:5,beard:'scruff',bag:true,sz:1.12,boss:true});
add('xiongba','熊霸','sable','ember','fur','twaxe','butcher',{cape:true,beard:'lion',bulky:true,bare:true,skin:1,sz:1.39,boss:true});
add('tugang','屠刚','iron','ember','visor','maul','armor',{shield:true,mask:true,bulky:true,sz:1.27,boss:true});
add('qian','钱满仓','red','gold','official','seal','robe',{beard:'thin',bulky:true,sz:1.12,boss:true});
add('hanbao','韩宝','gold','dusk','priest','staff','robe',{beard:'long',hair:2,cape:true,sz:1.29,boss:true});
add('lvxiao','吕骁','white','sky','wing','spear','armor',{cape:true,hair:4,sz:1.25,boss:true});
add('xiangmeng','项猛','red','black','horn','axe','armor',{beard:'lion',bulky:true,cape:true,skin:1,sz:1.44,boss:true});
add('cuixuan','崔玄','dusk','jade','scholar','fan','robe',{beard:'thin',gear:true,sz:1.22,boss:true});
add('liang','梁崇','black','gold','crown','jian','armor',{cape:true,beard:'square',sz:1.34,boss:true});
add('final','梁崇·困兽','red','gold','broken','twaxe','armor',{cape:true,beard:'square',sz:1.38,boss:true});
add('villager','乡亲','oat','jade','rag','none','hunter',{bag:true,skin:3});
add('elder','里长','ash','tan','veteran','cane','robe',{bend:4,hair:3,skin:3,beard:'long',sz:.95});
add('girl','小妹','plum','green','coils','none','robe',{female:true,skin:2,sz:.75});
add('duheng','杜衡','blue','gold','official','fan','robe',{beard:'long',hair:2});
add('gongsun','公孙弼','iron','red','official','jian','armor',{beard:'thin',cape:true});
// Head anchor at base of the neck; 3/4 front, always looks towards +x.
function head(a,f,b){
 const {h,c,r,s,head:hat}=a,angry=f.strike||f.cast||f.wind,closed=f.hit||f.dead||(f.mode==='idle'&&f.n===5&&a.id!=='hero');
 const low=['visor','hood'].includes(hat),helmed=['helm','visor','wing','horn','plume','caphelm'].includes(hat);
 E(K,0,-8,8,8);E(h[1],0,-8,7,7);
 P(h[0],-7,-10,-4,-15,3,-16,6,-13,7,-8,5,-4,2,0,-4,1,-7,-3);
 P(s[1],-2,-2,-2,2,2,2,4,-3);
 P(s[1],-4,-10,1,-13,6,-12,7,-9,7,-6,8,-5,7,-4,6,-2,5,-1,2,0,-2,-2,-3,-4);
 P(s[3],-2,-10,4,-12,7,-10,7,-6,8,-5,6,-5,6,-2,4,-1,1,-2,-2,-4);
 P(s[2],-4,-10,5,-11,6,-9,0,-9,-1,-6,-3,-4);L(s[4],1,-6,1,-5,3,-5);p(s[4],7,-6);
 E(s[1],-4,-5,2,2);L(s[3],-5,-6,-3,-6,-3,-5);p(s[0],-4,-4);
 if(!closed){
  L(K,-1,-9+(angry?-1:0),1,-9,3,-8+(angry?1:0));L(K,6,-9,7,-9);
  B(a.female?WHITE:s[4],0,-7,4,2);B(K,2,-7,2,2);p(H3,2,-6);L(K,6,-7,6,-6);if(a.female)L(K,-1,-8,2,-8);
 }else{L(K,0,-6,2,-7,3,-7);p(K,6,-6)}
 p(s[1],5,-5);L(s[1],4,-4,5,-4);
 L(a.female?RED:s[0],3,-3,5,-3);
 if((f.strike||f.hit)&&!a.beard){B(K,3,-3,3,2);p(COTTON,4,-3)}
 if(a.id==='mother'){L(s[0],0,-8,2,-8);p(s[0],0,-5);p(s[0],6,-3)}
 if(a.beard){
  const z=a.beard==='long'?5:a.beard==='lion'?4:a.beard==='square'?2:1;
  if(a.beard!=='thin')P(h[0],-3,-5,0,-3,2,-2,6,-2,5,z,3,z+1,0,0,-3,-1);
  L(h[0],2,-3,4,-4,6,-3);p(h[2],1,-2);
  if(a.beard==='long'||a.beard==='thin')P(h[1],2,-1,5,0,3,z+2,2,z+1);
  if(a.beard==='lion'){P(h[1],-5,-7,-1,-3,4,0,4,4,1,3,1,5,-3,3,-5,-1,-3,0);L(h[2],-4,-4,-2,-1,0,0)}
  if(a.beard==='scruff'){p(s[1],1,-2);p(s[1],4,-1);p(K,-1,-4)}
 }
 if(a.mask||hat==='hood'){P(c[0],-2,-5,2,-4,7,-6,7,-2,4,0,1,-1);L(c[2],-1,-5,4,-4,7,-5);L(c[3],4,-2,6,-3)}
 // Locks, temples, ear pins.
 if(hat!=='beads'&&hat!=='bull'){
  P(h[0],-7,-6,-8,-11,-4,-15,1,-16,6,-14,8,-11,5,-11,1,-13,-2,-9,-3,-3,-4,-4,-5,-7);
  P(h[1],-7,-9,-7,-12,-3,-15,1,-15,5,-14,2,-14,-3,-13);L(h[2],-6,-12,-3,-14,1,-14);p(h[3],-3,-14);
  if(!helmed&&hat!=='kerchief'){P(h[0],-4,-12,3,-14,6,-13,8,-12,5,-12,4,-9,1,-12,-2,-8);L(h[2],-4,-11,-2,-12);p(h[2],4,-13)}
 }
 if(a.female){p(GOLD,-4,-3);p(PALE,-4,-2);p(s[2],0,-4)}
 if(hat==='hunter'||hat==='ribbon'||hat==='wild'||hat==='pirate'){
  if(hat==='hunter'){E(K,-3,-17,4,3);E(h[1],-4,-18,3,2);L(h[2],-6,-18,-4,-19,-2,-19);B(r[2],-6,-16,6,2);L(r[4],-6,-16,-3,-16);
   P(h[0],-7,-11,-10,-12,-8,-13,-11,-14,-6,-15,-3,-12);L(h[3],-8,-14,-6,-14);L(h[0],1,-15,5,-14,8,-11,6,-11,7,-9);
   L(h[2],-4,-12,0,-14,2,-14);L(h[1],-3,-7,-3,-4);
  }else if(hat==='ribbon'){
   E(h[0],-6,-15,3,3);L(GOLD,-7,-13,-3,-17,0,-17);E(r[2],-6,-12,2);p(PALE,-7,-13);L(c[3],-5,-15,-2,-14,2,-14);L(h[2],-2,-12,-1,-13,2,-13);L(h[0],-2,-10,-2,-5,-1,-3)
  }else if(hat==='wild'){
   P(h[1],-7,-8,-10,-11,-7,-11,-10,-17,-5,-15,-5,-20,0,-17,1,-19,5,-15,8,-14,6,-11,1,-14);L(h[3],-8,-15,-5,-14);L(h[2],-4,-18,0,-15);
   L(r[2],-7,-9,-1,-11,4,-11,7,-10);p(PALE,-4,-10)
  }else{cut(GOLD,2,-7,-10,0,-12,7,-12);L(K,-3,-11,3,-6,7,-5);B(K,0,-8,4,3);p(RED,2,-7)}
 }else if(hat==='bull'||hat==='beads'){
  P(s[1],-7,-6,-7,-12,-4,-15,2,-16,6,-14,7,-10,3,-11,-2,-8,-5,-7);
  P(s[2],-6,-11,-4,-15,2,-15,6,-13,6,-11,1,-12);
  L(s[4],-4,-14,0,-15,2,-15);
  if(hat==='bull'){
   P(h[0],-7,-8,-7,-12,-4,-15,1,-16,5,-15,6,-13,2,-14,0,-12,-3,-12,-4,-8);
   E(h[0],-3,-17,3,2);L(r[2],-6,-16,-1,-16);L(h[2],-6,-12,-3,-14,1,-14);
   cut(r[1],3,-7,-9,-1,-11,6,-11);L(r[3],-7,-10,-2,-11,6,-12);B(r[4],-7,-10,3,1);L(s[0],0,-8,3,-7)
  }else{p(s[1],0,-12);p(s[1],2,-13);p(s[1],4,-12)}
 }else if(hat==='kerchief'){
  P(r[0],-9,-2,-7,-12,-3,-17,3,-17,7,-14,8,-11,3,-12,-2,-9,-4,-6,-7,2,-10,1);
  P(r[2],-8,-7,-7,-13,-3,-16,2,-16,6,-14,1,-14,-5,-10,-6,-6);
  L(r[3],-7,-12,-3,-16,1,-16);L(r[4],-6,-13,-4,-15);
  L(r[1],-7,-8,-4,-10,2,-14,7,-12);L(h[3],-4,-9,0,-12,3,-12);L(h[2],-5,-6,-4,-9);
  B(GOLD,-8,-5,2,2);L(h[3],-3,-7,-3,-5);
 }else if(hat==='coils'||hat==='flower'){
  E(h[0],-6,-14,4,4);E(h[1],-6,-15,3,2);E(h[0],1,-17,3,2);
  L(h[2],-8,-15,-6,-17,-5,-17);L(GOLD,-9,-12,1,-18);L(PALE,-9,-13,-6,-15);
  E(hat==='flower'?pal.red[2]:c[3],-6,-12,2,2);p(PALE,-6,-12);
  if(hat==='coils'){L(r[3],-6,-12,0,-15,5,-15);p(WHITE,1,-15)}else{L(GOLD,-8,-11,-8,-6);p(PALE,-8,-5);p(RED,-8,-4)}
 }else if(helmed){
  const u=hat==='wing'?r:pal.iron;
  P(K,-9,-4,-8,-12,-5,-17,1,-18,6,-15,9,-11,9,-9,4,-9,-2,-8,-4,-1,-8,0);
  P(u[1],-8,-4,-8,-12,-5,-16,0,-17,5,-15,8,-11,4,-11,-5,-9,-5,-3);
  P(u[2],-7,-10,-6,-14,-3,-16,0,-16,3,-15,4,-13,3,-11);L(u[3],-6,-13,-4,-15,0,-16);L(u[3],-7,-8,-7,-4);
  cut(u[0],2,-8,-10,3,-12,8,-11);L(GOLD,-7,-11,3,-13,7,-12);p(PALE,3,-13);
  L(u[3],2,-16,4,-14,4,-11);p(PALE,4,-12);p(GOLD,-6,-8);
  if(hat==='visor'){P(u[1],0,-6,5,-5,7,-6,7,-2,5,0,1,-1);L(u[3],0,-6,5,-5,7,-6);L(u[0],2,-4,3,-2);L(u[0],5,-4,5,-2);p(RED,2,-7);p(RED,6,-7)}
  if(['wing','plume','horn'].includes(hat)){
   let z=F(b*2);P(r[1],-2,-17,-2,-20,-6,-22,-12,-22,-17,-20+z,-21,-21+z,-19,-18+z,-9,-19,-6,-18);
   L(r[3],-1,-19,-5,-22,-12,-22,-17,-20+z);L(r[4],-5,-22,-10,-22);B(GOLD,-3,-18,4,2);
   if(hat==='wing'){P(c[3],-6,-9,-13,-14,-13,-17,-8,-14,-9,-17,-3,-12);L(ICE,-13,-17,-6,-12);p(GOLD,-5,-10)}
   if(hat==='horn'){P(GOLD,-6,-10,-14,-17,-14,-23,-11,-17,-5,-14);L(PALE,-14,-22,-12,-17,-6,-14);L(GOLD,4,-15,9,-20,9,-23)}
  }
 }else if(hat==='scholar'||hat==='official'||hat==='priest'||hat==='crown'||hat==='broken'){
  const u=hat==='priest'?c:pal.black;
  P(u[0],-8,-9,-7,-19,-5,-21,2,-20,5,-16,6,-12,2,-13,-4,-10);
  P(u[2],-7,-13,-6,-19,-2,-20,1,-19,4,-14,-1,-14);
  L(u[3],-6,-17,-5,-19,-3,-19);L(GOLD,-7,-12,-1,-14,5,-13);p(PALE,2,-14);
  if(hat==='priest'){B(RED,0,-19,2,5);L(PALE,-5,-17,-3,-19,-2,-16);B(r[1],-8,-13,2,8);p(PALE,-7,-5)}
  if(hat==='official'){B(K,-16,-16,10,3);L(H2,-15,-16,-10,-16);B(K,5,-16,6,3);B(RED,-1,-14,3,2)}
  if(hat==='crown'){P(GOLD,-7,-13,-9,-19,-5,-17,-4,-22,-1,-19,2,-24,5,-16,5,-13,-1,-14);L(PALE,-5,-16,-3,-20,0,-17,2,-22);B(RED,1,-16,3,3);p(PALE,2,-16)}
  if(hat==='broken'){L(GOLD,-8,-12,-3,-15,4,-14,3,-19);cut(h[0],3,-7,-13,-11,-8,-14,-5);P(h[1],-6,-10,-6,-18,-10,-21,-2,-20,1,-23,5,-18,8,-13,6,-10,1,-14);L(h[3],-4,-19,2,-20,4,-17)}
 }else if(hat==='bamboo'){P(LEATH,-15,-10,-4,-18,2,-19,15,-11,12,-9,-8,-8);P(pal.oat[2],-13,-11,-3,-18,1,-18,13,-11,5,-12);L(PALE,-12,-11,-3,-18,0,-18);L(GOLD,-13,-10,3,-12,14,-11);L(BR,-8,-12,-5,-15);L(BR,1,-16,6,-13);L(GOLD,-3,-7,2,-2)}
 else if(hat==='fur'){P(pal.ash[1],-9,-7,-9,-14,-4,-17,3,-17,8,-11,4,-12,-3,-9,-6,-3,-9,-2);
  for(let i=-7;i<=7;i+=3){let y=-12+R(abs(i-2)/4);E(CLOTH,i,y,2);L(COTTON,i-1,y-1,i+1,y-2)}p(RED,-7,-8)}
 else if(hat==='cap'||hat==='hood'){const u=hat==='hood'?c:r;
  P(u[0],-9,-3,-8,-13,-5,-16,3,-16,7,-11,2,-12,-4,-9,-5,-3);P(u[2],-8,-8,-7,-13,-4,-15,2,-15,4,-13,-1,-13);L(u[3],-8,-12,-4,-15,0,-15);L(u[3],-7,-10,1,-12,7,-11);p(u[4],-6,-11)}
 else if(hat==='rag'||hat==='yellow'||hat==='wrap'||hat==='smith'||hat==='veteran'||hat==='cog'){
  const u=hat==='yellow'?pal.gold:r;cut(u[0],4,-7,-9,0,-12,6,-11);cut(u[2],2,-7,-9,0,-12,6,-11);L(u[3],-7,-10,0,-13,6,-12);p(u[4],-5,-11);
  E(u[1],-8,-8,2,2);L(u[2],-8,-7,-11,-3,-11,0);
  if(hat==='yellow'||hat==='veteran'){P(u[1],-7,-12,-4,-16,3,-17,6,-13);L(u[3],-6,-14,-3,-16,1,-16)}
  if(hat==='cog'||hat==='smith'){E(K,-1,-12,3,3);E(GOLD,-1,-12,2,2);p(pal.sky[2],-1,-12);p(WHITE,-2,-13);B(K,4,-14,4,4);B(STEEL,5,-13,2,2)}
 }
}
const frames={idle:6,run:8,attack1:5,attack2:5,attack3:5,charge:6,heavy:6,dodge:6,hit:2,down:4,parry:4,skill_a:7,skill_b:8,assist:6,combo:10,wind:5,broken:4};
const moves={
 // hip extension / body compression / torso lean / grip x,y / wrist / spread / rotation
 attack1:[[-2,2,-3,-8,-31,-125,2], [2,1,5,12,-35,-35,3], [6,3,9,22,-24,3,7], [4,4,7,17,-16,33,7], [1,2,4,9,-19,19,3]],
 attack2:[[-2,4,2,1,-12,47,4],[3,4,6,19,-15,19,6],[6,2,7,21,-28,-21,7],[4,-1,5,10,-37,-74,5],[0,1,1,1,-33,-98,2]],
 attack3:[[-4,3,-4,-9,-28,-154,4],[0,-1,-2,1,-40,-115,4],[10,3,9,24,-22,9,10],[7,6,11,18,-16,38,8],[2,4,5,13,-17,18,5]],
 charge:[[-2,2,-1,-7,-23,-156,2],[-3,3,-3,-11,-26,-147,3],[-3,4,-3,-10,-28,-142,4],[-4,4,-4,-11,-30,-143,4],[-4,4,-4,-10,-30,-144,4],[-4,5,-4,-11,-29,-145,5]],
 heavy:[[-3,4,-4,-10,-30,-145,4],[0,1,-2,-2,-39,-113,5],[7,1,7,18,-34,-35,7],[10,7,9,24,-14,24,11],[7,7,8,20,-13,34,10],[4,4,5,13,-17,16,5]],
 hit:[[-3,3,-6,-10,-20,22,1],[-5,3,-8,-14,-21,41,3]],
 down:[[-3,5,-6,-7,-19,34,4],[-3,8,-7,-4,-13,12,5],[-4,10,-5,-9,-14,21,5],[-3,12,-3,-10,-15,25,5]],
 parry:[[0,3,1,6,-22,-65,3],[0,4,3,10,-21,-68,4],[3,4,5,14,-22,-63,5],[0,2,3,9,-22,-74,3]],
 skill_a:[[-3,5,-4,-9,-23,-176,4],[-2,3,-6,-13,-30,-154,4],[2,-2,0,2,-37,-94,5],[8,-2,10,22,-30,-14,10],[11,3,12,27,-22,3,12],[9,5,11,19,-15,24,10],[3,2,6,10,-22,-17,6]],
 skill_b:[[-2,4,-4,-12,-23,-155,5],[-3,4,-4,-15,-24,-189,5],[-4,0,0,-17,-28,-207,7],[5,-4,4,7,-41,-86,5],[9,1,10,22,-28,-12,10],[8,6,12,22,-14,29,11],[4,6,8,19,-15,40,8],[0,1,3,8,-20,12,2]],
 assist:[[-2,1,-1,-4,-22,29,2],[-2,3,2,2,-25,-46,3],[0,2,1,8,-33,-64,3],[0,1,1,12,-34,-55,3],[2,1,3,12,-30,-26,3],[0,1,2,8,-22,-4,2]],
 combo:[[-1,2,-2,-8,-24,24,3],[-3,4,-4,-12,-26,-149,5],[-4,6,-5,-12,-28,-154,7],[1,0,-2,-3,-36,-123,5],[3,-4,1,5,-40,-82,5],[5,-6,3,10,-39,-81,5],[8,-2,7,19,-35,-36,6],[10,3,11,23,-23,0,11],[7,8,10,22,-13,20,10],[2,4,4,13,-17,13,4]],
 wind:[[-1,1,-1,4,-24,-59,2],[-2,2,-2,0,-29,-88,3],[-2,3,-2,-6,-34,-115,4],[-3,4,-4,-10,-33,-135,4],[-4,5,-4,-10,-32,-138,5]],
 broken:[[-1,7,5,3,-15,30,3],[-2,8,7,5,-15,29,3],[-2,9,7,6,-15,27,4],[-1,8,6,4,-15,29,4]],
 dodge:[[1,7,6,6,-16,16,4],[4,10,5,1,-21,-150,1],[6,12,4,-1,-20,-158,-4],[5,12,4,2,-20,-168,-5],[3,10,6,-2,-19,-158,-2],[2,6,6,8,-16,31,3]]
};
function state(a,mode,n){
 const u=n/frames[mode], swing=sin(2*PI*u),beat=cos(2*PI*u),run=mode==='run',dodge=mode==='dodge',wind=mode==='wind'||mode==='charge',strike=mode.startsWith('attack')||mode==='heavy',cast=['skill_a','skill_b','combo','assist'].includes(mode),hit=mode==='hit'||mode==='broken',dead=mode==='down',bow=['bow','crossbow'].includes(a.tool);
 let [hx,Y,lean,gx,gy,ang,spread]=moves[mode]?.[n]||[0,run?-R(abs(beat)*2):R(swing*.8),run?6:2,run?-3+R(beat*7):5,run?-19-R(max(0,beat)*6):-20+R(swing),run?161+R(beat*9):32+R(swing*2),0];
 let back=[-7-spread,0],near=[7+spread,0];
 if(run){near=[R(12*swing)-3,-R(max(0,-beat)*8)];back=[-R(12*swing)-3,-R(max(0,beat)*8)];hx=0}
 if(a.bend){lean+=a.bend;Y+=2}
 if(a.id==='poqi')back[0]+=4;
 if(dead){back=[-12,0];near=[9,-1]}
 let bx=hx+lean,by=Y-29,sx=bx+1,sy=by-3;
 let relax=mode==='idle'||run||hit||mode==='broken';let secondary=[bx+9,by+8];
 if(!run&&mode==='idle'&&a.kind==='robe'){gx=5;gy=-22+Y;ang=-40;secondary=[7,-25+Y]}
 if(run){secondary=[bx+3-R(beat*5),by+6+R(beat*3)]}
 if((strike||cast||wind)&&!bow)secondary=[bx-6,by+6];
 if(mode==='parry')secondary=[bx+9,by+4];
 if(a.tool==='spear'||a.tool==='staff'||a.tool==='flag'||a.tool==='cane'){
  if(!strike&&!cast&&!wind){gx=5;gy=Y-20;ang=run?-25:-75}
  if(strike||wind||mode==='skill_a'){
   ang=wind?-11:mode==='attack2'?-21+R(u*36):4;
   gx=wind?-7:gx-3;gy=Y-23+R(swing*2);
  }
  if(a.tool==='cane'){ang=-82;gx=11;gy=Y-18}
  if(a.tool==='flag'){gx=8;gy=Y-23;ang=-88+R(swing*3)}
  secondary=[gx+cos(ang*D)*11,gy+sin(ang*D)*11];
 }
 if(['cleaver','hammer','maul','axe','twaxe'].includes(a.tool)){
  if(mode==='idle'){ang=-118+R(swing*2);gx=-4;gy=-28+Y}
  if(run){gx=-5;gy=-27+Y;ang=-146+R(beat*6)}
  if(a.tool==='twaxe')secondary=[bx+10,by+5]
 }
 if(bow){
  const draw=wind||strike||cast;
  if(draw){ang=mode==='skill_b'?-44:mode==='attack2'?-16:mode==='attack3'?9:0;gx=bx+14+R(beat);gy=by-1+R(15*sin(ang*D));secondary=[bx+((!wind&&u>=.4)?-4:3),by-1]}else{ang=run?21:17;gx=bx+9;gy=by+7;secondary=[bx-4,by+9]}
 }
 if(a.id==='mother'){ang=0;gx=9;gy=Y-20;secondary=[12,Y-21]}
 if(a.tool==='pipa'){ang=-66+R(swing*7);gx=6;gy=Y-18;secondary=[10,Y-30]}
 if(['fire','seal','sprig','fan'].includes(a.tool)){if(!strike&&!cast&&!wind){ang=25;gx=10;gy=-23}}
 if(a.mount){Y-=16;by-=16;sy-=16;gy-=16;secondary[1]-=16;near=[3,-8];back=[-3,-10]}
 return {mode,n,u,swing,beat,run,dodge,wind,strike,cast,hit,dead,bow,hx,Y,lean,gx,gy,ang,spread,back,near,bx,by,sx,sy,secondary,relax}
}
function leg(a,f,foot,side){
 const {hx,Y,run}=f, [x,y]=foot, t=a.kind==='armor'?a.c:pal.dusk,u=side?2:1, wide=a.bulky?1:0;
 let kneeX=R((hx+side*5+x)*.56)+2, kneeY=R((-16+Y+y)*.52)-1;
 if(run&&y<-3){kneeX+=4;kneeY-=1}if(f.dead)kneeX+=4;
 if(f.dodge&&f.n>0&&f.n<5){kneeX+=4;kneeY-=3}
 const knee=side?f.leadKnee:f.trailKnee;
 if(knee)[kneeX,kneeY]=knee;
 const h=hx+(side?3:-3),hy=Y-16;
 cut(K,8+wide,h,hy,kneeX,kneeY);cut(t[0],6+wide,h,hy,kneeX,kneeY);
 cut(t[u],4+wide,h-1,hy,kneeX-1,kneeY-1);L(t[u+1],h-2,hy,kneeX-2,kneeY-3);
 cut(K,6+wide,kneeX,kneeY,x,y-3);
 cut(side?LEATH:KI,4+wide,kneeX,kneeY,x,y-3);
 L(BR,x-1,y-3,kneeX-2,kneeY);cut(side?CLOTH:H2,2,kneeX-2,kneeY+1,kneeX+2,kneeY);p(side?COTTON:H3,kneeX-1,kneeY);
 if(a.kind==='armor'){B(a.c[1],kneeX-2,kneeY-2,5,4);L(a.c[3],kneeX-2,kneeY-2,kneeX+2,kneeY-2);p(GOLD,kneeX,kneeY-1)}
 if(a.id==='poqi'&&!side){B(WOOD,x-2,y-9,4,8);L(GOLD,x-2,y-8,x+1,y-8)}
 P(K,x-3,y-3,x+2,y-4,x+6,y-1,x+6,y,x-3,y);L(side?H2:H1,x-2,y-2,x+2,y-2,x+4,y-1);L(side?CLOTH:BR,x-2,y-1,x+1,y-1);
}
function backcloth(a,f){
 const {c,r,h}=a,{bx:x,by:y,run,wind,strike,dodge,hx,Y}=f, sway=R(f.beat*2)+(f.tailDrift||0), flow=run||dodge||strike||f.air;
 const dy=flow?-7:0,ex=f.grounded?-9:f.hit&&f.air?-15:flow?-29:-18;
 if(a.cape||a.kind==='robe'||a.kind==='wanderer'){
  const u=a.cape?r:c;const end=a.kind==='robe'?6:10;
  P(K,x-2,y-2,x+3,y,x-4,-11+Y,x-9,-end+Y,x+ex+2,-end+dy+sway,x+ex-4,-end+dy-2,x-15,y+6);
  P(u[0],x-3,y-2,x+1,y+2,x-6,-12+Y,x-10,-end+Y-1,x+ex+2,-end+dy+sway-1,x+ex-2,-end+dy-3,x-13,y+5);
  P(u[1],x-6,y,x-3,y-1,x-13,-end+Y-4,x+ex+2,-end+dy+sway-2,x+ex-1,-end+dy-4);
  P(u[2],x-7,y,x-5,y,x-12,y+7,x+ex+1,-end+dy-4);
  L(u[3],x-8,y+1,x-12,y+5,x+ex+1,-end+dy-5);
  if(a.boss)L(GOLD,x+ex+1,-end+dy-3,x+ex+7,-end+dy+sway-2,x-10,-end+Y-2)
 }
 if(a.quiver){
  for(let i=0;i<3;i++){let X=x-15+i*3,Y=y-11+i%2*2;L(LEATH,X,Y,x-3,y+10);cut(COTTON,2,X-2,Y-3,X,Y);p(RED,X-2,Y-3)}
  cut(K,8,x-10,y-4,x-5,y+10);cut(LEATH,6,x-10,y-4,x-5,y+9);cut(WOOD,2,x-13,y-4,x-9,y-6);L(COTTON,x-12,y-3,x-8,y-4)
 }
 if(a.scroll||a.gear){
  if(a.gear){E(K,x-8,y+4,8);E(BR,x-8,y+4,7);E(GOLD,x-8,y+4,5);E(KI,x-8,y+4,3);
   for(let i=0;i<8;i++){const q=i*PI/4+f.u*PI/4;cut(WOOD,2,x-8+5*cos(q),y+4+5*sin(q),x-8+8*cos(q),y+4+8*sin(q))}p(PALE,x-8,y+4)}
  else{cut(K,6,x-10,y-5,x-5,y+10);cut(COTTON,4,x-10,y-5,x-5,y+10);L(BR,x-11,y-2,x-8,y-3);L(BR,x-9,y+6,x-6,y+5)}
 }
 if(a.bag){B(K,x-12,y,9,14);B(BR,x-11,y+1,7,12);B(WOOD,x-11,y+1,7,4);L(GOLD,x-10,y+1,x-6,y+1);p(ICE,x-9,y+5)}
 if(a.tail){
  const w=a.tail===3?7:4, yo=y-16, xo=x-4, ext=a.tail===1?15:21, r0=flow?-2:7;
  P(h[0],xo,yo-2,xo-5,yo-3,xo-9,yo+3,xo-ext,yo+6+r0+sway,xo-ext+7,yo+6+r0+sway,xo-ext+2,yo+10+r0+sway,xo-8,yo+7+w,xo-7,yo+4+w,xo-4,yo+5,xo+1,yo+3);
  P(h[1],xo-4,yo-2,xo-8,yo+2,xo-ext+4,yo+6+r0+sway,xo-11,yo+6+w,xo-5,yo+2);
  L(h[2],xo-4,yo-1,xo-10,yo+5,xo-ext+5,yo+6+r0+sway);
  L(r[3],xo-6,yo-1,xo-4,yo+2);p(r[4],xo-6,yo)
 }
 if(a.sash||a.id==='mother'){
  const z=y+1,q=f.grounded?-13:flow?-28:-21,Y=z+(flow?-5:4)+sway;
  P(r[0],x-3,z-3,x-10,z-3,x-16,z-1,x+q-4,Y-3,x+q,Y+1,x+q-3,Y+3,x-12,z+4,x-6,z+2);
  P(r[2],x-4,z-2,x-9,z-2,x-16,z,x+q-2,Y-2,x+q+1,Y+1,x-12,z+2,x-8,z+1);
  L(r[3],x-5,z-2,x-10,z-2,x-16,z,x+q-2,Y-2);p(r[4],x-11,z-2);
  L(r[1],x-8,z,x-13,z+5,x+q+1,Y+7);L(r[2],x-8,z,x-13,z+4,x+q+1,Y+6)
 }
}
function body(a,f){
 const {c,r,s}=a,{hx:x,Y,bx:X,by:y}=f;
 const w=a.bulky?9:a.slim?6:7,ye=Y-15,
 hem=Y-(a.kind==='robe'?6:a.kind==='armor'?9:a.apron?10:11),
 back=x-w-(f.run?7:3),front=x+w+(f.run?-1:1),sw=R(f.beat);
 P(K,x-w+1,ye-4,x+w-2,ye-4,front+2,hem-2,x+4,hem+1,x-1,hem,x-6,hem+1,back-2,hem-1);
 P(c[0],x-w+1,ye-4,x+w-2,ye-4,front+1,hem-2,x+4,hem,x-1,hem-1,x-6,hem,back-1,hem-2);
 P(c[2],x-4,ye-2,x+4,ye-2,x+3,hem-1,x-3,hem-2,back,hem-2);
 P(c[1],x-4,ye,x,ye-2,x-6,hem-1,back,hem-2);
 L(c[3],back,hem-2,x-5,hem-1,x+1,hem-2);
 L(c[2],x+6,ye,x+7,hem-3);L(c[3],x+1,ye,x+1,hem-4);
 if(a.apron){P(r[0],x-4,ye-5,x+5,ye-4,x+6,hem-2,x,hem-1,x-6,hem-3);P(r[2],x-3,ye-4,x+4,ye-4,x+4,hem-3,x,hem-2,x-5,hem-4);L(r[3],x-3,ye-2,x-4,hem-4);p(r[4],x-1,hem-4)}
 if(a.kind==='armor'){
  for(let i=-1;i<2;i++){
   const xx=x+i*6;P(K,xx-2,ye-2,xx+2,ye-2,xx+3,hem-2,xx,hem,xx-3,hem-2);
   B(c[2],xx-2,ye,5,4);L(c[3],xx-2,ye,xx+1,ye);L(c[0],xx-2,ye+2,xx+2,ye+2);p(GOLD,xx,hem-2)
  }
 }
 // Tunic and hand-felled cross collar.
 P(K,X-w,y+1,X-5,y-3,X+4,y-3,X+w,y+1,x+w-1,ye+1,x-w+1,ye+1,x-w,ye-6);
 P(c[0],X-w+1,y+1,X-4,y-2,X+4,y-2,X+w-1,y+1,x+w-2,ye,x-w+2,ye,x-w+1,ye-6);
 P(c[2],X-w+1,y+1,X-4,y-2,X+2,y-2,X+5,y+2,x+2,ye-2,x-5,ye-2);
 P(c[1],X-w+1,y+1,X-w+2,y+4,x+2,ye-5,x-6,ye-3,x-6,ye-8);
 P(c[3],X-w+1,y+1,X-4,y-2,X+2,y+2,X-1,y+4);
 if(a.kind==='butcher'){P(s[1],X-2,y-2,X+5,y-2,X+6,y+1,X+2,y+7,X-2,y+1);L(s[3],X-1,y+1,X+2,y+4,X+4,y+2)}
 L(c[4],X-5,y-2,X-3,y-1,X+2,y+5);cut(c[0],3,X+4,y-1,X+2,y+4,x-4,ye-4);
 cut(a.id==='mother'?r[1]:CLOTH,2,X+4,y-2,X+1,y+4,x-4,ye-4);
 L(COTTON,X+4,y-2,X+1,y+3,x-4,ye-5);
 L(c[3],X-5,y+4,X-3,y+5);L(c[1],x+1,ye-5,x+4,ye-7);
 if(a.bag||a.quiver||a.kind==='butcher'){cut(LEATH,3,X-5,y-2,x+4,ye-4);L(WOOD,X-5,y-2,x+5,ye-4);B(GOLD,X-2,y+2,3,3);p(LEATH,X-1,y+3)}
 if(a.kind==='armor'){
  const u=(a.id==='tugang'||a.id==='lvxiao')?pal.iron:c;
  P(u[0],X-w+1,y+1,X-1,y+4,X+6,y+1,x+5,ye-3,x-5,ye-3);
  for(let j=0;j<3;j++){const aX=R((X*(3-j)+x*(j+1))/4);let yy=y+5+j*2;
   L(u[2],aX-4,yy-1,aX,yy,aX+4,yy-1);L(u[3],aX-4,yy-1,aX-2,yy);p(u[4],aX-4,yy-1);p(u[3],aX+3,yy-1)}
  E(BR,X+1,y+5,2);L(GOLD,X,y+4,X+2,y+4,X+1,y+6);p(PALE,X+1,y+4)
 }
 if(a.sash||a.cape||a.head==='kerchief'||a.head==='fur'){
  const u=a.head==='fur'?pal.oat:r;
  P(u[0],X-7,y-2,X-6,y-5,X+2,y-3,X+6,y-4,X+6,y-1,X+3,y+2,X-4,y);
  P(u[2],X-6,y-3,X-5,y-4,X+2,y-2,X+6,y-3,X+4,y,X,y);
  L(u[3],X-6,y-4,X-1,y-2,X+4,y-2);p(u[4],X-5,y-4);
  if(a.sash){P(u[2],X+3,y-2,X+5,y,X+3,y+4,X+1,y+2);p(u[4],X+3,y)}
 }
 if(a.beads){for(let i=0;i<6;i++){const xx=X-6+2*i,yy=y+1+R(sin(i*PI/5)*4);E(BR,xx,yy,1);p(GOLD,xx,yy-1)}}
 if(a.id==='hero'){L(c[4],x-8,hem-3,x-6,hem-4);p(c[4],x-5,hem-3);L(c[3],x-3,ye-6,x+1,ye-7)}
 if(a.kind==='robe'){L(COTTON,x+4,ye,x+3,hem-3);L(r[2],x+3,ye,x+2,hem-3)}
 B(K,x-w+1,ye-5,w*2-1,5);B(LEATH,x-w+1,ye-4,w*2-1,3);L(WOOD,x-w+1,ye-4,x+w-1,ye-4);
 B(BR,x,ye-4,5,3);B(GOLD,x+1,ye-4,3,3);p(K,x+2,ye-3);p(PALE,x+1,ye-4);
 if(a.id==='hero'||a.id==='mother'){
  cut(K,4,x-4,ye-2,x-6,ye+2);cut(r[2],2,x-4,ye-2,x-6,ye+2);p(PALE,x-5,ye);p(r[4],x-6,ye+2);
  B(COTTON,x-7,ye-4,2,2)
 }
}
function arm(a,f,near){
 const {c,r,s}=a,{bx:x,by:y}=f, [gx,gy]=near?[f.gx,f.gy]:f.secondary, sx=x+(near?-5:5),sy=y+1;
 let kx=R((sx+gx)/2)+(near?-3:2),ky=R((sy+gy)/2)+4;
 if(gy<sy-4){kx-=3;ky-=2}if(gx>sx+13){kx+=2;ky-=2}if(a.id==='mother'){kx=sx;ky=sy+8}
 let w=(a.bulky?9:a.kind==='robe'?8:7),u=near?2:1;
 if(a.kind==='robe'){P(K,sx-2,sy,sx+2,sy,gx+3,gy+3,kx+3,ky+6,kx-4,ky+5);P(c[u],sx-2,sy,sx+2,sy,gx+2,gy+3,kx+3,ky+5,kx-3,ky+4);L(c[u+1],kx-3,ky,kx-2,ky+4,kx+3,ky+5)}
 const cloth=a.bare?s:c;
 cut(K,w,sx,sy,kx,ky);
 cut(cloth[u-1],w-2,sx,sy,kx,ky);
 cut(cloth[u],w-3,sx-1,sy-1,kx-1,ky-1);
 cut(cloth[u+1],2,sx-2,sy-1,kx-2,ky-1);
 L(cloth[u+2],sx-2,sy-2,sx,sy-2);
 if(!a.bare)L(cloth[u-1],kx-2,ky-3,kx+2,ky-4);
 cut(K,w-1,kx,ky,gx,gy);
 let wrist=a.kind==='robe'?r:a.kind==='armor'?pal.iron:pal.oat;
 cut(wrist[u-1],w-3,kx,ky,gx,gy);cut(wrist[u],2,kx,ky-1,gx-1,gy-1);
 L(wrist[u+1],kx-1,ky-1,gx-1,gy-2);p(wrist[u+2],kx,ky-2);
 if(a.kind==='armor'||a.gear||a.id==='hero'){
  const u=a.id==='hero'?pal.sable:a.gear?pal.oat:c;
  P(K,sx-5,sy+1,sx-4,sy-3,sx-1,sy-5,sx+3,sy-3,sx+3,sy+1,sx-3,sy+3);
  P(u[1],sx-4,sy+1,sx-3,sy-3,sx-1,sy-4,sx+2,sy-2,sx+2,sy+1,sx-3,sy+2);
  L(u[3],sx-4,sy,sx-3,sy-3,sx-1,sy-4,sx+1,sy-3);L(u[2],sx-3,sy,sx+1,sy-2);
  L(a.boss?GOLD:u[3],sx-3,sy+1,sx+2,sy);p(PALE,sx-2,sy-2);
 }
}
function fist(a,x,y){
 const s=a.s;E(K,x,y,3,2);B(s[1],x-2,y-1,5,3);B(s[3],x-2,y-1,4,2);L(s[4],x-2,y-1,x,y-1);p(s[0],x+1,y)
}
function shield(a,x,y){
 const u=a.c;P(K,x-6,y-11,x+1,y-13,x+6,y-10,x+7,y+5,x+2,y+11,x-5,y+7);
 P(u[1],x-5,y-10,x+1,y-12,x+5,y-10,x+6,y+5,x+2,y+10,x-4,y+6);
 P(u[2],x-4,y-9,x,y-11,x+1,y+7,x-3,y+5);
 L(u[3],x-5,y-9,x,y-12,x+5,y-10);L(a.boss?GOLD:COTTON,x-4,y-9,x-3,y+5,x+2,y+9,x+5,y+5);
 E(K,x+1,y-1,4,5);E(BR,x+1,y-1,3,4);P(GOLD,x+1,y-5,x+3,y-1,x+1,y+2,x-1,y-1);p(PALE,x,y-2);p(KI,x+1,y-1);
 for(const i of [-7,4]){p(ICE,x+3,y+i);p(GOLD,x-2,y+i)}
}
function handle(lo,hi){cut(K,4,lo,0,hi,0);cut(LEATH,2,lo,0,hi,0);L(WOOD,lo,-1,hi,-1);B(GOLD,lo,-1,2,3);p(PALE,lo,-1)}
function weapon(a,f,other=false){
 const {r,c}=a,tool=other?(a.tool==='twaxe'?'axe':'twin'):a.tool;
 const [x,y]=other?f.secondary:[f.gx,f.gy],angle=other?(f.offAngle??(f.strike?24:-51)):f.ang;
 if(tool==='none')return;
 at(x,y,()=>{
 switch(tool){
  case 'blade':case 'hook':case 'jian':case 'twin':case 'cleaver':{
   handle(-6,4);const e=tool==='twin'?16:tool==='cleaver'?20:tool==='jian'?31:tool==='hook'?25:23;
   if(tool==='cleaver'){P(K,5,-4,e,-6,e+3,3,e-1,7,6,6);P(COLD,6,-3,e-1,-5,e+2,3,e-1,6,6,5);P(STEEL,6,0,e,-1,e+1,3,e-1,5,6,4);L(ICE,6,5,e-1,6,e+2,3);p(K,e-3,-2);L(WHITE,e-6,2,e-2,-1)}
   else if(tool==='jian'){P(K,4,-3,e-3,-2,e+1,0,e-3,2,4,3);P(STEEL,4,-2,e-3,-1,e,0,e-4,1,4,2);L(ICE,5,-1,e-4,-1,e,0);L(COLD,5,1,e-4,1);p(PALE,e-5,0)}
   else if(tool==='hook'){P(K,5,-2,e-6,-4,e-4,-10,e,-7,e,-1,e-6,3,5,2);P(COLD,6,-1,e-5,-3,e-4,-9,e-1,-6,e-1,-2,e-6,2,6,1);L(ICE,6,1,e-6,2,e-1,-2,e-1,-6,e-4,-9);L(STEEL,7,0,e-6,0,e-3,-3)}
   else{P(K,4,-2,e-7,-3,e,-6,e-1,-1,e-5,2,5,3);P(COLD,5,-1,e-7,-2,e-1,-5,e-2,-1,e-5,1,5,2);P(STEEL,5,0,e-7,-1,e-2,-3,e-4,0,e-7,1,5,2);L(ICE,6,2,e-5,1,e-2,-1,e-1,-4);L(WHITE,e-9,0,e-6,-2)}
   cut(K,3,4,-3,4,3);L(GOLD,4,-3,4,3);p(PALE,4,-3);if(tool==='jian'){L(RED,-5,1,-7,6,-9,7);p(GOLD,-6,3)}
  }break;
  case 'staff':case 'spear':case 'flag':case 'cane':{
   const end=tool==='flag'?39:tool==='cane'?18:tool==='staff'?29:38;
   handle(tool==='cane'?-16:-18,end);
   if(tool==='spear'){
    P(K,end-2,-2,end+3,-4,end+15,0,end+3,4,end-2,2);
    P(STEEL,end-1,-1,end+3,-3,end+13,0,end+3,3,end-1,1);L(ICE,end,-1,end+3,-3,end+13,0);L(COLD,end,1,end+10,0);
    cut(GOLD,2,end-3,-2,end-3,2);P(RED,end-3,-2,end-10,-4,end-8,-2,end-15,-1,end-6,1,end-11,4,end-2,2);L(pal.ember[3],end-5,-1,end-12,-2);p(PALE,end-3,-2)
   }else if(tool==='staff'){
    E(K,end,0,6);E(GOLD,end,0,5);E(c[0],end,0,4);P(PALE,end-4,0,end,-3,end+4,0,end,3);B(RED,end-1,-1,3,3);L(r[2],end-4,-2,end-12,-5,end-16,-5);p(ICE,end,-1);
   }else if(tool==='flag'){
    P(K,end-1,1,end-2,-20,end-4,-27,end-9,-21,end-18,-23,end-17,1);P(c[2],end-2,1,end-3,-20,end-4,-25,end-9,-20,end-17,-22,end-16,1);
    L(GOLD,end-3,-2,end-4,-19,end-7,-19);L(GOLD,end-16,-2,end-15,-19);P(K,end-4,-10,end-9,-5,end-14,-10,end-9,-15);L(PALE,end-6,-10,end-9,-8,end-12,-10,end-9,-12,end-6,-10);
    E(GOLD,end+1,0,2)
   }else{cut(LEATH,3,end-2,0,end+3,0,end+6,-4);p(COTTON,end+4,-2)}
  }break;
  case 'hammer':case 'axe':case 'twaxe':case 'maul':{
   const e=tool==='hammer'?13:tool==='twaxe'?15:tool==='axe'?20:19;
   handle(-8,e+3);
   if(tool==='axe'||tool==='twaxe'){
    P(K,e-5,-2,e-8,-8,e-4,-11,e+3,-12,e+9,-9,e+4,-5,e+3,3,e+8,7,e+6,10,e,11,e-7,9,e-9,6,e-3,4);
    P(COLD,e-4,-2,e-6,-8,e-4,-10,e+3,-11,e+7,-9,e+3,-5,e+2,3,e+7,7,e+5,9,e,10,e-6,8,e-7,6,e-2,4);
    P(STEEL,e-6,-8,e-4,-10,e+3,-11,e+7,-9,e+4,-7,e-2,-6);L(ICE,e-6,-8,e-4,-10,e+3,-11,e+7,-9);
    P(STEEL,e-7,6,e,7,e+5,6,e+7,7,e+5,9,e,10,e-6,8);L(ICE,e-7,6,e-6,8,e,10,e+5,9,e+7,7);
    E(K,e,0,4);E(BR,e,0,3);E(GOLD,e,0,2);p(WHITE,e-1,-1);
   }else{
    B(K,e-5,-9,12,19);B(COLD,e-4,-8,10,17);B(pal.iron[1],e-4,-5,10,12);B(STEEL,e-4,-7,10,2);L(ICE,e-4,-8,e+4,-8);L(STEEL,e-4,6,e+5,6);B(BR,e-2,-4,5,9);B(GOLD,e-1,-4,3,9);B(K,e-1,-1,3,3);p(PALE,e,0)
   }
  }break;
  case 'bow':{
   let pull=f.pull??(f.wind||f.strike&&f.u<.4||f.cast&&f.u<.6);
   const string=pull?-15:-4;
   L(COTTON,-4,-17,string,0,-4,17);
   cut(K,4,-4,-17,1,-12,4,-6,3,0,4,6,1,12,-4,17);
   cut(BR,2,-4,-17,1,-12,4,-6,3,0,4,6,1,12,-4,17);
   L(GOLD,-4,-17,1,-12,4,-6,3,0,4,6,1,12,-4,17);p(PALE,-4,-17);p(PALE,-4,17);B(WOOD,0,-4,4,8);
   if(pull){L(COTTON,string-2,0,17,0);P(ICE,16,-2,22,0,16,2);cut(RED,2,string-3,-2,string+2,0,string-3,2)}
  }break;
  case 'crossbow':{handle(-10,11);B(BR,-5,-2,11,4);cut(K,3,5,-10,9,-5,10,0,9,5,5,10);L(GOLD,5,-10,9,-5,10,0,9,5,5,10);L(COTTON,5,-10,-6,0,5,10);L(STEEL,-8,-2,14,-2);p(ICE,15,-2)}break;
  case 'fire':E(K,4,-1,5);E(BR,4,-1,4);P(RED,4,-4,4,-11,8,-8,10,-12,12,-6,9,-4);P(GOLD,6,-4,7,-8,9,-6,10,-8,10,-5);p(WHITE,8,-5);break;
  case 'seal':B(K,1,-5,9,10);B(BR,2,-4,7,8);B(GOLD,3,-3,5,6);B(RED,4,-2,3,4);L(PALE,3,-3,7,-3);break;
  case 'basket':cut(BR,2,-4,4,-3,-3,0,-5,4,-4,6,3);P(LEATH,-6,1,7,1,5,7,-4,7);B(WOOD,-5,2,12,3);L(GOLD,-5,2,6,2);L(COTTON,-3,5,4,5);p(WHITE,-4,2);break;
  case 'pipa':E(K,1,0,10,6);E(BR,1,0,9,5);E(GOLD,0,0,7,4);E(BR,0,0,3);cut(LEATH,4,6,0,22,0);L(COTTON,-5,-1,23,-1);L(COTTON,-5,1,22,1);B(WOOD,20,-3,3,6);p(PALE,22,-3);break;
  case 'fan':P(K,1,0,9,-10,14,-6,15,0,14,8,9,11);P(COTTON,2,0,9,-9,13,-6,14,0,13,7,9,10);for(let j=-8;j<=8;j+=4)L(CLOTH,2,0,13-abs(j)/2,j);L(WHITE,9,-9,12,-6,14,0);p(RED,9,-1);break;
  case 'sprig':cut(pal.pine[1],2,0,0,13,-2);for(let i=2;i<12;i+=4){P(pal.green[2],i,-1,i+1,-6,i+4,-3);P(pal.green[3],i,-1,i+4,3,i+1,3)}E(PALE,13,-2,3);p(RED,13,-2);break
 }
 },angle)
}
function figure(a,f){
 const {sx,sy,gx,gy,hit,strike,wind,secondary:[fx,fy]}=f;
 const bent=f.mode==='broken';
 if(a.mount)horse(a,f);
 backcloth(a,f);
 leg(a,f,f.back,false);leg(a,f,f.near,true);
 arm(a,f,false);if(a.tool==='twin'||a.tool==='twaxe')weapon(a,f,true);
 fist(a,fx,fy);
 if(a.shield)shield(a,fx+1,fy);
 body(a,f);
 at(sx,sy,()=>head(a,f,f.swing),f.pitch??(hit&&!bent?-12:bent?23:wind?-7:strike?9:f.run?5:a.id==='mother'?7:0));
 if(a.tool==='bow'&&!f.air&&(f.strike||f.wind||f.cast))cut(a.c[2],4,f.bx-4,f.by,fx,fy);
 arm(a,f,true);weapon(a,f);fist(a,gx,gy);
}
function draw(a,mode,n){
 begin(302,276,150,180);
 const f=state(a,mode,n);
 const moving=(f.dodge&&n>=1&&n<=4)||(f.dead&&n>=2);
 if(a.kind==='wolf')wolf(a,f);else if(['cart','trap'].includes(a.kind))cart(a,f);
 else if(moving){
   const ang=f.dodge?[0,46,139,222,310,0][n]:[0,0,-55,-83][n];
   at(0,f.dodge?-23:-13,()=>at(0,16,()=>figure(a,f)),ang,a.sz)
 }else at(0,0,()=>figure(a,f),0,a.sz);
 halo();
 const frame=trim(150,180); if(frame.dy+frame.h>2)frame.dy=min(frame.dy,2-frame.h); return frame
}
function sheet(items,cols,ww,hh,scale,file,bg=[0x947057ff,0xab8561ff]){
 const dst=surface(ww*scale*cols,ceil(items.length/cols)*hh*scale);
 for(let j=0;j<items.length;j++){
  let x=j%cols*ww*scale,y=F(j/cols)*hh*scale,t=items[j];
  for(let i=0;i<hh*scale;i++)dst.p.fill(bg[(F(j/cols)+j%cols)%2],(y+i)*dst.w+x,(y+i)*dst.w+x+ww*scale);
  paste(dst,t,x+R(ww*scale/2)+t.dx*scale,y+(hh-7+t.dy)*scale,scale)
 }png(dst,file)
}
function inspect(){
 const sample=['hero','mother','1','2','3','4','5','6','7','8','9','10','11','12','bandit','archer','poqi','xiongba','tugang','qian','hanbao','lvxiao','xiangmeng','cuixuan','liang','final','spear','captain','duelist','assassin'];
 sheet(sample.map(id=>draw(cast[id],'idle',1)),6,114,98,3,'/tmp/buyi-dramatis.png');
 const demo=[];for(const action of ['idle','run','attack1','attack2','attack3','dodge','heavy','skill_a','skill_b','combo','down'])for(let n=0;n<8;n++)demo.push(draw(cast.hero,action,min(n,frames[action]-1)));sheet(demo,8,102,83,2,'/tmp/buyi-pose.png');
}
if(process.argv.includes('--inspect'))inspect();
function wolf(a,f){
 const {n,beat,run,dead,wind,strike,hit,swing}=f,u=pal.ash;
 let xp=strike?8:wind?-4:0,yp=dead?11:run?R(abs(beat)*-4):wind?5:hit?4:R(beat);
 for(let i=0;i<4;i++){
  let x=i<2?-10:9,z=i%2?-1:1,y=-13+yp+z;
  let xx=x+(run?R(swing*9*z):z*3)+(i<2?-1:1)*(wind?4:1),yy=run?-R(max(0,beat*z)*6):0;
  if(strike&&i>=2){xx+=10;yy-=7}
  const kx=R((x+xx)/2)+(i<2?-3:3),ky=R((y+yy)/2);
  cut(K,5,x,y,kx,ky,xx,yy-1);cut(u[i%2?2:1],3,x,y,kx,ky,xx,yy-1);
  L(u[3],x-1,y,kx-1,ky);L(CLOTH,xx,yy-1,xx+3,yy-1)
 }
 at(0,yp,()=>{
  const sway=R(f.swing*3),color2=pal.white;
  P(u[0],-10,-17,-21,-14,-30,-16+sway,-27,-10+sway,-20,-9+sway,-11,-11);
  P(u[2],-10,-17,-21,-13,-28,-15+sway,-25,-12+sway,-20,-11+sway,-12,-12);L(u[3],-23,-13+sway,-29,-16+sway,-27,-12+sway);
  P(u[0],-14,-9,-15,-16,-11,-20,1,-20,11,-24,16,-23,16,-16,10,-8,3,-9,-6,-11);
  P(u[2],-14,-13,-11,-19,2,-19,10,-22,12,-16,7,-13,1,-12,-6,-14);
  P(u[3],-13,-17,-10,-19,-1,-19,-5,-17,-9,-18);
  P(u[1],1,-18,2,-23,6,-23,4,-26,12,-25,13,-28,17,-25,15,-19,10,-14,4,-11,6,-17);
  L(u[3],2,-22,7,-23,6,-26,12,-25,13,-27);L(u[2],4,-19,10,-22,9,-20);
  at(13+xp*.65,-22+(strike?2:0),()=>{
   P(u[0],-5,4,-6,-3,-7,-11,0,-6,5,-10,6,-4,7,1,13,3,12,6,7,7,4,10,0,10,-3,6,-7,8);
   P(u[2],-4,3,-5,-4,-6,-9,-2,-6,4,-4,6,2,12,4,9,5,3,4,-2,8);
   L(u[4],-5,-9,-3,-6,-1,-6,4,-4,5,-2);
   P(color2[3],-3,3,-1,5,3,2,11,4,5,5,1,8,-2,7);
   L(K,-1,-1,5,1);L(GOLD,2,1,4,1);p(RED,3,1);L(K,11,3,13,3,12,5);
   if(strike||wind){P(K,3,5,10,5,7,8,3,7);p(ICE,8,6);p(ICE,4,5);p(RED,5,7)}else L(K,4,5,9,5);
  },dead?18:0);
 })
}
function wheel(x,y,t,r=7){E(K,x,y,r);E(BR,x,y,r-1);E(KI,x,y,r-2);for(let i=0;i<3;i++)at(x,y,()=>L(WOOD,-r+2,0,r-2,0),t+i*60);E(K,x,y,3);E(GOLD,x,y,2);p(PALE,x-1,y-1);L(CLOTH,x-r+2,y-3,x-3,y-r+2,x,y-r+1)}
function cart(a,f){
 const {run,wind,dead,hit,strike,n,u,beat}=f;
 if(a.kind==='trap'){
  B(K,-20,-7,41,7);B(COLD,-19,-6,39,4);B(STEEL,-17,-6,35,2);
  for(let x=-15;x<18;x+=6){let h=dead?0:strike?R(6+17*abs(sin(u*PI))):wind?n*2+4:R(2+abs(beat)*2);P(K,x-3,-6,x,-8-h,x+3,-6);P(STEEL,x-2,-6,x,-7-h,x+1,-6);L(ICE,x-1,-6,x,-7-h);B(wind?RED:BR,x-1,-4,3,3);p(wind?PALE:WOOD,x,-3)}
  return
 }
 const dy=f.run?R(beat):0;
 at(0,dy,()=>{
  if(a.id==='supply'){
   for(const [x,y] of [[-13,-27],[1,-29],[-7,-36]]){
    E(BR,x,y,8,8);E(pal.oat[1],x,y,7,7);E(pal.oat[2],x-1,y-2,6,5);L(COTTON,x-6,y-1,x-4,y-5,x+1,y-6);L(LEATH,x-2,y-5,x-1,y+4)
   }
   P(pal.jade[0],-22,-29,-7,-31,5,-26,10,-18,-12,-18);P(pal.jade[2],-20,-29,-8,-30,5,-25,4,-21,-15,-21);L(pal.jade[3],-18,-27,-8,-29,3,-25);
   L(COTTON,-10,-32,-7,-16);B(BR,-21,-19,39,4)
  }else if(!dead){
   let recoil=strike?R((1-u)*6):0;
   P(K,-8,-14,-2,-28,6,-28,12,-14);P(BR,-6,-15,-1,-27,5,-27,10,-15);L(WOOD,-5,-17,0,-26,4,-26);
   at(3-recoil,-25,()=>{
    cut(K,6,-22,0,22,0);cut(BR,4,-22,0,22,0);L(WOOD,-21,-1,22,-1);B(LEATH,12,-4,4,9);cut(K,4,5,-12,13,-6,15,0,14,7,8,12);cut(COLD,2,5,-12,13,-6,15,0,14,7,8,12);L(STEEL,4,-12,12,-6,14,-1);
    let tx=wind?-5-n*3:strike?12:-6;L(COTTON,5,-12,tx,0,8,12);if(!strike){L(PALE,tx,-2,23,-2);P(ICE,21,-4,29,-2,21,0)}
   },-8+(wind?R(beat*3):0));
  }
  B(K,-24,-17,49,10);B(LEATH,-23,-16,47,8);B(WOOD,-23,-16,47,3);L(GOLD,-21,-16,22,-16);
  for(let x=-20;x<23;x+=7){B(KI,x,-16,3,8);p(STEEL,x+1,-14)}
  B(a.r[2],-6,-16,12,8);L(a.r[4],-5,-16,5,-16);B(PALE,-1,-14,3,3);
 });
 for(let x of [-15,15])wheel(x,-7,(run?u*180:0),7)
}
function horse(a,f){
 const u=pal[a.horse||'sable'],running=f.run||f.strike;
 for(let i=0;i<4;i++){
  let side=i%2?1:-1,x=(i<2?-14:14)+side*3,h=(running?f.swing*10:1)*side,y=running?-4*max(0,f.beat*side):0;let knee=x+h*.6+(i<2?-3:3);
  cut(K,6,x,-20,knee,-11,x+h,y-3);cut(u[i%2?2:1],4,x,-20,knee,-11,x+h,y-3);L(u[3],x-2,-18,knee-1,-11,x+h-1,y-4);B(K,R(x+h)-2,R(y)-3,6,4);L(CLOTH,x+h-1,y-2,x+h+2,y-2)
 }
 const t=running?R(f.beat*2):0;
 at(0,t,()=>{
  P(K,-17,-31,-24,-32,-30,-28,-35,-26,-36,-21,-39,-16,-33,-18,-29,-22,-25,-21,-22,-27,-16,-28);
  L(u[2],-19,-30,-24,-31,-29,-27,-34,-24,-35,-21);
  P(u[0],-22,-25,-20,-31,-13,-33,8,-30,16,-35,20,-44,28,-40,21,-24,17,-15,9,-12,-14,-14,-21,-20);
  P(u[2],-21,-23,-19,-30,-13,-32,9,-29,17,-27,16,-20,6,-16,-7,-17,-14,-20);
  P(u[3],-20,-26,-19,-30,-13,-32,-8,-31,-14,-29,-17,-24);
  P(K,12,-23,7,-31,12,-40,12,-44,19,-45,20,-52,25,-46,31,-49,31,-42,39,-35,38,-30,34,-28,27,-30,23,-34,22,-25,18,-20);
  P(u[2],13,-24,12,-34,17,-42,19,-44,21,-50,24,-45,29,-46,30,-41,38,-35,37,-31,34,-30,26,-33,22,-37,20,-27,18,-23);
  L(u[3],16,-27,19,-39,22,-43,26,-43,32,-38);E(K,29,-39,2,1);p(PALE,30,-39);p(K,36,-33);
  L(BR,22,-45,29,-34,37,-36);L(GOLD,22,-44,29,-33,36,-35);
  L(WOOD,34,-31,16,-26,3,-29);P(a.r[0],-12,-32,7,-33,9,-21,2,-17,-12,-21);
  P(a.r[2],-11,-31,7,-32,8,-22,2,-18,-11,-22);L(GOLD,-11,-23,2,-19,7,-22);
 })
}
for(const w of ['spear','heavy','bow'])cast['hero_'+w]={...cast.hero,id:'hero_'+w,tool:w==='heavy'?'axe':w,quiver:w==='bow'};
const arcade=require('./arcade.cjs')({cast,begin,at,state,figure,wolf,trim,halo,draw,sheet});
if(process.argv.includes('--arcade-proof'))arcade.proof();
function compile(withPortrait=false){
 const idx={},pages=[],totals={frames:0,unique:0,portraits:0,pixels:0},signature=new Map(),sheets=[];
 let page,x,y,depth;
 function newPage(){page={dest:surface(1024,1024),tag:'cast_'+String(pages.length).padStart(2,'0'),height:0};pages.push(page);x=1;y=1;depth=0}
 function commit(tile){
  const {w,h,dx,dy}=tile;
  const hash=w+':'+h+':'+Buffer.from(tile.p.buffer).toString('base64');
  if(signature.has(hash))return [...signature.get(hash),dx,dy];
  if(!page)newPage();if(x+w+1>page.dest.w){x=1;y+=depth+2;depth=0}if(y+h+1>page.dest.h)newPage();
  const data=[page.tag,x,y,w,h];
  paste(page.dest,tile,x,y);signature.set(hash,data);x+=w+2;depth=max(depth,h);page.height=max(page.height,y+h+1);totals.unique++;totals.pixels+=w*h;
  return [...data,dx,dy]
 }
 let gathered=[];
 for(const a of Object.values(cast)){
  const meta=idx[a.id]={name:a.name,shade:a.mount||a.kind==='cart'?24:R((a.bulky?17:14)*a.sz)};
  for(const [mode,count] of Object.entries(frames)){
   let include=a.id.startsWith('hero')||['idle','run','hit','down'].includes(mode)||['attack1','attack2','wind','broken'].includes(mode)&&a.kind!=='robe'||a.boss||/^[0-9]+$/.test(a.id)||['healer','monk'].includes(a.id);
   if(['supply','cart','trap','wolf'].includes(a.id))include=['idle','run','hit','down','attack1','wind','broken'].includes(mode);
   if(!include)continue;
   meta[mode]=[];for(let n=0;n<count;n++){const tile=draw(a,mode,n);totals.frames++;gathered.push({tile,out:meta[mode],n})}
  }
  meta.dead=meta.down;meta.attack2??=meta.attack1||meta.idle;meta.attack3??=meta.attack1||meta.idle;
 }
 gathered.sort((a,b)=>b.tile.h-a.tile.h);for(const i of gathered)i.out[i.n]=commit(i.tile);
 if(withPortrait){
  page=null;
  for(const a of Object.values(cast)){
   if(['trap','cart','supply','wolf'].includes(a.id)||a.id.startsWith('hero_'))continue;
   idx[a.id].portraits=[];for(let i=0;i<3;i++){let t=portrait(a,i);idx[a.id].portraits.push(commit(t));totals.portraits++}
  }
 }
 // Keep the base combat and portrait pages byte-for-byte stable. New pages are
 // grouped by family (Chen Ye / human foes / bosses), limiting cold texture reads.
 const oldCount=totals.frames;
 for(const group of arcade.groups){
  page=null;
  const extra=[];
  for(const key of group){
   for(const [mode,sequence] of Object.entries(arcade.actions(cast[key]))){
    const out=idx[key][mode]=[];
    for(let n=0;n<sequence.length;n++){
     const tile=sequence[n];
     totals.frames++;extra.push({tile,out,n});
    }
   }
  }
  extra.sort((a,b)=>b.tile.h-a.tile.h);for(const i of extra)i.out[i.n]=commit(i.tile);
 }
 console.log('arcade combat frames',totals.frames-oldCount);
 for(const p of pages){p.dest.h=p.height;png(p.dest,path.join(__dirname,p.tag+'.png'))}
 fs.writeFileSync(path.join(__dirname,'atlas.json'),JSON.stringify(idx)+'\n');
 console.log('compiled',totals,'pages',pages.length,'actors',Object.keys(idx).length)
}
if(process.argv.includes('--actors'))compile(false);
// Portraits are independent character paintings, not battle sprite crops.
// Staged in a 128 × 96 ink grid, presented 4x for a 512 × 384 master.
function shoulder(a,m){
 const {c,r,h,s}=a,bulk=a.bulky?6:a.slim?-2:0,w=43+bulk;
 if(a.tail||a.female||a.head==='broken'){
  P(K,-13,-19,-25,-26,-37,-16,-45,-4,-48,5,-58,22,-50,18,-53,27,-46,27,-53,39,-33,31,-11,24,12,14);
  P(h[1],-19,-21,-24,-23,-35,-15,-43,-4,-47,8,-56,19,-42,13,-31,4,-23,0,-30,12,-44,27,-26,17,-18,3);
  P(h[2],-24,-19,-33,-13,-38,-2,-32,-6,-29,-12,-20,-16);
  L(h[3],-41,-4,-34,-14,-28,-18);L(h[2],-49,12,-43,6,-41,3,-35,1);
  L(h[2],-43,22,-32,11,-27,5);
 }
 if(a.sash||a.id==='mother'||a.id==='2'||a.cape){
  const u=a.id==='mother'?pal.red:r;
  P(u[0],-11,15,-28,7,-41,8,-59,2,-54,9,-44,15,-51,16,-44,20,-29,20,-20,27);
  P(u[2],-18,16,-28,11,-42,10,-56,5,-48,12,-40,15,-32,15,-28,18);
  L(u[3],-56,5,-42,10,-29,10,-21,14);L(u[4],-54,6,-49,8);
 }
 // Soft shoulder line and wrap.
 P(K,-21,16,-12,12,9,10,24,17,33,20,w,27,w+5,43,w+8,55,-w-11,55,-w-6,37,-w-4,30,-36,24);
 P(c[0],-20,17,-12,13,9,11,24,19,33,21,w-1,28,w+4,41,w+7,54,-w-10,54,-w-5,37,-w-3,31,-35,25);
 P(c[2],-17,16,-7,14,6,15,18,17,29,22,37,26,33,35,33,47,26,54,-22,54,-30,39,-36,31,-34,25);
 P(c[1],-26,22,-9,30,0,40,20,52,26,54,-25,54,-33,41,-39,37,-35,27);
 P(c[3],-24,19,-15,16,-10,19,4,34,-10,29,-26,23,-33,28,-40,29);
 P(c[2],-w-4,35,-w+1,29,-28,26,-22,31,-21,44,-26,54,-w-9,54);
 P(c[3],-w-2,34,-w+2,29,-33,27,-27,28,-36,32,-41,39,-48,44);
 P(c[0],-w-5,46,-36,41,-31,38,-25,45,-35,44,-w-3,49,-w+2,50,-w-4,54,-w-8,54);
 L(c[4],-w-2,35,-w+3,29,-36,28);L(c[3],-w-2,43,-38,38,-30,37);L(c[2],34,24,w-1,30,w+3,43);
 P(c[3],20,18,28,21,34,26,30,33,31,28,21,24);
 P(c[0],25,23,22,37,13,54,-12,54,3,42,14,35);
 P(c[1],31,37,25,44,17,47,14,54,23,51,24,53,30,49);
 // Neck shadow, Chinese right closing on a folded cross collar.
 P(K,-10,5,13,8,12,18,19,22,7,37,-14,19);
 P(s[0],-9,4,12,6,11,18,17,22,6,35,-12,19);
 P(s[1],-8,7,-4,8,6,14,12,19,15,23,7,32,-8,19);
 P(s[2],-7,12,-3,19,6,23,10,23,7,29,-3,22);
 L(s[3],-6,14,-3,19,5,23);
 const trim=a.kind==='armor'?a.r:pal.oat;
 P(K,-19,13,-11,10,-5,19,4,28,12,33,9,41,-2,36,-18,24);
 P(trim[1],-18,14,-12,12,-7,20,3,30,11,34,8,39,-1,35,-17,23);
 P(trim[3],-16,14,-12,12,-7,20,4,31,-6,26,-13,19);
 L(trim[4],-12,12,-8,20,1,28,6,31);L(trim[2],-15,20,-5,30,7,36);
 P(K,13,14,21,18,19,27,9,39,-9,54,-21,54,1,34,9,25);
 P(trim[1],14,15,20,18,18,26,9,38,-9,54,-19,54,2,34,10,25);
 P(trim[3],15,16,19,19,15,27,5,37,-12,50,-6,43,5,31);
 L(trim[4],16,16,12,24,6,31,-16,52);
 L(trim[2],15,30,9,37,-5,49);
 if(a.kind==='armor'||a.gear||a.id==='hero'||a.id==='5'){
  const u=a.id==='hero'?pal.sable:a.gear?pal.ochre:a.c;
  P(K,-30,20,-14,28,-11,39,-18,48,-29,54,-w-11,54,-w-7,31,-39,23);
  P(u[0],-31,21,-16,29,-12,38,-19,47,-30,53,-w-10,53,-w-6,32,-38,24);
  P(u[2],-31,22,-18,29,-16,36,-24,35,-35,37,-w-5,43,-w-4,32,-38,24);
  P(u[3],-35,24,-27,25,-22,29,-30,28,-39,31,-w-3,36,-w-3,32);
  L(u[4],-w-4,33,-38,25,-31,23,-28,24);L(u[1],-w-3,38,-34,32,-25,31,-18,35);
  L(a.boss?GOLD:u[3],-w-5,44,-34,39,-23,37,-16,38);
  P(u[2],-w-6,49,-34,44,-19,42,-25,46,-37,49,-w-8,54);L(u[3],-w-6,49,-34,44,-20,42);
  for(const [x,y] of [[-40,32],[-25,31],[-37,43],[-25,41]]){
   E(K,x,y,2);L(GOLD,x-1,y,x,y-1,x+1,y);p(BR,x,y+1);p(PALE,x-1,y-1)
  }
  if(a.kind==='armor'){
   for(let i=0;i<3;i++){let y=40+i*5;P(K,7,y+2,24,y-5,35,y-7,39,y-2,18,y+6,4,y+7);L(c[2],8,y+4,23,y-2,34,y-5,38,y-2);L(c[3],10,y+4,24,y-1,33,y-4);p(GOLD,24,y);p(GOLD,32,y-3)}
   E(K,12,41,6);E(BR,12,41,5);P(GOLD,12,37,16,41,12,45,8,41);L(PALE,9,41,12,37,14,39);p(K,12,41)
  }
 }
 if(a.quiver||a.apron||a.bag||a.id==='hero'||a.head==='scholar'){
  cut(K,9,-27,23,-12,36,8,54);cut(LEATH,7,-27,23,-12,36,8,54);cut(BR,4,-27,22,-12,35,8,53);
  L(WOOD,-29,23,-14,36,4,53);P(K,-13,31,-5,38,-11,45,-19,38);P(GOLD,-13,32,-6,38,-11,44,-18,38);P(LEATH,-13,34,-8,38,-11,42,-16,38);L(PALE,-16,36,-13,33,-9,36)
 }
 if(a.sash||a.id==='mother'||a.id==='2'||a.cape){
  const u=a.r;
  P(K,-27,17,-18,10,-8,15,3,20,13,21,22,15,24,23,16,31,1,34,-16,29,-26,24);
  P(u[0],-26,18,-18,11,-9,16,3,21,13,22,21,17,23,22,15,30,1,33,-16,28,-25,23);
  P(u[2],-25,18,-18,12,-11,17,1,21,11,23,19,20,13,25,2,29,-10,26,-21,22);
  P(u[3],-23,17,-18,13,-10,17,0,21,-8,21,-18,17,-12,22);
  L(u[4],-23,16,-18,12,-13,15);L(u[3],-17,22,-4,26,2,26);L(u[2],7,30,14,27,20,22);
  if(a.id==='hero'){P(K,3,28,11,25,15,35,9,45,5,39);P(u[2],4,28,10,26,14,34,9,41,9,35,6,37);L(u[4],5,30,9,27,12,33);L(u[1],9,30,9,35)}
 }
 if(a.id==='mother'||a.id==='4'){
  L(GOLD,-32,30,-34,38,-26,47,-17,52);L(r[4],-31,30,-33,38,-25,46,-17,51);
  P(K,-34,30,-32,27,-28,29,-30,33);P(r[3],-33,30,-32,28,-29,29,-30,32);p(PALE,-32,29);
  L(c[4],29,32,27,36,22,40);L(c[3],29,37,23,43,23,47)
 }
}
function eyes(a,m,x,y,far){
 const {s,h}=a,w=far?7:10;
 const z=a.bulky?-1:a.female?1:0;
 at(x,y,()=>{
  if(m===2){
   P(s[1],-1,-3,3,-3,w-1,-5,w,-4,w-4,-1,2,0);
   L(h[0],-1,-3,3,-4,w-3,-6,w,-6);L(h[1],0,-4,2,-5,w-3,-7);
   L(s[0],1,1,4,2,w,0);L(h[0],0,0,4,1,w,-1);L(s[4],3,3,6,3);p(s[1],0,2)
  }else{
   if(m===1){P(s[1],-2,-7,3,-6,w,-3,w+1,-1,5,-2,0,-4);P(h[0],-3,-8,1,-8,w,-4,w+1,-2,5,-3);L(h[1],0,-7,2,-7,w,-3)}
   else{P(s[1],-1,-4,3,-5,w,-4,w,-2,5,-3,1,-2);P(h[0],-2,-5,1,-7,4,-7,w,-5,w,-4,3,-5);L(h[1],1,-6,4,-6,6,-5)}
   const k=m===1?0:-1;
   P(WHITE,0,-1,3,-2+k,w-2,-1,w,1,w-3,3+z,2,2+z);
   P(h[0],w-5,-2+k,w-2,-2,w-2,2+z,w-4,3+z,w-6,1+z);
   L(h[1],w-5,1+z,w-3,1+z);p(a.female?BR:H2,w-4,2+z);
   L(h[0],-1,-2,3,-3+k,w-3,-2,w,-1);L(h[0],0,-1,3,-2+k,w-3,-2);L(s[1],1,2+z,4,3+z,w-2,3+z);p(WHITE,w-5,-1);
   if(a.female){L(h[0],-2,-2,1,-3,2,-3);p(WHITE,w-5,-2)}
   if(a.hair===3||a.id==='mother'){L(s[1],-3,0,-1,-1);L(s[1],-2,2,1,1);L(s[2],1,4,4,5);p(s[0],-2,2)}
  }
 },0,far?-1:1,1)
}
function faceArt(a,m){
 const {c,r,s,h}=a;
 const old=a.id==='mother'||a.hair===3;
 const q=a.bulky?3:a.female?-1:0,y=m===2?1:0;
 // Brow, cheekbone and warm reflected light.
 P(K,-23,-14,-10,-27,10,-24,18,-15,19,-5,18,1,20,6,18,12,13+q,16,6,21,-4,19,-14-q,13,-17,7,-22,-1);
 P(s[1],-22,-13,-9,-25,9,-23,17,-14,18,-6,17,1,19,6,17,11,12+q,15,6,20,-4,18,-14-q,12,-16,6,-21,-1);
 P(s[2],-15,-11,-6,-21,8,-21,15,-15,17,-7,16,1,18,6,17,10,12+q,14,6,19,-3,17,-10,11,-12,6);
 P(s[3],-12,-9,-4,-16,8,-17,15,-13,15,-4,12,1,14,6,14,10,11,15,7,18,3,17,-4,13,-9,8,-10,2);
 P(s[4],-11,-6,-4,-13,5,-13,10,-9,6,-5,-1,-4,-9,-1);
 P(s[2],-14,-7,-8,-14,4,-19,13,-17,9,-14,3,-15,-5,-11);
 P(s[2],-16,-5,-12,-4,-10,2,-5,5,1,6,-5,8,-10,7,-11,11,-15,7);
 P(s[4],-8,4,0,5,1,7,-3,8,-7,6);
 L(s[4],3,15,7,16,9,15);L(s[2],8,-5,9,1,11,4);
 // Profile nose, cheeks and ear.
 P(s[2],8,1,13,4,11,8,6,8,9,6);L(s[0],8,7,12,6);p(s[1],7,6);L(s[4],8,1,10,4,10,5);
 P(s[1],-13,9,-16,10,-21,7,-23,1,-22,-4,-18,-6,-14,-3);
 P(s[3],-14,6,-17,8,-21,5,-22,0,-20,-4,-16,-4,-15,-2);
 P(s[1],-16,5,-19,4,-20,-1,-18,-2,-16,0,-18,1,-17,3);L(s[4],-21,0,-20,-3,-17,-4);
 eyes(a,m,-10,-1+y,false);eyes(a,m,17,-1+y,true);
 if(a.female){L(s[2],-9,6,-5,7);p(s[1],-8,6);p(s[1],-6,6)}
 if(old){L(s[1],1,9,-1,11,0,14);L(s[1],12,9,14,11,13,13);L(s[2],-3,15,0,16);L(s[2],-8,2,-4,4);L(s[2],-7,-8,-2,-10,5,-10);L(s[1],-14,-1,-11,-3);}
 if(a.id==='hero'){L(s[1],-8,8,-5,10);p(s[4],-7,8);p(s[1],-8,10)}
 if(a.id==='poqi'){cut(h[0],3,-14,-10,13,0,18,7);P(K,-10,-4,0,-5,3,-2,0,5,-8,4,-11,0);L(H2,-10,-3,-2,-4,2,-1);p(GOLD,-6,-3)}
 if(a.id==='7'||a.id==='2'){L(r[2],-12,5,-6,8);p(s[4],-6,9)}
 if(m===1){
  P(s[0],0,11,4,9,11,10,11,14,7,16,2,14);P(K,1,11,5,10,10,10,10,13,7,15,2,14);L(WHITE,2,11,9,11);L(RED,4,14,8,14)
 }else if(m===2){L(s[0],1,13,5,11,10,12);L(s[2],3,14,8,14)}
 else{L(a.female?RED:s[0],1,10,3,11,8,11,11,10);L(s[2],4,13,8,13);p(s[4],9,12)}
 if(a.beard){
  const long=a.beard==='long',lion=a.beard==='lion',scruff=a.beard==='scruff';
  P(h[0],-1,9,5,8,6,9,10,8,14,11,15,15,10,12,6,10,3,10,-1,12,-4,15);
  L(h[2],0,9,4,9);L(h[2],9,9,12,10);
  if(a.beard!=='thin'){
   P(h[0],-15,3,-10,8,-7,12,-1,14,4,16,9,15,15,11,16,8,17,14,12,19,7,23,1,22,-7,18,-12,14);
   P(h[1],-13,7,-10,11,-3,15,1,19,-6,17,-11,13);L(h[2],-11,10,-8,14,-3,16);
   L(h[2],13,15,9,19,5,20);
   if(scruff){L(s[1],-8,14,1,18);L(s[2],2,18,6,18);p(s[1],6,19)}
  }
  if(long||lion){
   const z=long?41:28;
   P(h[0],-12,11,-3,15,9,17,16,11,14,25,11,z-5,9,z-8,6,z,4,z-6,1,z-3,-6,24,-8,24);
   P(h[1],-11,12,-6,17,3,20,6,z-5,0,z-12,-3,22,-4,24);
   P(h[1],8,20,14,16,12,24,8,z-9);L(h[2],-7,17,-3,20,2,27);L(h[2],10,21,12,18);p(h[3],-4,19)
  }else if(a.beard==='thin'){P(h[0],3,16,10,16,9,24,5,28,5,23);L(h[2],4,17,6,22)}
 }
 if(a.mask){
  P(c[0],-15,2,-1,6,12,6,19,2,19,12,12,20,4,22,-11,15);
  P(c[2],-14,4,-4,7,9,9,5,18,-10,14);L(c[3],-13,4,1,8,11,8,18,5);
  for(let i=0;i<4;i++){let x=-3+i*5;L(K,x,10,x+1,15);L(c[3],x+2,11,x+3,14)}
 }
}
function headDress(a,m){
 const {h,s,c,r,head:k}=a;
 if(k==='beads'){P(s[2],-20,-7,-19,-18,-12,-25,2,-27,12,-23,17,-15,17,-10,0,-12);
  P(s[3],-17,-10,-17,-19,-10,-25,2,-26,10,-23,15,-16,3,-15,-6,-13);L(s[4],-16,-17,-13,-22,-8,-24,-2,-25);
  for(let i=0;i<3;i++)E(s[1],i*5-4,-19,1);return}
 // Dark temple, individual locks catch light.
 P(h[0],-26,-4,-28,-15,-25,-23,-17,-30,-5,-35,9,-33,17,-26,21,-16,21,-9,16,-11,12,-18,4,-15,-5,-14,-11,-9,-13,-4,-14,5,-17,1,-18,-6,-22,-5,-24,1);
 P(h[1],-26,-9,-24,-21,-17,-28,-7,-33,8,-32,16,-26,19,-17,13,-23,4,-24,-5,-18,-2,-25,-9,-20,-15,-16,-18,-9,-17,-18,-23,-12);
 P(h[2],-24,-16,-18,-26,-9,-30,2,-30,-7,-27,-15,-21,-17,-21,-20,-16,-19,-20);
 L(h[3],-22,-21,-18,-25,-13,-27);L(h[2],-24,-11,-20,-15,-19,-12);
 L(h[2],3,-29,10,-29,16,-24);P(h[1],-15,-10,-12,-12,-15,-4,-15,0,-17,-3);
 L(h[2],-16,-10,-16,-6);
 if(a.female&&k!=='kerchief'){
  L(GOLD,-18,6,-18,12);E(r[2],-18,12,2);p(WHITE,-19,11);
  P(h[0],-13,-9,-11,-13,-11,-5,-12,-2,-10,3,-9,9,-11,5,-14,3);L(h[1],-13,-4,-11,2);
 }
 if(k==='hunter'||k==='ribbon'||k==='wild'||k==='broken'){
  if(k==='hunter'){
   P(h[0],-18,-27,-21,-34,-17,-40,-8,-41,-3,-37,-4,-30);
   P(h[1],-19,-33,-16,-38,-9,-39,-6,-36,-10,-35,-16,-31);
   L(h[2],-19,-34,-15,-38,-10,-38);L(h[3],-17,-36,-14,-37);
   P(r[0],-20,-31,-12,-36,-5,-35,-4,-31,-12,-29,-19,-25);
   L(r[3],-20,-29,-13,-34,-7,-34);L(r[2],-17,-29,-12,-32,-5,-33);
   B(GOLD,-14,-33,3,3);p(PALE,-13,-33);
   P(h[0],-25,-20,-32,-24,-28,-25,-35,-30,-21,-29,-14,-25);L(h[2],-32,-28,-25,-27,-21,-24);
   P(h[1],-15,-22,-8,-30,3,-32,10,-29,16,-23,23,-18,15,-19,10,-24,13,-17,8,-20,8,-15,2,-18,-1,-15,-7,-11,-3,-19,-9,-15,-13,-9);
   P(h[0],-14,-16,-8,-22,4,-27,13,-24,20,-16,23,-13,16,-16,12,-20,15,-12,13,-10,9,-16,8,-10,5,-16,0,-18,-7,-10,-6,-15,-14,-9,-16,-4);
   L(h[2],-12,-21,-5,-25,5,-26,11,-23);L(h[2],-3,-19,2,-22,7,-21);L(h[3],-12,-24,-7,-27);L(h[2],-14,-15,-7,-19);
  }else if(k==='ribbon'){
   E(h[0],-18,-27,10,9);P(h[1],-26,-26,-22,-33,-17,-34,-12,-28,-17,-30,-22,-28);L(h[3],-25,-30,-20,-33);
   P(r[1],-28,-22,-23,-30,-16,-32,-8,-29,-10,-24,-17,-24,-23,-17);
   L(r[3],-27,-22,-21,-30,-15,-31,-10,-29);L(r[4],-26,-22,-22,-28,-17,-30);
   P(c[1],-23,-15,-14,-24,-2,-28,10,-26,17,-22,19,-18,13,-21,2,-23,-11,-19);
   L(c[3],-22,-16,-14,-23,-3,-27,9,-25,16,-22);L(c[4],-17,-21,-11,-24);
   E(LEATH,-20,-18,5);E(GOLD,-20,-18,4);P(c[2],-20,-21,-17,-18,-20,-15,-23,-18);p(WHITE,-21,-19);
   P(GOLD,-23,-19,-36,-22,-31,-20,-33,-18,-27,-15,-19,-15);L(PALE,-34,-21,-23,-17);L(r[2],-23,-16,-32,-10,-35,-7);
   P(h[0],-8,-16,6,-19,9,-9,5,-13,-1,-14,-10,-7);L(h[2],-11,-15,0,-19,4,-19)
  }else{
   P(h[0],-26,-17,-32,-24,-25,-22,-30,-34,-21,-30,-18,-39,-9,-34,0,-41,6,-32,12,-34,22,-24,17,-25,24,-11,13,-16,9,-8,4,-17,-3,-13,-1,-17,-14,-11);
   P(h[1],-25,-29,-20,-27,-17,-35,-11,-31,-2,-37,-1,-30,8,-31,16,-24,6,-27,-6,-22,-12,-24,-21,-18);
   L(h[2],-23,-24,-18,-21,-12,-28,-9,-26,-2,-31);L(h[3],-17,-31,-16,-33,-14,-31);
   if(k==='broken'){P(GOLD,-23,-15,-11,-21,3,-24,11,-26,10,-35,20,-29,17,-21,2,-20,-22,-13);P(RED,13,-29,18,-26,15,-22,12,-24)}
   else{cut(r[1],5,-24,-13,-9,-18,5,-20,17,-16);L(r[3],-24,-15,-9,-20,6,-22,15,-19);L(r[2],-24,-13,-5,-18,8,-18,14,-16)}
  }
 }else if(k==='kerchief'){
  P(r[0],-29,4,-31,-13,-25,-27,-15,-34,1,-36,12,-33,19,-25,21,-13,15,-16,6,-18,-6,-16,-14,-12,-20,-6,-23,2,-27,14,-34,14);
  P(r[1],-29,-1,-29,-15,-24,-26,-14,-32,0,-34,11,-31,17,-25,19,-16,12,-20,1,-21,-8,-20,-19,-14);
  P(r[2],-27,-12,-24,-23,-16,-30,-1,-34,9,-31,14,-25,8,-27,1,-26,-13,-21,-7,-26,-19,-20);
  P(r[3],-24,-20,-20,-27,-11,-31,-6,-31,-13,-27,-16,-24,-11,-25,-17,-22);
  L(r[4],-22,-24,-16,-29,-11,-30);L(r[2],-27,-6,-24,-12,-11,-19,0,-22,13,-21,19,-17);
  P(h[1],-21,-6,-14,-14,-3,-18,6,-18,14,-15,18,-11,9,-14,4,-15,-8,-12,-13,-6,-14,2,-17,-4);
  P(h[2],-18,-10,-10,-15,2,-17,8,-16,-3,-15,-12,-10,-15,-5);
  L(h[3],-17,-9,-9,-15,-2,-16);L(h[3],-14,-8,-10,-11,-5,-12);L(h[3],8,-16,13,-14,16,-11);
  L(r[2],-25,-3,-27,5,-31,12);L(r[3],-26,-4,-28,2);E(LEATH,-24,1,4);E(GOLD,-24,1,3);E(r[1],-24,1,1);p(PALE,-25,-1);
 }else if(k==='bull'){
  E(h[0],-8,-33,9,7);E(h[1],-10,-34,6,4);L(h[2],-15,-35,-12,-37,-8,-37);
  P(r[0],-26,-8,-27,-16,-15,-22,-1,-25,12,-22,19,-16,19,-12,8,-14,-2,-14,-15,-10,-23,-5);
  P(r[2],-25,-10,-25,-16,-14,-21,-1,-23,10,-21,17,-17,18,-14,7,-17,-4,-17,-16,-13,-23,-7);
  L(r[4],-25,-14,-15,-20,-1,-22,12,-19);L(r[3],-26,-11,-12,-17,1,-19,13,-17);L(h[2],-23,-21,-13,-28,-2,-30,5,-28);
  P(h[1],-20,-23,-16,-30,-8,-31,1,-30,7,-25,0,-27,-5,-25,-6,-28,-15,-25);
  L(h[0],-18,-9,-16,-6,-15,2);L(s[0],-9,9,-4,12)
 }else if(['helm','visor','wing','horn','plume','caphelm'].includes(k)){
  const u=k==='wing'?r:pal.iron;
  if(['plume','horn','wing'].includes(k)){
   P(r[0],-2,-30,-7,-40,-21,-43,-37,-38,-48,-38,-43,-32,-51,-29,-34,-26,-19,-33,-10,-30);
   P(r[2],-4,-31,-9,-38,-20,-41,-36,-36,-44,-36,-39,-32,-45,-30,-34,-29,-20,-35,-12,-34);
   L(r[4],-13,-39,-22,-40,-36,-35,-40,-35);L(r[3],-10,-36,-19,-38,-36,-32);
   B(GOLD,-9,-36,10,7);B(PALE,-8,-36,5,2)
  }
  P(K,-28,6,-27,-17,-20,-29,-5,-35,11,-32,18,-25,21,-15,26,-10,13,-9,3,-11,-10,-9,-13,-5,-14,9,-23,15,-30,16);
  P(u[1],-27,5,-25,-18,-18,-28,-4,-33,10,-30,16,-24,20,-15,23,-11,5,-13,-11,-10,-15,-6,-16,8,-26,14);
  P(u[2],-24,-13,-22,-21,-15,-28,-4,-32,6,-30,-1,-25,-5,-15);
  L(u[3],-24,-16,-21,-23,-15,-28,-7,-31);L(u[4],-20,-24,-15,-28);
  P(u[3],-7,-15,3,-29,8,-28,8,-17);L(u[4],-3,-16,4,-28,7,-28);
  cut(u[0],5,-26,-11,-12,-15,4,-16,17,-14,22,-11);L(GOLD,-26,-12,-11,-17,4,-18,17,-15,23,-11);
  L(PALE,-18,-15,-10,-17,-5,-17);P(BR,3,-18,9,-24,13,-17,9,-11);P(GOLD,6,-18,9,-22,11,-17,9,-13);p(WHITE,8,-18);
  B(u[0],-25,-7,8,16);for(let i=0;i<3;i++){B(u[2],-25,-6+i*5,8,3);L(u[3],-25,-6+i*5,-21,-6+i*5);p(GOLD,-23,-5+i*5)}
  if(k==='wing'){P(u[0],-17,-9,-35,-13,-45,-26,-31,-20,-34,-29,-16,-18);
   P(ICE,-18,-11,-32,-14,-42,-24,-28,-18,-31,-26,-19,-17);L(STEEL,-37,-21,-29,-16,-19,-12);
   L(STEEL,-30,-23,-26,-19,-19,-15);E(GOLD,-18,-13,4);E(u[1],-18,-13,2);p(PALE,-18,-14)}
  if(k==='horn'){P(GOLD,-16,-13,-34,-16,-44,-29,-42,-40,-35,-27,-24,-22,-18,-23);L(PALE,-42,-38,-39,-29,-33,-22,-22,-17);P(GOLD,13,-22,21,-30,23,-39,25,-28,19,-18)}
 }else if(['official','crown','scholar','priest'].includes(k)){
  const u=k==='priest'?c:pal.black;
  P(u[0],-23,-10,-24,-28,-17,-39,5,-40,13,-34,19,-20,19,-12,8,-15,-4,-15);
  P(u[1],-21,-15,-22,-27,-15,-37,3,-38,10,-33,15,-21,8,-23,-11,-20);
  P(u[2],-18,-21,-19,-28,-12,-36,-2,-36,-5,-28,-8,-31,-14,-21);L(u[3],-20,-26,-14,-35,-7,-36);
  cut(u[2],5,-23,-13,-7,-18,7,-19,18,-15);L(GOLD,-24,-14,-8,-20,6,-21,18,-17);L(PALE,-18,-16,-6,-20);L(u[3],-22,-11,-10,-15,0,-16);
  if(k==='official'){P(K,-20,-28,-45,-28,-50,-23,-45,-20,-20,-23);L(h[2],-46,-26,-24,-27);B(K,13,-27,19,5);L(h[2],16,-27,29,-27)}
  if(k==='scholar'){L(r[3],-22,-26,-9,-30,6,-30,12,-27);L(r[1],-22,-24,-10,-28,3,-29,13,-26)}
  if(k==='priest'){B(RED,3,-37,4,16);L(PALE,-16,-25,-13,-33,-10,-25,-6,-32);L(r[3],-23,-15,-26,-5,-27,12);B(GOLD,-28,12,4,5)}
  if(k==='crown'){P(BR,-23,-12,-27,-35,-15,-29,-11,-41,-3,-32,6,-44,15,-32,21,-38,19,-14,7,-17,-13,-15);
   P(GOLD,-21,-15,-25,-32,-15,-26,-11,-38,-3,-29,6,-41,14,-29,20,-35,17,-18,7,-21,-9,-18);
   L(PALE,-22,-17,-24,-29,-14,-25,-11,-36,-3,-27,6,-39,12,-31);
   P(BR,-7,-21,5,-35,15,-23,6,-19);L(PALE,-6,-21,5,-34,12,-26);P(RED,1,-25,5,-31,9,-24,6,-21);p(WHITE,4,-27)}
  E(BR,7,-18,4);E(GOLD,7,-18,3);E(r[1],7,-18,2);p(ICE,6,-19)
 }else if(k==='bamboo'){
  P(LEATH,-47,-6,-28,-20,-10,-33,0,-35,16,-25,42,-12,33,-9,8,-10,-14,-6,-33,-4);
  P(pal.oat[2],-44,-7,-27,-19,-9,-32,0,-33,15,-24,39,-12,12,-14,-14,-10);
  for(let i=-5;i<=5;i++){const x=i*7-2;L(BR,-5+i,-30,x,-13-R(i/2));L(GOLD,-4+i,-30,x+1,-13-R(i/2))}
  L(PALE,-43,-8,-11,-14,15,-15,37,-12);L(BR,-17,-26,-8,-29,2,-29,12,-25);L(GOLD,-16,0,-6,14,8,21,17,12)
 }else if(k==='coils'||k==='flower'){
  E(h[0],-21,-25,12,10);E(h[1],-23,-26,9,7);L(h[2],-30,-26,-27,-31,-21,-32,-17,-30);
  E(h[0],-2,-33,10,7);E(h[1],-2,-35,7,4);L(h[2],-7,-35,-3,-38,1,-38);
  cut(GOLD,2,-28,-19,3,-37);L(PALE,-29,-20,3,-38);
  L(r[2],-22,-15,-16,-23,-4,-29,8,-29,16,-24);
  L(r[3],-19,-18,-14,-23,-4,-28,8,-28);
  for(let i=0;i<5;i++){const x=-21+R(cos(i*PI*.4)*5),y=-19+R(sin(i*PI*.4)*5);E(k==='flower'?RED:r[3],x,y,3);L(k==='flower'?pal.red[3]:r[4],x-2,y-1,x,y-3)}
  E(BR,-21,-19,3);E(GOLD,-21,-19,2);p(PALE,-22,-20);
  L(GOLD,-28,-16,-28,-1);E(r[2],-28,2,2);p(PALE,-28,1);
 }else if(k==='fur'){
  P(K,-30,-4,-29,-22,-20,-32,-5,-34,9,-31,20,-21,22,-10,4,-15,-14,-11,-15,4,-27,13);
  P(pal.ash[1],-28,-2,-28,-20,-19,-30,-6,-32,9,-29,18,-21,20,-14,4,-17,-16,-13,-17,2,-26,9);
  for(let i=-27;i<19;i+=5){let y=-18+R(abs(i-1)/5);E(CLOTH,i,y,5);P(pal.oat[3],i-4,y,i-3,y-5,i,y-2,i+4,y-4,i+5,y-1,i+1,y-1,i+2,y+2);L(COTTON,i-3,y-3,i-1,y-4)}
  P(H2,-17,-26,-11,-30,-15,-32,-9,-33,-5,-30,-3,-30,4,-33,3,-29,8,-26,1,-21,-8,-21);
  L(GOLD,-10,-26,-7,-25);L(GOLD,-3,-25,0,-26);B(K,-7,-23,5,2)
 }else{
  const u=['yellow','hood'].includes(k)?c:r;
  if(k==='cap'||k==='hood'||k==='veteran'||k==='yellow'){
   P(u[0],-29,3,-29,-13,-22,-26,-4,-34,10,-32,20,-21,20,-13,10,-15,-6,-14,-20,-10,-24,5);
   P(u[2],-27,-5,-26,-16,-21,-25,-4,-32,9,-30,18,-20,9,-24,-7,-20,-16,-19);
   L(u[3],-25,-17,-20,-24,-5,-31,5,-31);L(u[4],-19,-25,-10,-29);
   L(u[1],-26,-10,-13,-22,2,-26)
  }
  cut(u[0],7,-26,-10,-9,-16,6,-18,18,-14);
  cut(u[2],4,-26,-10,-9,-16,6,-18,18,-14);L(u[3],-27,-12,-10,-18,6,-20,18,-16);
  L(u[4],-20,-14,-12,-17,-3,-18);
  E(u[1],-25,-8,5);P(u[2],-27,-10,-22,-11,-27,-3,-37,5,-32,-5);
  if(k==='smith'||k==='cog'){for(let x of [-7,10]){E(K,x,-16,7);E(GOLD,x,-16,6);E(KI,x,-16,5);E(pal.river[2],x,-16,4);L(STEEL,x-3,-16,x,-19,x+2,-19);p(WHITE,x-2,-18)}}
 }
}
function portrait(a,m){
 begin(160,138,79,55);
 at(0,0,()=>{
  shoulder(a,m);
  at(0,m===2?2:0,()=>{
   E(K,-4,-11,23,23);E(a.h[0],-2,-13,22,21);
   P(a.h[0],-28,-11,-20,-21,-10,-15,-11,10,-17,17,-18,13,-25,19,-23,12,-32,15,-28,8);
   P(a.h[1],-25,-10,-21,-12,-15,-6,-17,9,-21,13,-22,4,-28,12);
   L(a.h[2],-26,-4,-25,2,-28,8);
   faceArt(a,m);headDress(a,m);
  },m===2?6:m===1?-5:0,a.bulky?1.08:a.slim||a.female?.97:1,1)
 },0,-1,1);
 halo();
 // Crop bottom border only. Nothing extends beyond the top or sides of the frame.
 for(let y=106;y<o.h;y++)o.p.fill(0,y*o.w,(y+1)*o.w);
 const t=trim(79,106);
 if(t.h>96||t.dx<-64||t.dx+t.w>64)throw Error('portrait bounds '+a.id+' '+[t.w,t.h,t.dx,t.dy]);
 return t
}
function portraitProof(){
 let sample=['hero','mother','1','2','3','4','5','6','7','8','9','10','11','12','poqi','xiongba','qian','liang','final','lvxiao'];
 sheet(sample.flatMap(id=>[0,1,2].map(m=>portrait(cast[id],m))),6,128,104,2,'/tmp/buyi-portraits.png',[0xaca185ff,0x706566ff]);
 sheet(['hero','mother'].flatMap(id=>[0,1,2].map(m=>portrait(cast[id],m))),3,128,104,4,'/tmp/buyi-hero-portraits.png',[0xada17fff,0x706566ff])
}
if(process.argv.includes('--portraits'))portraitProof();
if(require.main===module && process.argv.length<=2)compile(true);
// Form clips can share the original costume and rig without rebuilding the cast.
module.exports={cast,state,at,begin,backcloth,leg,body,arm,head,weapon,fist,figure,wolf,sheet,halo,trim,surface,paste,png,cut,L,P,B,p,E,strip,pal};
