/*
 * 布衣天下 · 借势 / Enemy intent and party gesture sheets.
 * node art/characters/form_enemy.cjs [--proof]
 * Draw with the original cast and rig; never repack the campaign's old pages.
 * Keys: hip X, compression, lean, wrist X,Y, wrist pitch, rear & front heel X,
 * chin pitch, offhand X,Y. The sole and its shadow remain on the combat lane.
 */
'use strict';
const {cast,state,at,begin,figure,wolf,sheet,halo,trim,surface,paste,png}=require('./atelier.cjs');
const fs=require('node:fs'),path=require('node:path');
const {round:R,abs,min,max,sin,cos,PI}=Math, rad=PI/180;
const clips={
 // Losing balance after a miss is not the same as a stagger. Keep both
 // eyes open; the planted front foot carries the late weight of the swing.
 open:[[9,6,11,24,-15,13,-13,18,13,13,-20],[8,8,12,20,-13,19,-12,18,17,11,-17],
       [5,6,9,15,-16,16,-9,15,10,9,-18],[2,3,5,9,-19,15,-8,11,4,9,-20]],
 hit:[[-2,2,-7,-9,-22,27,-9,8,-16,7,-29],[-5,1,-9,-14,-28,8,-10,9,-22,4,-32],
      [-4,5,-3,-8,-20,15,-12,9,-9,7,-21],[-1,3,2,4,-20,13,-10,8,3,9,-21]],
 // Reactions start on the exact hit key. The hips and both feet remain
 // planted; load the shoulder in the direction of the blow, then catch it.
 // A cut from behind must fold the front leg, not throw the head at the hero.
 press:[[-5,7,-7,-12,-16,18,-10,8,22,4,-19],[-6,8,-4,-13,-15,25,-13,9,31,3,-18]],
 snap:[[-3,0,-9,-11,-32,-66,-10,8,-29,4,-34],[-5,-1,-11,-19,-34,-100,-11,9,-39,-2,-37]],
 drive:[[-7,3,-4,-15,-17,12,-10,8,-3,3,-25],[-8,3,-8,-20,-23,-3,-12,9,-16,1,-30]],
 rear:[ [3,3,9,14,-21,-22,-10,9,18,21,-25],[5,6,11,18,-18,-6,-9,13,28,23,-20],
        [2,5,5,9,-19,5,-9,12,13,15,-19]],
 // Hilt deflected up, then both wrists hang below the chin; don't loop
 // the initial recoil over the full three-second broken-guard clock.
 shatter:[[-4,0,-8,-13,-32,-134,-11,11,-21,9,-37],[-5,4,-4,-12,-22,-179,-13,10,-12,8,-24],
          [0,9,5,1,-16,18,-12,11,16,14,-14],[1,10,9,8,-14,17,-11,11,26,17,-13],
          [0,9,8,7,-15,14,-11,11,22,16,-14],[0,7,5,6,-18,11,-10,10,11,15,-16]],
 shield:[[0,2,3,-5,-22,-62,-10,11,-1,15,-27],[-1,4,4,-6,-24,-73,-11,12,1,18,-27],
         [-3,6,2,-9,-23,-99,-13,12,-3,13,-28],[0,6,5,-7,-22,-99,-13,12,-1,20,-27]],
 // Shape the start-ups by danger, not by armour category. The final
 // loaded key is still held, not extended, until the actual contact tick.
 ready:[[-1,2,2,5,-25,-57,-8,10,-3,10,-25],[-2,3,0,-2,-28,-93,-9,11,-5,11,-26],
        [-4,4,-3,-11,-31,-136,-11,12,-6,12,-26],[-5,5,-4,-15,-33,-156,-12,13,-5,12,-25],
        [-4,6,0,-14,-35,-147,-12,13,-3,14,-26]],
 lunge:[[-5,6,3,-10,-23,-174,-13,13,-4,12,-24],[-5,7,7,-10,-22,-172,-14,13,-2,15,-24]],
 high:[[-4,-1,-5,-9,-42,-121,-13,13,-13,4,-32],[-5,-2,-7,-11,-44,-140,-14,14,-15,4,-31]],
 wide:[[-6,5,-5,-17,-21,-185,-15,14,-2,8,-24],[-7,7,-6,-20,-22,-178,-16,16,-4,11,-24]],
 hold:[[-1,2,2,7,-24,-72,-9,9,-2,10,-22],[-2,4,3,11,-25,-76,-11,11,-1,14,-25],
       [-4,6,2,12,-23,-74,-12,13,-2,15,-24],[-5,7,4,12,-23,-70,-13,13,-3,16,-25]],
 cast:[[-1,-1,-3,12,-38,-86,-10,11,-10,13,-34],[-2,-1,-4,14,-40,-96,-11,12,-9,15,-37]],
 aim:[[0,2,1,10,-23,-15,-8,9,-1,1,-24],[0,3,3,16,-27,-9,-10,10,0,4,-26],
      [-2,4,4,18,-28,-3,-11,10,-2,2,-28],[-3,5,5,19,-27,0,-12,10,-3,3,-27]],
 loose:[[1,3,5,21,-29,0,-11,11,-2,-6,-28],[2,2,4,20,-30,-6,-11,11,-3,-9,-30],
        [0,4,3,14,-23,13,-10,9,4,2,-24],[0,2,2,11,-21,18,-8,8,1,5,-21]],
 // Following the second cut of a flurry. The second contact is timed
 // independently of the dash, so the fighter does not freeze in mid-thrust.
 again:[[4,4,5,8,-21,-18,-11,13,-4,16,-23],[1,5,3,0,-20,-29,-12,13,-5,12,-22],
        [7,4,9,22,-25,-4,-12,18,5,12,-19],[8,6,10,24,-21,8,-12,18,9,14,-18]],
 // Companion schools: bodyguard, marksman, healer, mechanism, swift melee.
 ward:[[3,5,7,10,-23,-52,-11,14,2,19,-26],[7,7,9,13,-23,-66,-13,16,4,26,-25],
       [6,6,8,15,-23,-64,-13,16,2,24,-25],[3,5,6,11,-24,-57,-12,13,1,19,-25],
       [1,3,4,7,-23,-47,-9,10,1,15,-24],[0,1,2,4,-21,-34,-8,8,0,12,-23]],
 shoot:[[-3,4,1,13,-32,-21,-10,11,-7,-1,-26],[-4,5,2,12,-36,-36,-12,12,-11,-2,-27],
        [1,3,5,21,-37,-31,-12,13,-8,-6,-29],[2,2,5,22,-34,-25,-12,13,-5,-8,-28],
        [1,3,3,16,-29,-9,-10,11,-1,0,-26],[0,1,2,11,-22,12,-8,9,0,5,-23]],
 aid:[[0,2,1,5,-23,-61,-7,8,-2,11,-24],[-1,2,-1,7,-31,-75,-8,10,-6,14,-28],
      [0,0,0,12,-36,-68,-9,11,-8,16,-31],[2,1,4,19,-32,-29,-9,12,-2,19,-26],
      [2,2,5,19,-26,-10,-9,12,4,15,-20],[1,2,3,11,-23,-26,-8,9,1,12,-22]],
 gear:[[-2,4,-1,-6,-26,-118,-9,11,-2,4,-24],[-4,3,-3,-8,-33,-135,-11,13,-7,4,-26],
       [-2,1,-1,2,-36,-85,-12,14,-4,12,-31],[6,8,11,21,-12,2,-12,16,16,24,-15],
       [5,8,9,17,-14,4,-12,15,13,19,-16],[2,3,4,11,-21,-21,-10,11,6,13,-23]],
 pierce:[[-3,4,-2,-12,-21,-161,-10,11,-3,9,-24],[-4,6,2,-11,-22,-173,-13,13,-4,11,-25],
         [8,4,11,25,-23,-7,-13,18,4,12,-24],[10,6,11,26,-19,9,-14,19,9,14,-18],
         [6,4,6,17,-20,14,-11,15,6,10,-19],[1,3,3,9,-22,-10,-9,11,2,8,-21]]
};
const list=s=>s.split(' ');
const wards=list('shield guard tugang');
const types={
  open:list('bandit archer fire brute wolf scout shield spear captain fanatic monk raider rider lancer assassin elite hammer guard duelist poqi xiongba tugang hanbao lvxiao xiangmeng liang final'),
  ready:list('bandit archer fire brute scout shield spear fanatic raider assassin poqi guard'),
  lunge:list('bandit scout shield spear fanatic captain monk raider rider lancer assassin elite hammer guard duelist poqi xiongba tugang hanbao lvxiao xiangmeng cuixuan liang final'),
  high:list('brute hammer raider xiongba tugang xiangmeng final'),
  wide:list('brute captain elite duelist poqi xiongba hanbao lvxiao xiangmeng tugang liang final'),
  hold:list('elite duelist guard hammer lvxiao liang final'),
  cast:list('fire captain healer monk frost qian hanbao cuixuan liang final'),
  shield:wards,aim:list('archer crossbow'),loose:list('archer crossbow'),
  again:list('lancer duelist lvxiao liang final')
};
const other=['1','2','3','4','5','6','7','8','9','10','11','12'];
const helpers=['ward','shoot','aid','aid','gear','shoot','pierce','ward','aid','pierce','gear','pierce'];
const pole=['spear','staff','flag'], large=['axe','twaxe','hammer','maul'], bow=['bow','crossbow'];
const contacts=['press','snap','drive','rear'];
function sprite(a,kind,n){
 const [hx,Y,lean,gx,gy,ang,rear,front,pitch,offX,offY]=clips[kind][n];
 const role=other.includes(a.id), hit=kind==='hit'||kind==='shatter'||contacts.includes(kind);
 const f=Object.assign(state(a,'idle',0),{mode:hit?'hit':'intent',n,u:n/clips[kind].length,hx,Y,lean,gx,gy,ang,pitch,
  bx:hx+lean,by:Y-29,sx:hx+lean+1,sy:Y-32,secondary:[offX,offY],
  near:[front,0],back:[rear+(a.id==='poqi'?4:0),0],hit,relax:false,
  wind:!role&&!hit&&!['open','loose','again'].includes(kind),cast:role,
  strike:['pierce','loose','again'].includes(kind)&&n>=2});
 f.swing=sin(2*PI*f.u);f.beat=cos(2*PI*f.u);
 f.tailDrift=kind==='open'?-2:hit?-1:role&&n>=2?-3:0;
 if(kind==='open'){f.leadKnee=[front-1,-9];f.trailKnee=[hx-6,-6];}
 if(kind==='press'){f.leadKnee=[front+1,-7];f.trailKnee=[hx-5,-5];}
 if(kind==='rear'){f.leadKnee=[front+3,-9];f.trailKnee=[hx-5,-8];}
 if(kind==='shatter'&&n>=2){f.trailKnee=[hx-5,-3];f.leadKnee=[hx+10,-7];}
 // Fold long robe hems over the kneeling leg, not under the sole.
 f.Y=min(Y,a.kind==='robe'?5:a.kind==='armor'?8:10);
 if(a.kind==='wolf'){
  f.run=n===0; f.wind=false;f.strike=kind==='open'&&n<2;
  f.beat=[.01,-.99,-.60,.05][n];
  begin(212,172,106,110);at(0,0,()=>wolf(a,f),kind==='open'?[9,8,3,0][n]:[-8,-12,-3,0][n]);
 }else{
  if(pole.includes(a.tool)){
   const angles={open:[9,10,7,-15],hit:[-34,-55,-41,-32],shatter:[-47,-15,7,10,9,-11],
     press:[-16,-7],snap:[-50,-68],drive:[-19,-39],rear:[-14,-2,-16],
     ready:[-58,-43,-19,-11,-8],lunge:[-4,-1],high:[-63,-43],wide:[-16,-8],
     hold:[-41,-27,-19,-12],cast:[-93,-110],shield:[-21,-18,-14,-15],again:[-4,-3,-4,4],
     ward:[-18,-8,-4,-6,-10,-16],pierce:[-24,-8,-4,6,8,-14]};
   f.ang=angles[kind]?.[n]??-48;
   f.gx-=kind==='shield'||kind==='ward'?6:4;
   if(!a.shield)f.secondary=[R(f.gx+11*cos(f.ang*rad)),R(f.gy+11*sin(f.ang*rad))];
  }
  if(bow.includes(a.tool)){
   if(kind==='hit'||contacts.includes(kind)||kind==='open'||kind==='ready'){
    f.gx=f.bx+9;f.gy=f.by+6;f.ang=hit?-18:16;
   }
   if(kind==='gear'){
    f.gx=[5,9,14,20,17,10][n];f.gy=[-23,-29,-30,-24,-22,-21][n];
    f.ang=[-12,-21,-17,5,8,6][n];
   }
   f.pull=kind==='aim'&&n>=2||kind==='shoot'&&n<2;
   if(a.tool==='crossbow')f.secondary=[f.gx-8,f.gy+2];
   if(kind==='open'||kind==='hit'||contacts.includes(kind))f.gy=min(-20,f.gy);
  }
  if(large.includes(a.tool)){
   if(kind==='shield')f.ang=[-115,-124,-144,-130][n];
   if(kind==='high')f.ang=[-113,-128][n];
   f.gy=min(f.gy,-R(12*abs(cos(f.ang*rad))+28*max(0,sin(f.ang*rad)))-2);
   if(!a.shield&&a.tool!=='twaxe')f.secondary=[R(f.gx-6*cos(f.ang*rad)),R(f.gy-6*sin(f.ang*rad))];
  }
  if(a.tool==='twin'||a.tool==='twaxe'){
   f.offAngle=kind==='open'?-9:kind==='shatter'?[-90,-57,-12,-3,-5,-8][n]:
    kind==='pierce'?[-17,-8,-41,8,-12,-31][n]:-56;
   if(a.tool==='twaxe')f.secondary[1]=min(f.secondary[1],-17);
  }
  if(kind==='aid'&&a.tool!=='pipa')f.gx+=4;
  if(a.tool==='pipa'){
   f.gx=[7,8,10,12,10,8][n];f.gy=[-18,-19,-21,-20,-19,-19][n];
   f.ang=[-67,-71,-74,-66,-63,-66][n];f.secondary=[f.gx+3,f.gy-8+(n%3)*3];
  }
  if(a.id==='1'&&kind==='ward'){f.ang=[-103,-113,-106,-97,-85,-93][n];f.gx-=12;}
  if(a.mount){
   for(const prop of ['Y','by','sy','gy'])f[prop]-=16;
   f.secondary[1]-=16;f.near=[3,-8];f.back=[-3,-10];delete f.trailKnee;delete f.leadKnee;
  }
  begin(320,252,160,168);at(0,0,()=>figure(a,f),0,a.sz);
 }
 halo();
 const tile=a.kind==='wolf'?trim(106,110):trim(160,168);
 if(a.kind!=='wolf'&&tile.dy+tile.h>4)throw Error('ground penetration '+[a.id,kind,n,tile.dy+tile.h]);
 tile.dy=2-tile.h;return tile;
}
const index={},tiles=[];
const enroll=(a,key,kind=key)=>{
 const arr=(index[a.id]??={})[key]=[];
 clips[kind].forEach((_,n)=>tiles.push({id:a.id,key,n,a:arr,t:sprite(a,kind,n)}));
};
for(const a of Object.values(cast)){
 for(const [k,users] of Object.entries(types))if(users.includes(a.id))enroll(a,k);
 if((!a.boss&&types.open.includes(a.id))||['crossbow','healer','frost'].includes(a.id))enroll(a,'hit');
 if(a.boss||list('brute shield spear captain monk raider rider lancer assassin elite hammer guard duelist').includes(a.id))enroll(a,'shatter');
}
other.forEach((id,i)=>enroll(cast[id],'assist',helpers[i]));
// A fourth page for the new cels leaves all original atlas offsets intact.
const core=tiles.length;
for(const a of Object.values(cast))if(index[a.id]?.hit&&a.kind!=='wolf'){
 for(const k of contacts)enroll(a,k);
}
const pages=[];
for (const chunk of [tiles.slice(0,core),tiles.slice(core)]) {
 let page;
 for(const {t,a,n} of chunk.sort((p,q)=>q.t.h-p.t.h)){
 if(!page||page.x+t.w+2>1024){
  if(!page||page.y+page.h+t.h+4>1024){
   page={data:surface(1024,1024),x:2,y:2,h:0,tag:'form_foe_'+pages.length};pages.push(page);
  }else{page.y+=page.h+2;page.x=2;page.h=0;}
 }
 paste(page.data,t,page.x,page.y);a[n]=[page.tag,page.x,page.y,t.w,t.h,t.dx,t.dy];
 page.x+=t.w+2;page.h=max(t.h,page.h);
 }
}
for(const p of pages){p.data.h=p.y+p.h+2;png(p.data,path.join(__dirname,p.tag+'.png'));}
fs.writeFileSync(path.join(__dirname,'form_foe.json'),JSON.stringify(index)+'\n');
console.log(Object.keys(index).length+' actors, '+tiles.length+' poses, '+pages.length+' pages.');
if(process.argv.includes('--proof')){
 const frames=['bandit','brute','spear','shield','fanatic','archer','rider','frost','monk','assassin'];
 const contact=frames.flatMap(id=>contacts.flatMap(key=>tiles.filter(t=>t.id===id&&t.key===key).map(t=>t.t)));
 sheet(contact,9,110,83,2,'/tmp/buyi-foe-contact.png',[0x654949ff,0x846154ff]);
 const show=(name,rows,w,h)=>{
  const seq=rows.flatMap(([id,clip])=>Array.from({length:6},(_,i)=>tiles.find(t=>t.id===id&&t.key===clip&&t.n===min(i,index[id][clip].length-1)).t));
  sheet(seq,6,w,h,2,'/tmp/buyi-foe-'+name+'.png',[0x654949ff,0x846154ff]);
 };
 show('proof',[['bandit','ready'],['bandit','open'],['shield','shield'],['shield','shatter'],['guard','hit'],['elite','hold'],['xiongba','high'],['final','open']],144,108);
 show('allies',other.map(id=>[id,'assist']),148,90);
}
