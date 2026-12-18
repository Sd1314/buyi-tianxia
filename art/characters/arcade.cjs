/*
 * 布衣天下 · 街机篇 / 轻身、回锋、追空、坠地与敌势
 *
 * Original offline animation keys. Uses the same clothes, ink, eye line,
 * proportions, clasps and portraits as the story cast. No runtime path drawing.
 * Build with node atelier.cjs / inspect with node atelier.cjs --arcade-proof.
 *
 * Coordinates are native pixels. Each key lists: hip X, compression, lean,
 * grip X,Y, grip angle, trailing foot X,Y, leading foot X,Y, expression pitch,
 * scarf lag, optional offset-hand X,Y. In the air the ground anchor stays at
 * zero; elevation comes from combat simulation, never a baked animation curve.
 */
'use strict';

module.exports = ({cast,begin,at,state,figure,wolf,trim,halo,draw,sheet}) => {
 const {round,cos,sin,PI,min,max,abs}=Math, rad=PI/180;
 const heroIds=['hero','hero_spear','hero_heavy','hero_bow'];
 const foes='bandit archer fire brute wolf scout shield spear crossbow captain healer fanatic monk raider rider lancer frost assassin elite hammer banner guard duelist'.split(' ');
 const generals=Object.keys(cast).filter(k=>cast[k].boss);
 const groups=[heroIds,foes,generals];
 const heroKeys={
  // Charged launch: wind the shoulder, stay grounded through the rising arc.
  heavy:[
   [-5,6,-4,-13,-25,-165,-13,0,12,0,-5,2,6,-22],
   [-4,8, 1,-12,-17,-192,-15,0,14,0,-3,7,8,-22],
   [ 2,9, 9, 10,-12,  30,-16,0,15,0, 7,3,16,-21],
   [10,5,10, 27,-23,  -8,-16,0,20,0, 3,0,1,-23],
   [ 9,1, 5, 23,-34, -42,-13,0,19,0,-7,6,1,-19],
   [ 6,0, 2, 19,-39, -74, -9,0,17,0,-8,10,1,-21],
   [ 3,2, 3, 14,-28, -42, -8,0,12,0, 1,6,9,-23],
   [ 1,2, 3, 11,-21, -14, -7,0,10,0, 2,3,12,-21]
  ],
  // Start low on the outside of the previous cut. Release on key 3. Lift
  // the leading knee, then let the cloth travel on after the wrist stops.
  attack4:[
   [-4,6,-1,-10,-16,158,-14,0,12,0,-3,6,9,-21],
   [-3,9,5,-3,-12,172,-14,0,14,0,6,1,13,-19],
   [ 3,7,8,14,-12,26,-13,0,17,0,7,-1,-4,-21],
   [ 8,2,6,22,-27,-11,-12,0,15,-2,-6,3,-1,-25],
   [ 7,-2,2,21,-39,-53,-7,0,12,-9,-10,9,-3,-23],
   [ 5,-1,0,18,-39,-81,-5,0,11,-6,-9,12,-3,-24],
   [ 2,2,3,12,-24,-32,-7,0,10,0,2,4,14,-20]
  ],
  jump:[
   [0, 5,6,-6,-19,168,-11, 0,11, 0,-5, 6,16,-23],
   [1,-1,5,-8,-23,153, -7, 0,12,-8,-8,13,17,-31],
   [1,-2,5,-8,-24,160,-13,-3,12,-9,-5,10,18,-30],
   [0, 0,6,-9,-20,176,-15,-5,14,-10, 4, 5,18,-27],
   [0, 1,6,-7,-19,184,-14,-6,14,-8, 7, 1,17,-24],
   [2, 0,7,-5,-20,197,-12,-6,13,-6,12,-3,19,-19],
   [1,-1,5, 1,-20,166, -8,-3,11,-1, 9,-6,16,-20]
  ],
  // A short, low-horizon pursuit, distinct from the grounded backswing.
  air_attack1:[
   [ 0,1,-3,-11,-29,-148, -9,-8,10,-11,-4,3,12,-24],
   [ 1,0, 5,  1,-37,-104,-12,-7,12,-8, 2,2,13,-19],
   [ 6,2, 8, 24,-27,   1,-14,-7,17,-9, 6,0,-2,-25],
   [ 6,3, 9, 22,-23,  19,-14,-6,16,-8, 9,-2,0,-28],
   [ 3,2, 6, 15,-22,  21,-11,-5,12,-7, 6,0,2,-28]
  ],
  // Dive: curl, unfold, hit low, drive the knees down before touching dirt.
  air_attack2:[
   [-1,1,-4, -9,-34,-139, -7,-10,10,-10, 6, 3,10,-28],
   [ 1,0, 1,  6,-42, -78,-10,-10,12,-12,10, 1,12,-30],
   [ 5,1,11, 24,-23,  38,-14,-8,12,-6,14,-3,-2,-30],
   [ 6,1,12, 20,-20,  55,-14,-6,12,-5,16,-6,-1,-25],
   [ 4,2,10, 16,-21,  64,-12,-3,10,-1,15,-5, 1,-28]
  ],
  land:[
   [ 5,8, 9,16,-12,22,-15,0,16,0,18,-5,22,-13],
   [ 2,6, 7,14,-15,20,-12,0,14,0,10, 2,19,-16],
   [ 1,3, 5, 9,-18,23, -9,0,11,0, 4, 8,14,-19]
  ],
  // Full-qi cut is wound across the hips, unreels into a low, wide release
  // and turns the hand over. Its fourth key meets the actual damage clock.
  flourish:[
   [ 0,2,1, 11,-24,-58,-9,0,10,0,-2,5, 9,-24],
   [-3,4,-3,-8,-29,-134,-11,0,12,0,-6,1, 8,-24],
   [-5,6,-5,-16,-25,-170,-13,0,14,0,-8,4, 4,-22],
   [-4,8,-4,-15,-16,-193,-13,0,14,0,-4,9, 6,-22],
   [ 8,3,10, 27,-28,-5,-16,0,20,0,5,-2, 1,-20],
   [11,7,12, 27,-17,19,-17,0,22,0,9,-4, 6,-24],
   [ 8,5,10, 21,-23,-3,-12,0,20,0,7,0, 4,-22],
   [ 5,2, 5, 14,-30,-66,-10,0,15,0,0,3, 7,-22],
   [ 1,2, 3, 10,-21,-31,-8,0,10,0,-2,6,11,-22]
  ]
 };
 const spearKeys={
  heavy:[[-15,-24,-4],[-10,-16,8],[-1,-13,10],[19,-20,-7],[14,-29,-28],[9,-31,-43],[6,-22,-26],[5,-21,-15]],
  attack4:[[-10,-16,11],[-9,-13,9],[0,-13,10],[15,-24,-8],[11,-30,-31],[8,-29,-44],[6,-20,-12]],
  jump:[[-4,-18,-14],[-7,-22,-9],[-8,-22,1],[-8,-21,7],[-8,-20,10],[-5,-21,17],[-4,-22,21]],
  air_attack1:[[-14,-26,8],[-5,-25,0],[17,-26,1],[16,-25,7],[6,-23,8]],
  air_attack2:[[-11,-25,-13],[-1,-29,9],[11,-29,28],[12,-33,34],[11,-35,39]],
  land:[[6,-15,13],[5,-17,9],[5,-19,-9]],
  flourish:[[-2,-20,-32],[-8,-23,-18],[-13,-23,0],[-12,-17,10],[17,-26,0],[19,-17,14],[10,-24,-9],[3,-26,-46],[3,-21,-65]]
 };
 const bowKeys={
  attack4:[13,8,-9,-19,-24,-12,4],jump:[18,31,32,26,20,18,9],
  air_attack1:[-65,-6,69,96,135],air_attack2:[-49,17,111,135,151],
  land:[37,27,17],flourish:[6,-13,-20,-30,-36,-30,-17,0,15]
 };
 const impact={heavy:3,attack4:3,air_attack1:2,air_attack2:2,flourish:4};
 const long=['spear','staff','flag'], heavy=['axe','maul','twaxe'];
 function anatomy(a,key,n,count){
  let [hx,Y,lean,gx,gy,ang,bx,by,nx,ny,pitch,tailDrift,ox,oy]=key;
  if(a.bend){lean+=a.bend;Y+=2}
  const u=n/count,base=state(a,'idle',0);
  const f=Object.assign(base,{mode:'arcade',n,u,beat:cos(2*PI*u),swing:sin(2*PI*u),hx,Y,lean,gx,gy,ang,
    back:[bx+(a.id==='poqi'?4:0),by],near:[nx,ny],pitch,tailDrift,bx:hx+lean,by:Y-29,
    sx:hx+lean+1,sy:Y-32,secondary:[ox??hx+lean+8,oy??Y-21]});
  if(a.mount){
   for(const id of ['Y','by','sy','gy'])f[id]-=16;
   f.secondary[1]-=16;f.near=[3,-8];f.back=[-3,-10];
  }
  return f;
 }
 function bothHands(f,dist=11){
  f.secondary=[round(f.gx+dist*cos(f.ang*rad)),round(f.gy+dist*sin(f.ang*rad))];
 }
 function render(a,f,tilt=0,sink=0){
  begin(348,294,174,189);
  if(a.kind==='wolf'){
   at(0,-14+sink,()=>at(0,14,()=>wolf(a,f)),tilt,a.sz);
  }else{
   at(0,-18*a.sz+sink,()=>at(0,18,()=>figure(a,f)),tilt,a.sz);
  }
  halo();
  const t=trim(174,189);
  // Broken gear, tassels and capes must not dip below the foot plane.
  if(t.dy+t.h>2||f.grounded)t.dy=2-t.h;
  return t;
 }
 function heroPose(a,mode,n){
  const set=heroKeys[mode],f=anatomy(a,set[n],n,set.length);
  f.strike=mode in impact;
  f.air=mode==='jump'||mode.startsWith('air_');
  if(f.air){
   f.leadKnee=[f.hx+10+min(3,n),f.near[1] < -7 ? f.Y-18 : f.Y-13];
   if(f.near[1]>=-3)f.leadKnee[1]=f.Y-9;
   f.trailKnee=[f.hx-4,f.Y-7+(f.back[1]<-7?-2:0)];
  }
  if(mode==='attack4'&&n>=3&&n<6)f.leadKnee=[f.hx+9,f.Y-(n===3?10:16)];
  if(a.tool==='spear'){
   [f.gx,f.gy,f.ang]=spearKeys[mode][n];
   bothHands(f,12);
  }else if(a.tool==='bow'&&mode.startsWith('air_')){
   // Both airborne actions hit in melee, even in the ranged school.
   // Rotate the bow's limb through contact; never nock a phantom arrow.
   f.ang=bowKeys[mode][n];f.pull=false;
   if(n>=2)f.gx+=3;
  }else if(a.tool==='bow'){
   f.ang=bowKeys[mode][n];
   f.pull=f.strike&&n<impact[mode];
   f.gx=f.bx+(f.strike?15:9);
   f.gy=min(-18,round(f.by+(f.strike?0:5)+11*sin(f.ang*rad)));
   f.secondary=f.strike?[f.bx+(f.pull?0:-8),f.by-1]:[f.bx-5,f.by+7];
  }else if(a.tool==='axe'){
   // Leave enough room under the hand for the broad iron head at contact.
   f.gy=min(f.gy,-round(11*abs(cos(f.ang*rad))+26*max(0,sin(f.ang*rad)))-1);
   if(mode!=='jump')bothHands(f,-6);
  }
  return render(a,f);
 }

 // Opponents retain the same hair, colour code, equipment and proportions
 // while being lifted. Legs are first dragged, then overtake the shoulders.
 const flight=[
  [-1,1,-6,-11,-21,13,-11,0,10,-2,-15, 1, 8,-30],
  [-2,0,-8,-12,-23,28,-10,-4,13,-1,-17,4, 9,-32],
  [-1,1,-5,-11,-26,49, -6,-8,12,-4,-12,4,13,-34],
  [ 1,0,-3, -7,-26,64, -5,-8,10,-5, -4,2,13,-30],
  [ 2,0, 0, -3,-22,73, -4,-6, 9,-3,  6,0,10,-24],
  [ 1,2, 1, -3,-17,87, -1,-3, 7,-1, 12,-2,9,-17]
 ];
 const getup=[
  [0,4,0,-4,-15,90,-3,-3,5,-1,16,0,8,-21],
  [0,6,6, 1,-17,72,-5,-4,7,-3,19,0,10,-15],
  [0,8,9,11,-12,14,-8,0,11,-1,21,2,15,-12],
  [1,4,6, 9,-18,20,-8,0,9,0,  9,1,14,-18]
 ];
 function recoil(a,landing,n){
  const keys=landing?getup:flight,f=anatomy(a,keys[n],n,keys.length);
  let tilt=(landing?[-88,-48,-8,0]:[-13,-30,-47,-63,-74,-83])[n];
  f.hit=!landing||n<2;f.grounded=landing;
  if(a.mount){
   // The horse balks and settles rather than turning upside down.
   tilt=(landing?[-6,-2,3,0]:[-6,-13,-18,-14,-8,-5])[n];
   f.gy=f.by+5;f.gx=f.bx+5;f.ang=-7;bothHands(f);
   return render(a,f,tilt);
  }
  if(a.kind==='wolf'){
   f.hit=true;f.dead=landing&&n<2;
   f.run=!landing;tilt=(landing?[14,7,3,0]:[-12,-24,-28,-10,3,13])[n];
   return render(a,f,tilt);
  }
  if(a.cape||a.sash||a.tail)f.air=!landing;
  if(!landing||n<2){
   f.leadKnee=[f.hx+9,f.Y-11];f.trailKnee=[f.hx+3,f.Y-8];
   f.offAngle=80;
  }
  if(a.tool==='bow')f.ang=landing?[10,22,29,14][n]:[30,25,20,15,11,9][n];
  if(long.includes(a.tool)){
   f.ang=landing?[90,63,12,-31][n]:[-1,18,38,62,73,80][n];
   if(a.tool==='flag')f.ang-=180;
   if(!a.shield)bothHands(f);
  }
  return render(a,f,tilt);
 }

 // Different kinds of danger have different silhouettes, not only a tint.
 // Each pose tuple is a 4-key telegraph followed by contact and 2 recoveries.
 const cues={
  rush:[
   [ 0,2, 3, 2,-22,-29,-10,0, 9,0, 0,0],[-2,4,5,-5,-20,-6,-12,0,11,0,-4,1],
   [-4,6, 7,-9,-20,  5,-14,0,12,0,-6,1],[-5,7,8,-9,-19, 5,-15,0,13,0,-7,0],
   [ 8,2,10,23,-25, -4,-16,-5,16,0,3,-2],[9,1,9,24,-22,1,-11,-8,18,0,4,-1],
   [ 4,3, 6,15,-22,-10,-11,0,12,0,7,0]
  ],
  wall:[
   [-1,1, 0, 1,-24,-66,-10,0,8,0,-4,1,10,-26],[-2,3,-1,-5,-27,-86,-11,0,9,0,-6,1,9,-26],
   [-3,4,-1,-8,-28,-118,-12,0,12,0,-8,1,10,-25],[-4,5,1,-10,-29,-134,-13,0,13,0,-6,1,12,-25],
   [ 8,5, 9,12,-20,-42,-14,0,18,0,3,-2,28,-23],[7,4,8,13,-19,-55,-12,0,16,0,2,0,25,-23],
   [ 4,3, 5,10,-22,-68,-11,0,13,0,2,1,19,-23]
  ],
  smash:[
   [0,2,1,1,-24,-84,-9,0,10,0,-7,0],[-1,1,-1,-4,-32,-104,-11,0,12,0,-9,1],
   [-3,0,-4,-7,-38,-118,-12,0,14,0,-12,1],[-4,-2,-5,-9,-42,-127,-13,0,14,0,-11,0],
   [9,8,12,26,-14,  9,-15,0,19,0,18,-3],[8,9,12,22,-13,9,-14,0,19,0,16,0],
   [4,6,8,15,-19,-2,-12,0,15,0,12,1]
  ],
  sweep:[
   [1,2, 3, 7,-22, 10,-10,0,10,0,-2,2],[-1,3,0,-5,-23,-165,-12,0,12,0,-4,1],
   [-4,5,-2,-12,-23,-177,-14,0,13,0,-5,0],[-5,6,-4,-16,-22,-184,-15,0,14,0,-3,0],
   [9,3,10,25,-24, 0,-14,0,19,0,8,-2],[8,5, 9,20,-16,13,-13,0,16,0,9,0],
   [3,3, 6,12,-17,16,-11,0,11,0,4,1]
  ],
  chant:[
   [0,2,1, 6,-22,-63,-8,0, 8,0,-2,0,9,-24],[0,1,-1,8,-27,-79,-9,0,9,0,-5,0,10,-27],
   [0,0,-3,9,-34,-88,-9,0,10,0,-8,0,10,-31],[-1,-1,-3,10,-38,-96,-10,0,10,0,-11,1,11,-36],
   [4,2,5,19,-28,-23,-11,0,13,0,6,1,17,-24],[3,3,4,17,-24,-11,-11,0,12,0,7,1,15,-21],
   [1,2,2,10,-23,-50,-10,0,10,0,2,0,11,-21]
  ]
 };
 const users={
  rush:'bandit scout spear captain fanatic monk raider rider lancer assassin elite guard duelist poqi xiongba hanbao lvxiao xiangmeng cuixuan liang final',
  wall:'shield guard tugang hammer',
  smash:'brute hammer xiongba tugang xiangmeng',
  sweep:'brute captain elite duelist poqi xiongba hanbao lvxiao xiangmeng liang final',
  chant:'fire captain healer monk frost banner qian hanbao cuixuan liang final'
 };
 function telegraph(a,kind,n){
  const f=anatomy(a,cues[kind][n],n,7);
  f.wind=n<4;f.strike=n>=4;
  if(long.includes(a.tool)){
   if(a.tool==='flag')f.ang=[-75,-84,-96,-103,-63,-67,-84][n];
   else if(kind==='rush'){f.ang=[-29,-8,-3,1,-5,-2,1][n];f.gx-=5}
   else if(kind==='wall')f.ang=[-40,-36,-32,-27,-14,-20,-31][n];
   else if(kind==='sweep')f.ang=[8,-11,-18,-26,0,8,11][n];
   if(!a.shield)bothHands(f);
  }
  if(heavy.includes(a.tool)){
   if(!a.shield&&a.tool!=='twaxe')bothHands(f,-6);
   if(a.tool==='twaxe')f.offAngle=[-54,-78,-93,-95,34,24,2][n];
  }
  if(a.shield&&kind!=='wall')f.secondary=[f.bx+8,f.by+5];
  if(a.tool==='twin')f.offAngle=[-13,2,7,14,-24,-12,-27][n];
  return render(a,f);
 }
 function sequence(n,fn){return Array.from({length:n},(_,i)=>fn(i))}
 function actions(a){
  const out={};
  if(heroIds.includes(a.id)){
   for(const [key,poses] of Object.entries(heroKeys)){
    if(key==='heavy'&&a.tool==='bow')continue;
    out[key]=sequence(poses.length,n=>heroPose(a,key,n));
   }
   return out;
  }
  out.launched=sequence(flight.length,n=>recoil(a,false,n));
  out.land=sequence(getup.length,n=>recoil(a,true,n));
  out.collapse=[out.launched[0],out.launched[1],out.launched[3],out.launched[5],out.land[0]];
  for(const [kind,list] of Object.entries(users))if(list.split(' ').includes(a.id)){
   const seq=sequence(7,n=>telegraph(a,kind,n));
   out['tell_'+kind]=seq.slice(0,4);
   out['release_'+kind]=seq.slice(4);
  }
  return out;
 }
 function proof(){
  const bg=[0x594852ff,0x816c61ff],d=[];
  for(const id of heroIds){
   const moves=actions(cast[id]);
   for(const key of ['attack4','jump','air_attack1','air_attack2','land','flourish']){
    const a=moves[key];
    d.push(...sequence(9,n=>a[min(n,a.length-1)]))
   }
  }
  sheet(d,9,158,100,2,'/tmp/buyi-arcade-hero.png',bg);
  const ko=[],warning=[];
  for(const id of ['bandit','spear','brute','shield','archer','rider','wolf','xiongba','hanbao','final']){
   const a=actions(cast[id]);
   ko.push(...a.launched,...a.land);
   const kt=Object.keys(a).find(x=>x.startsWith('tell_'));
   if(kt)warning.push(...a[kt],...a[kt.replace('tell_','release_')]);
  }
  sheet(ko,10,144,114,2,'/tmp/buyi-arcade-fall.png',bg);
  sheet(warning,7,190,145,2,'/tmp/buyi-arcade-alert.png',bg);
 }
 return {groups,actions,proof};
};
