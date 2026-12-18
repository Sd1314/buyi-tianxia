/* 柳溪野火 · 岭上、河滩、旧窖与黑风寨
 * node art/environment/src/liuxi.cjs
 * Reuses the game's native 640px scenery brushes.  No image dependencies;
 * sprite sheets saved with a per-plate indexed palette for small downloads.
 * Panorama layers are unique stretches, not repeated chunks of other levels. */
"use strict";
const {
 seed,R,pick,chance,start,palette,box,stroke,pathline,poly,oval,dot,glow,grad,
 lit,fade,mix,alpha,reeds,fence,bamboo,pine,curve,tower,steps,lantern,banner,
 skiff,rustic,crate,sill,shrub,stone,windowLattice,stockade,sprig,yoke,pole,rgba
}=require("./paint.cjs");
const fs=require("node:fs"),path=require("node:path"),z=require("node:zlib");
const ink="261e2e", wood="764536", edge="bb7242", brass="eab566", shade="302130", white="f8ebae", red="ba4532";
// Deterministic weighted palette. Keep alpha in the palette so the mist can
// still move separately from the mountain layer; don't quantise the gameplay UI.
function save(name) {
 const {B,W,H,out,chunk,bytes}=rgba(), count=new Map(), pixels=new Uint32Array(B.buffer,B.byteOffset,W*H);
 for(const i of pixels)count.set(i,1+(count.get(i)||0));
 let buckets=[Array.from(count,([i,n])=>({i,n,c:[i&255,(i>>>8)&255,(i>>>16)&255,i>>>24]}))];
 const info=v=>{
  const ranges=[0,1,2,3].map(k=>{let a=255,b=0;for(const p of v){a=Math.min(a,p.c[k]);b=Math.max(b,p.c[k])}return (b-a)*(k==3?2:1)});
  const r=Math.max(...ranges),mass=v.reduce((t,p)=>t+p.n,0);
  return {key:ranges.indexOf(r),score:r*Math.sqrt(mass),mass}
 };
 let stats=buckets.map(info);
 while(buckets.length<256) {
  let j=0;for(let i=1;i<stats.length;i++)if(stats[i].score>stats[j].score)j=i;
  let {key,score,mass}=stats[j];if(!score)break;
  let src=buckets[j].sort((a,b)=>a.c[key]-b.c[key]),k=0,h=0;
  do {h+=src[k++].n} while(h<mass*.5&&k<src.length-1);
  const left=src.slice(0,k),right=src.slice(k);
  buckets[j]=left;buckets.push(right);stats[j]=info(left);stats.push(info(right))
 }
 const rgb=[],a=[],map=new Map();
 buckets.forEach((v,i)=>{
  for(const p of v)map.set(p.i,i);
  const c=[0,1,2,3].map(k=>Math.round(v.reduce((n,p)=>n+p.n*p.c[k],0)/stats[i].mass));
  rgb.push(...c.slice(0,3));a.push(c[3]);
 });
 const lines=Buffer.alloc(H*(W+1));
 for(let y=0,p=0;y<H;y++)for(let x=1;x<=W;x++)lines[y*(W+1)+x]=map.get(pixels[p++]);
 const data=Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",Buffer.concat([bytes(W),bytes(H),Buffer.from([8,3,0,0,0])])),chunk("PLTE",Buffer.from(rgb)),chunk("tRNS",Buffer.from(a)),chunk("IDAT",z.deflateSync(lines,{level:9})),chunk("IEND",Buffer.alloc(0))]);
 fs.writeFileSync(path.join(out,"liu_"+name+".png"),data);console.log("liu_"+name,W,H,data.length)
}
// Rope walk over the valleys. Sag and missing ties follow a physical line
// instead of forming a ruler-straight horizontal divider.
function ropeBridge(x,y,w,fall,sag,c) {
 const height=t=>y+fall*t+sag*Math.sin(t*Math.PI);
 for(let u=0;u<w;u++){
  let yy=Math.round(height(u/w));
  box(x+u,yy,1,6,c);if(u%6!==0)box(x+u,yy,1,2,lit(c,.24));
  if(u%9===0)box(x+u,yy-17,2,23,c);
  box(x+u,yy-16,1,2,c);box(x+u,yy-8,1,1,c);
  if(u%39===0)poly([x+u,yy+6,x+u+7,yy+6,x+u+3,yy+R(13,19)],"ba5637");
 }
 for(const u of [0,w]){ const yy=height(u/w);box(x+u-3,yy-25,6,59,c);box(x+u-2,yy-25,2,54,lit(c,.24)) }
}
function knot(x,y,r) {
 oval(x,y,r+1,r+1,ink);oval(x,y,r,r,brass);oval(x,y,r-2,r-2,wood);oval(x,y,2,2,brass)
}
function winchTower(x) {
 for(const d of [-1,1]){
  stroke(x+d*34,186,x+d*29,95,ink,9);stroke(x+d*34-1,186,x+d*29-1,95,"785038",5);
  stroke(x+d*34,181,x-d*30,102,ink,5);stroke(x+d*34,181,x-d*30,102,"89593b",2);
  for(let j=0;j<3;j++)box(x+d*31-6,118+j*2,12,1,brass)
 }
 sill(x-48,85,96,6,wood);sill(x-54,79,108,6,edge);
 stroke(x-42,87,x-42,130,ink,2);stroke(x-39,87,x-39,130,brass);
 knot(x-41,91,7);knot(x-41,130,6);box(x-42,134,3,7,wood);lantern(x-41,146,.88);
 stroke(x,67,x,150,ink,2);stroke(x+6,67,x+6,150,"cb9357");knot(x+3,79,14);knot(x+3,150,8);
 box(x-13,157,32,26,ink);crate(x+3,181,25);
 for(let u=0;u<5;u++)box(x+34+u*2,79,1,9,brass)
}
function ridge(){
 seed(1361);palette("forest");start(2048,202);
 for(let x=-5;x<2050;x+=R(4,12)) {
  let y=R(63,157),c=pick(["597d72","658880","809984"]);
  if((x>190&&x<435)||(x>735&&x<994)||(x>1260&&x<1514)||(x>1770&&x<1975))y=R(148,178);
  stroke(x,185,x+R(-6,7),y,alpha(c,.62),R(2,4));
  if(chance(.42))pine(x,181,179-y,c,lit(c,.12));
 }
 for(let y=104;y<=181;y++)box(0,y,2048,1,alpha("a9cfaf",Math.floor((y-104)/9)*.062));
 for(const [x,y,w,fall,sag] of [[133,118,319,-19,42],[651,103,386,0,46],[1163,122,409,-22,26],[1710,127,303,-24,23]])ropeBridge(x,y,w,fall,sag,"48605b");
 for(const [x,h] of [[52,82],[155,81],[484,84],[639,93],[1036,86],[1142,74],[1581,96],[1694,77],[2010,91]])
  stone(x,191,144,h,"3c5c51");
 for(const x of [136,657,1088,1550,1721,1992])tower(x,175,R(74,97),true);
 for(const x of [16,94,183,443,545,616,725,999,1134,1230,1510,1607,1749,1984,2041])
  bamboo(x,187,R(147,210),x%2===0);
 for(const x of [312,850,1370,1870]){
  for(const d of [0,18,54]){
   const u=x+d,h=d===54?25:13;
   poly([u-111,0,u-111+h,0,u+22+h,185,u-7,185],alpha("ffe594",.10));
  }
 }
 for(let j=0;j<2048;j+=54){
  stone(j,194,78,R(6,22),pick(["415b4f","4b6260","355155"]));
  if(chance(.6))shrub(j,187,.78)
 }
 for(let x of [464,1770])winchTower(x);
 for(let x of [265,815,1258,1408,1860])fence(x,188,111,23,"836946");
 for(let x of [70,535,960,1194,1634,1920])banner(x,188,76,"905133");
 for(let x=0;x<2048;x+=R(4,18))sprig(x,R(186,192),R(2,12),pick(["5a8050","364f42","a6aa55"]));
 for(let y=143;y<198;y++)box(0,y,2048,1,alpha("416659",.04+Math.floor((y-143)/9)*.025));
 save("ridge")
}
function mooring(x,y,h){
 pole(x,y,h);
 for(let j=1;j<=3;j++)box(x-5,y-h+j*2+1,10,1,brass)
}
function fracture(x,y,w,fall) {
 // A missing deck segment and splintered beams hold the open water in frame.
 for(const dir of [1,-1]){
  const xx=x-dir*(w/2+22),v=y+(dir<0?4:0);
  for(let d=0;d<w/2-20;d++){
   const r=d/(w/2-20),yy=v+Math.floor(r*r*fall);
   box(xx+dir*d,yy,1,7,"392e38");
   if(d%7!==0)box(xx+dir*d,yy,1,2,"a1774e");
   if(d%16===0){
    box(xx+dir*d,yy-15,2,17,"564342");
    if(d%64===0)box(xx+dir*d,yy,5,183-yy,"544140");
   }
   if(r<.82)box(xx+dir*d,yy-13,1,2,"544140");
  }
  for(const z of [6,11]) stroke(x-46*dir,v+fall-z,x-33*dir,v+fall+z,"544140",3)
 }
}
function ford(){
 seed(2139);palette("river");start(2048,202);
 grad(143,190,"96b7ac","315567",8);
 for(let j=0;j<540;j++)box(R(0,2048),R(144,188),R(5,34),1,pick(["6d9894","a4cccc","658991","4a7b84"]));
 for(let x of [10,136,342,492,670,914,1124,1379,1588,1884,2000])skiff(x,R(148,157),R(44,75),R(29,54),x%3===0);
 fracture(755,122,301,31);fracture(1552,116,318,43);
 for(const [x,w] of [[211,105],[906,79],[1282,118],[1706,87],[1985,57]]){
  skiff(x,173,w,w*.86,true);
  for(let j=0;j<7;j++)box(x+R(-w*.34,w*.34),174+j,R(11,32),1,pick(["a7c8be","5c8d8a","426772"]));
 }
 for(const x of [73,1000,1837]){
  for(const d of [-35,35])mooring(x+d,181,71);
  rustic(x,148,133,43,false,true);sill(x-78,148,156,6,"6e5141");
  stroke(x-61,99,x+135,174,"3d3641",2);
  for(let k=0;k<8;k++)stroke(x-59+16*k,101+6*k,x-54+16*k,120+6*k,"685344");
  yoke(x+129,181);
 }
 for(let x of [338,487,1401,1939]){
  skiff(x,183,97,40,false);
  stroke(x-37,177,x-83,145,"514652",1);mooring(x-83,188,47);
  if(x!==1939)lantern(x-78,155,.84);
 }
 for(let x=0;x<2048;x+=R(28,78)){
  if(x%310>170)reeds(x,191,R(14,29));
  stone(x,194,R(25,58),R(7,14),"577273");
 }
 for(let x of [450,858,1358,1720])banner(x,184,58,"b44d36");
 for(let x of [73,1000,1837]){
  // X-braced spindle behind each independent moving wheel, over the shallow water.
  for(let d of [-1,1])stroke(x+d*24,188,x-d*18,117,ink,4)
 }
 save("ford")
}
function sack(x,y,w,h,c){
 oval(x,y-2,w*.51,3,shade);
 const u=x-w*.5,v=y-h;
 poly([u+1,y-6,u+2,v+6,x-5,v+2,x+6,v+3,x+w*.38,v+6,x+w*.5,y-6,x+w*.4,y-1,x-w*.42,y-1],fade(c,.27));
 oval(x-2,y-h*.46,Math.round(w*.4),Math.round(h*.4),c);
 pathline([u+3,y-7,u+5,v+7,x-1,v+4],lit(c,.22),2);
 pathline([x-6,v-3,x-4,v+1,x+1,v+2,x+4,v-3,x-3,v-2],c,3);
 box(x-6,v+1,11,3,ink);box(x-5,v+2,10,1,brass);
 for(let j=0;j<6;j++)box(x+R(-w*.24,w*.23),v+R(7,h-5),R(1,3),1,fade(c,.16))
}
function stack(x,y,rows,n) {
 for(let j=0;j<rows;j++)for(let k=0;k<n-j;k++)
  sack(x+31*k+15*j,y-17*j+R(-2,1),34,R(21,26),pick(["996337","7f4e37","b17c46","9d7540"]))
}
function grain(x,y,s,c){
 stroke(x,y,x,y-22*s,c,Math.max(1,2*s));
 for(const d of [-1,1])for(let j=0;j<3;j++){
  const v=y-j*s*6-3*s;
  poly([x,v,x+d*s*6,v-s*3,x+d*s*8,v-s*9,x+d*s*3,v-s*7],c)
 }
 poly([x,y-18*s,x-s*3,y-23*s,x,y-29*s,x+s*3,y-23*s],c)
}
function granary(x,y,w,h){
 const cx=x-w/2,v=y-h;
 for(let j=0;j<5;j++)box(cx+8+Math.floor(j*w*.19),v+16,6,h-13,shade);
 box(cx,v,w,h-12,"462a2a");
 for(let j=0;j<w;j+=3)box(cx+j,v,2,h-15,pick(["96613e","96613e","845637","b37540"]));
 for(let j=6;j<h-15;j+=9)sill(cx-1,v+j,w+2,3,"5d3831");
 curve(cx-9,v+3,w+18,Math.floor(h*.46),"8b5731","bd8146","e7a34b",true);
 box(x-13,v+5,26,31,"613530");box(x-12,v+6,24,29,"e2a552");box(x-11,v+7,22,27,"8d3224");
 grain(x,v+31,.77,"ffc971");
}
function cellar(){
 seed(2731);palette("fort");start(1024,202);
 grad(0,198,"180f22","462b29",12);
 for(let x=0;x<1024;x+=10){
  box(x,0,1,183,"251825"); box(x+1,20,1,163,"553332");
  for(let j=0;j<4;j++)box(x+R(2,8),R(46,153),1,R(2,23),pick(["47292b","4d2a2b","36202c"]));
 }
 for(let y of [16,51,114,168,181])sill(0,y,1024,8,"4c2c2b");
 for(let x=32;x<1024;x+=160){
  windowLattice(x+19,65,72,31,true,"5d3126");
  for(const j of [4,19,35,51])poly([x+j+21,67,x+j+31,67,x+j+95,181,x+j+72,181],alpha("ffa346",.085));
  glow(x+57,87,98,85,"ff7c24",.26);
  for(let j=0;j<4;j++)crate(x+j*32,171,R(26,31));
  for(let j=0;j<3;j++)crate(x+15+j*32,145,R(22,26));
 }
 for(let x=0;x<1024;x+=162){
  box(x-6,0,16,187,ink);box(x-4,0,11,187,wood);box(x-3,0,2,182,edge);
  for(let d of [-1,1]){
   stroke(x,d+90,x+d*52,37,shade,9);stroke(x-2,d+88,x+d*52-2,35,wood,4)
  }
  for(let y of [80,94,170]){box(x-6,y,16,5,"2e2130");box(x-3,y+2,2,2,brass)}
 }
 // Rear door: the missing slat draws a line of light through the centre.
 const cx=506;
 box(cx-86,27,172,154,"1f1620");
 for(let j=0;j<22;j++){
  let x=cx-77+7*j;
  box(x,42,6,133,pick(["583133","583132","603633","643835"]))
 }
 for(let y of [58,103,119,151])sill(cx-80,y,159,6,"392431");
 box(cx-2,37,4,138,"190f1e");box(cx,65,1,105,"ffd693");glow(cx,130,55,60,"ff7222",.21);
 for(let d of [-1,1]){
  box(cx+d*75-5,40,10,138,wood);box(cx+d*75-4,40,1,138,edge);
  lantern(cx+d*60,86,1.12);
 }
 box(cx-22,55,44,56,"1b1220");box(cx-20,55,40,55,brass);box(cx-18,57,36,51,"832d22");
 grain(cx,102,1.36,"f8c36a");steps(cx-68,185,136,3,"845240");
 for(let x of [33,330,652,919])stack(x,185,3,4);
 for(let x of [160,230,755,850]){
  pole(x,177,50,false);lantern(x,131,1.27);stack(x-48,190,2,3);
 }
 for(let x of [63,257,784,914])crate(x,185,26);
 for(let j=0;j<200;j++)box(R(0,1024),R(178,194),R(1,4),1,pick(["ad7533","71503a","ac6a36"]));
 for(let x=0;x<1024;x+=110){
  let pts=[];
  for(let j=0;j<=20;j++)pts.push(x+j*5.5,26+Math.sin(j*Math.PI/20)*R(37,40));
  pathline(pts,ink,3);pathline(pts,"9b6535",1);
 }
 for(let y=133;y<195;y++)box(0,y,1024,1,alpha("301d29",(y-133)*.0037));
 save("store")
}
function wheel(cx,cy,a) {
 for(let j=0;j<12;j++){
  const point=(r,s)=>[cx+Math.round(Math.cos(s)*r),cy+Math.round(Math.sin(s)*r)];
  let b=a+j*Math.PI/6;
  stroke(cx,cy,...point(37,b),ink,4);stroke(cx,cy,...point(37,b),edge,1);
  for(let r of [32,36]){
   stroke(...point(r,b),...point(r,b+Math.PI/6),ink,4);stroke(...point(r,b),...point(r,b+Math.PI/6),edge,2);
  }
  const [p,q]=point(39,b);
  stroke(...point(32,b),p,q,ink,6);stroke(...point(33,b),p,q,edge,4);dot(p,q,brass);
 }
 knot(cx,cy,8)
}
function emblem(cx,y,s) {
 // The black-wind seal: a split red silk field with a wind mark in gold.
 const c="bd8245",k="20212e";
 box(cx-32*s,y-3,64*s,6,ink);box(cx-31*s,y-2,62*s,2,c);
 for(const d of [-1,1])oval(cx+d*30*s,y,3*s,3*s,brass);
 poly([cx-25*s,y,cx+25*s,y,cx+25*s,y+67*s,cx+18*s,y+63*s,cx+7*s,y+76*s,cx,y+71*s,cx-15*s,y+74*s,cx-25*s,y+66*s],k);
 box(cx-24*s,y+2,47*s,60*s,"812a26");box(cx-21*s,y+2,41*s,57*s,k);box(cx-18*s,y+2,1,55*s,c);box(cx+17*s,y+2,1,55*s,c);
 for(let j=0;j<3;j++){
  let v=y+(24+j*7)*s,u=cx+8*s-j*3*s;
  pathline([cx-13*s,v,u,v,u+3*s,v-3*s,u+s,v-6*s,u-s*2,v-5*s],brass,Math.max(1,Math.round(s*2)));
 }
 box(cx-20*s,y+58*s,40*s,1,c);
}
function details(){
 seed(3017);palette("fort");start(768,486);
 for(let j=0;j<8;j++)wheel(48+j*96,45,Math.PI*j/48);
 // A harvest court at the far end of the outpost. Left & right bins bear
 // the same golden ear seal as the inner cellar. Actual battle lane stays open.
 const v=283;
 for(const x of [115,267,526,653])granary(x,v-7,121,69);
 stockade(116,v+1,530,41);
 for(let x of [255,513])stack(x-38,v-1,3,4);
 for(let x of [209,556]){pole(x,v,95);emblem(x,196,.92)}
 sill(290,165,187,9,wood);sill(298,180,172,8,"804c30");
 for(let d of [-1,1]){
  let x=384+69*d;
  box(x-9,170,18,112,shade);box(x-6,170,11,112,"86362a");box(x-4,170,2,112,"cc7d40");
  sill(x-13,270,26,13,"512e2c");lantern(x-d*10,201,1.31);
 }
 curve(269,168,230,45,"3d383d","675059","bd8452");
 emblem(384,160,1.18);
 for(let x of [112,597])stack(x,v,2,3);
 // The two arms of the fork: the top board is cut with bamboo, the lower
 // carries wave crests. Their pointers track the same world coordinate as the split.
 const x=374,y=476;
 box(x-7,y-115,14,115,ink);box(x-5,y-114,9,114,wood);box(x-4,y-114,2,110,edge);
 for(let d of [-1,1]){
  let u=x-29,t=y-78+d*13,c=d<0?"486340":"28647a";
  poly([u,t-9,u+55,t-9,u+67,t+7*d,u+56,t+9,u,t+9],ink);
  poly([u+2,t-7,u+54,t-7,u+63,t+6*d,u+56,t+7,u+2,t+7],c);
  box(u+2,t-7,51,1,brass);
  if(d<0){
   for(let j=0;j<3;j++){
    const a=u+12+j*8;stroke(a,t+5,a+3,t-5,white,2);stroke(a+1,t-1,a-3,t-4,white);stroke(a+1,t+1,a+6,t-2,white)
   }
  } else {
   for(let j=0;j<2;j++)for(let k=0;k<26;k++)dot(u+9+k,t-2+j*4+Math.round(1.5*Math.sin(k*.56)),white);
  }
  pathline([u+43,t-d*3,u+53,t+d*3,u+48,t+d*3],white,2);stroke(u+53,t+d*3,u+52,t-d*2,white,2)
 }
 lantern(x-14,y-43,1.0);sill(x-14,y-7,28,7,"4e4949");
 // Village threshold with one half-burnt roof. Echo the split emblem before
 // players ever reach the fort. Clear of the interface and interactable flags.
 for(const u of [65,238]){
  pole(u,474,82);stroke(u,429,u+(u<100?39:-39),391,ink,6);stroke(u-1,428,u+(u<100?39:-39)-1,391,edge,2)
 }
 sill(36,385,234,8,wood);
 curve(28,385,251,37,"5e4540","7a4a38","cd8650");
 emblem(153,384,.82);
 // Guard post for the early stretch of the outpost.
 tower(597,475,102,true);stack(498,476,2,3);stack(628,476,2,3);
 save("marks")
}
ridge();ford();cellar();details();
