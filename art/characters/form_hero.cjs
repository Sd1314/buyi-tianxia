/*
 * 布衣天下 · 陈野 | 四路衔招
 * Generate just the hero extension: node art/characters/form_hero.cjs
 * Add "--proof /some/dir" for an eleven-column contact sheet.
 * No downloads. Reuse the same character, garments, ink and native pixel grid.
 */
'use strict';
const fs=require('node:fs'),path=require('node:path');
const {cast,state,at,begin,backcloth,leg,body,arm,head,weapon,fist,halo,trim,
       surface,paste,png,cut,L,P,B,p,strip}=require('./atelier.cjs');
const {round:r,cos,sin,PI}=Math,D=PI/180;
const [ink,brass,wood,gold,buff,ice,red,ivory]=strip('241e2a 814535 b56b43 e5ab51 fcdc94 f6f4c6 bc4132 e9d4a1');
const chains=require('./chain_hero.cjs');
const arms=['blade','spear','heavy','bow'];
const contact={blade:3,spear:3,heavy:5,bow:4};
const key=w=>w==='blade'?'hero':'hero_'+w;
// Root motion belongs to battle.gd. All values below are relative to the heel.
// pelvis x / compression / lean; grip x,y / angle; far and near boot x,y;
// pitch / scarf delay. Last pair: loose fist or knee (two-handed positions
// use the shaft itself to constrain the other hand). Bow uses draw length.
const forms={
  // 燕回身: wind across the breast, reverse the shoulder, turn the hips
  // and lead foot back through, let the wrist lap the waist on recoil.
  blade:[
    [-2,4,-1, -2,-25,-141, -10, 0, 12, 0,-4, 9, 10,-19],
    [-4,6,-4,-17,-24,-157, -12, 0,  5,-4,-5, 1,  3,-20],
    [-3,8, 0,-12,-15, 172, -13, 0,  7,-4, 6,-3, 10,-27],
    [ 7,5, 9, 27,-20,  -1, -12, 0, 18, 0, 7,-6,  1,-24],
    [ 9,5, 9, 28,-24, -10, -12,-2, 18, 0, 1,-5,  1,-24],
    [ 9,4, 6, 21,-24, -21,  -6,-5, 18, 0,-4, 0, -2,-21],
    [ 7,4, 3,  5,-22,-166,  -4,-4, 16, 0,-4, 6, 23,-24],
    [ 4,5, 1, -9,-19, 169,  -7, 0, 14, 0, 0,11, 20,-23],
    [ 1,5, 3, -8,-16, 163, -10, 0, 12, 0, 1, 9, 16,-23],
    [ 0,3, 4,  1,-16,  44, -10, 0,  8,-2, 2, 6, 14,-22],
    [ 0,1, 2,  6,-20,  30,  -8, 0,  7, 0, 0, 1, 11,-21]
  ],
  // 挑云势: set the butt behind the waist, plant the forward boot and
  // raise the tip before extending the legs into the jump-cancel window.
  spear:[
    [-4, 4,-2, -9,-24,  6, -13, 0,  8,-2, -3, 7],
    [-4, 7, 3, -9,-17, 13, -14, 0, 15,-5,  6, 3],
    [ 3, 8, 8,  4,-14,  9, -15, 0, 21, 0, 10, 0],
    [10, 6,10, 14,-21,-17, -15, 0, 23, 0, -1,-4],
    [11, 3, 8, 14,-24,-30, -14,-2, 23, 0, -6,-1],
    [ 8,-1, 4, 11,-25,-49,  -9,-3, 20, 0,-11, 4],
    [ 5,-2, 0,  8,-26,-63,  -7, 0, 14,-6,-13, 9],
    [ 4, 0, 0,  7,-26,-69,  -7, 0, 12,-5,-10,11],
    [ 2, 3, 2,  7,-23,-54,  -7, 0, 10, 0, -4, 8],
    [ 1, 2, 3,  6,-20,-59,  -7, 0, 10, 0, -1, 6],
    [ 0, 1, 2,  5,-20,-72,  -7, 0,  8, 0,  0, 2]
  ],
  // 震关落: show the load, bring the iron high, then fold through contact.
  // The right blade of the head touches dirt; the feet never move up with it.
  heavy:[
    [-3, 5,-3, -9,-25,-152, -11, 0, 11, 0, -2, 6],
    [-5, 6,-5,-13,-27,-145, -13, 0, 11, 0, -8, 9],
    [-5, 2,-5,-16,-36,-115, -13, 0,  8,-5, -9,12],
    [-2,-2,-4,-10,-44, -94, -13, 0, 11,-8,-10,12],
    [ 3, 0, 4, 18,-35, -49, -15, 0, 17,-5, -3, 5],
    [ 8, 8,10, 23,-18,  18, -15, 0, 20, 0, 15,-7],
    [ 9, 9,10, 24,-17,  16, -15, 0, 20, 0, 17,-6],
    [ 8, 8, 9, 22,-17,  13, -15, 0, 20, 0, 13, 0],
    [ 6, 6, 6, 16,-19,   0, -13, 0, 17, 0,  6, 6],
    [ 2, 3, 1, 12,-25, -54, -10, 0, 11,-2, -4, 8],
    [ 0, 1, 1, -4,-27,-114,  -7, 0,  8, 0, -2, 4]
  ],
  // 退雁分翎: rearward step, draw three feathers together, loose once,
  // leave the front hand extended while the string settles.
  bow:[
    [ 1, 4, 3, 15,-23, 13,  -8, 0, 14, 0, 3, 6,  5],
    [-2, 2, 0, 12,-28, -6, -14,-6, 15, 0,-1, 8, 10],
    [-5, 0,-1, 11,-32, -9, -19, 0, 11,-6,-6,10, 15],
    [-5, 3,-2, 11,-30, -4, -18, 0, 12,-4,-3, 6, 20],
    [-5, 5, 0, 14,-28, -2, -18, 0, 14, 0,-2, 2,  2],
    [-6, 5,-2, 11,-29, -8, -18, 0, 14, 0,-5,-1,  6],
    [-6, 4,-2, 10,-31,-12, -18, 0, 14, 0,-5,-2,  3],
    [-5, 3, 0, 12,-30, -6, -17, 0, 13, 0,-2, 1,  4],
    [-3, 3, 1, 13,-28,  2, -13, 0, 12,-2, 1, 4,  4],
    [-2, 2, 2, 12,-25, 11, -10, 0,  9,-2, 1, 6,  4],
    [ 0, 1, 2, 11,-22, 16,  -8, 0,  7, 0, 0, 3,  4]
  ]
};
// Directional nock and bow recoil must meet the same frame as the fan event.
// No projectile is baked into a post-contact key. VFX owns travel and impact.
function fan(f){
  const draw=f.draw;
  at(f.gx,f.gy,()=>{
    L(ivory,-4,-17,-draw,0,-4,17);
    const stave=[-4,-17,1,-12,4,-6,3,0,4,6,1,12,-4,17];
    cut(ink,4,...stave);cut(brass,2,...stave);L(gold,...stave);
    p(buff,-4,-17);p(buff,-4,17);B(wood,0,-4,4,8);
    if(f.wind){
      for(const slope of (f.nocks||[-1,1,0])){
        const tip=slope*(f.n+3);
        L(ink,-draw,-1,18,tip-1);
        L(slope===0?buff:ivory,-draw,0,18,tip);
        P(ice,15,tip-2,21,tip,15,tip+2);
        p(gold,16,tip);
      }
      cut(red,2,-draw-3,-2,-draw+2,0,-draw-3,2);
    }
  },f.ang);
}
function featured(w,n){
  const [hx,Y,lean,gx,gy,ang,x1,y1,x2,y2,pitch,tailDrift,auxX,auxY]=forms[w][n];
  const a=cast[key(w)], bx=hx+lean, by=Y-29,u=n/forms[w].length;
  const f={...state(a,'idle',0),mode:'form',n,u,beat:cos(2*PI*u),swing:sin(2*PI*u),
      hx,Y,lean,bx,by,sx:bx+1,sy:by-3,gx,gy,ang,back:[x1,y1],near:[x2,y2],
      pitch,tailDrift,secondary:[auxX,auxY],strike:n<9,wind:n<contact[w],relax:false};
  if(w==='spear'||w==='heavy'){
    const sep=w==='spear'?14:8;
    f.secondary=[gx+r(sep*cos(ang*D)),gy+r(sep*sin(ang*D))];
    if(w==='spear'&&n>=2&&n<=5){
      f.leadKnee=[x2+2,-10]; f.trailKnee=[hx-10,-6];
    }
    if(w==='heavy'&&n>=5&&n<=7){
      f.leadKnee=[x2+2,-10]; f.trailKnee=[-4,-4];
    }
    if(y2<-4) f.leadKnee=[hx+10,-17];
  }
  if(w==='bow'){
    f.draw=auxX;
    f.secondary=n<contact.bow?[gx-r(auxX*cos(ang*D)),gy-r(auxX*sin(ang*D))]:
      [[-16,-29],[-20,-28],[-21,-28],[-17,-25],[-12,-21],[-7,-20],[-2,-20]][n-contact.bow];
    if(n===2||n===3) f.leadKnee=[hx+12,-15];
  }
  return f;
}
// A second pass on far grips fixes the old sprites' invisible support hand.
// When he turns, let the face and planted hips lead rather than mirroring
// the whole strip, which would put the near foot on the wrong side.
function paint(a,f){
  const [fx,fy]=f.secondary;
  const drawing=a.tool==='bow'&&(f.mode==='form'||f.nocks);
  const turning=a.tool==='blade'&&f.mode==='form'&&f.n===1;
  begin(224,148,106,110);
  backcloth(a,f);
  leg(a,f,f.back,false); leg(a,f,f.near,true);
  arm(a,f,false);fist(a,fx,fy);body(a,f);
  at(f.sx,f.sy,()=>head(a,f,f.swing),f.pitch,turning?-1:1,1);
  arm(a,f,true);
  if(drawing) fan(f);else weapon(a,f);
  if(a.tool==='spear'||a.tool==='axe'||drawing) fist(a,fx,fy);
  fist(a,f.gx,f.gy);
  halo();
  const tile=trim(106,110);
  if(tile.h+tile.dy!==2)throw Error('Heel drift: '+[a.id,f.mode,f.n,tile.h+tile.dy]);
  return tile;
}
// Each boot bears weight for four frames, travelling ~9px per key at ground
// speed. The raised knee leads the toe on its return, not the reverse.
function jog(w,n){
  const a=cast[key(w)],f=state(a,'run',n);
  const phase=[[14,0,14,-9],[5,0,9,-9],[-4,0,4,-9],[-13,0,-3,-8],
      [-16,-4,-4,-9],[-10,-8,1,-12],[2,-8,9,-15],[12,-5,14,-13]];
  const place=i=>phase[i].slice(0,2),knee=i=>phase[i].slice(2);
  const j=(n+4)%8;
  f.near=place(n); f.back=place(j); f.leadKnee=knee(n); f.trailKnee=knee(j);
  f.Y=[1,2,0,-1][n%4];f.bx=f.lean=w==='heavy'?4:6;
  f.by=f.Y-29; f.sx=f.bx+1;f.sy=f.by-3; f.pitch=[5,7,5,4][n%4];
  f.tailDrift=[-1,0,2,3][n%4];const pulse=r(2*f.beat);
  if(w==='blade'){
    f.gx=-5-r(6*f.beat); f.gy=f.by+7-pulse; f.ang=164+4*pulse;
    f.secondary=[f.bx+6+3*pulse,f.by+5-pulse];
  }else if(w==='bow'){
    f.gx=f.bx+8-pulse; f.gy=f.by+5; f.ang=18+3*pulse; f.pull=false;
    f.secondary=[f.bx+2+3*pulse,f.by+6-pulse];
  }else{
    f.gx=w==='spear'?-1-pulse:-5;f.gy=f.by+(w==='spear'?7:2);
    f.ang=w==='spear'?-13+2*pulse:-126+2*pulse;
    const grasp=w==='spear'?14:7;
    f.secondary=[f.gx+r(grasp*cos(f.ang*D)),f.gy+r(grasp*sin(f.ang*D))];
  }
  return f;
}
// Two distinct beats: first the boots arrive, then the shoulder follows.
function settle(w,n){
  const f=state(cast[key(w)],'idle',0);
  const [hx,Y,lean,pitch,drift]=[[4,5,9,12,-4],[4,8,10,17,-1],[2,5,6,9,7],[1,2,3,2,9]][n];
  const bx=hx+lean,by=Y-29;
  const grips={
    blade:[[18,-16,20],[20,-13,16],[14,-16,19],[9,-19,24]],
    spear:[[8,-18,9],[7,-15,6],[6,-17,-14],[5,-19,-42]],
    heavy:[[19,-21,-28],[20,-18,-12],[14,-20,-24],[12,-24,-51]],
    bow:[[23,-20,27],[23,-18,24],[18,-21,22],[14,-22,18]]
  };
  const [gx,gy,ang]=grips[w][n];
  Object.assign(f,{mode:'land',n,hx,Y,lean,bx,by,sx:bx+1,sy:by-3,gx,gy,ang,pitch,tailDrift:drift,
       beat:0,swing:0,back:[-12+n,0],near:[16-n*2,0],leadKnee:[19-n*3,-10],trailKnee:[-3,-6],
       secondary:[bx+(w==='bow'?-5:8),by+6],pull:false,air:n<3});
  if(w==='spear'||w==='heavy'){
    const grasp=w==='spear'?14:8;
    f.secondary=[gx+r(grasp*cos(ang*D)),gy+r(grasp*sin(ang*D))];
  }
  return f;
}

const rows={},idx={},tiles=[];
for(const w of arms){
  const actor=cast[key(w)],meta=idx[key(w)]={form_contact:contact[w]};
  rows[w]={};
  chains(actor,w,paint).forEach((keys,stage)=>{
    const pose='attack'+(stage+1),strip=meta[pose]=[];
    rows[w][pose]=keys;
    keys.forEach((tile,i)=>tiles.push({tile,strip,i}));
  });
  for(const [pose,maker,n] of [['form',featured,forms[w].length],['run',jog,8],['land',settle,4]]){
    const strip=meta[pose]=[],row=rows[w][pose]=[];
    for(let i=0;i<n;i++){
      const tile=paint(actor,maker(w,i));
      tiles.push({tile,strip,i});row.push(tile);
    }
  }
}
const atlas=surface(768,1024);
let x=1,y=1,h=0;
for(const {tile:t,strip,i} of tiles.sort((a,b)=>b.tile.h-a.tile.h)){
  if(x+t.w+1>atlas.w){x=1;y+=h+2;h=0}
  if(y+t.h+1>atlas.h) throw Error('Form sheet is full');
  paste(atlas,t,x,y);
  strip[i]=['form_hero',x,y,t.w,t.h,t.dx,t.dy];
  x+=t.w+2;h=Math.max(h,t.h);
}
atlas.h=y+h+1;
png(atlas,path.join(__dirname,'form_hero.png'));
fs.writeFileSync(path.join(__dirname,'form_hero.json'),JSON.stringify(idx)+'\n');
console.log('FORM_HERO',tiles.length,'keys,',atlas.w,'x',atlas.h);
function proof(dir,which){
  const isForm=which==='form';
  const z=2,cols=isForm?11:12,ww=120,hh=108;
  const out=surface(z*ww*cols,z*hh*arms.length);
  const digits=['75557','26227','71747','71717','55711','74717','74757','71111','75757','75717'];
  function label(x,y,txt,c){
    for (const ch of txt){
      const strokes=digits[+ch];
      for(let v=0;v<5;v++)for(let u=0;u<3;u++)if((+strokes[v])&(4>>u))
        for(let j=0;j<z;j++)out.p.fill(c,(y+v*z+j)*out.w+x+u*z,(y+v*z+j)*out.w+x+(u+1)*z);
      x+=4*z;
    }
  }
  arms.forEach((w,ri)=>{
    const rr=isForm?rows[w].form:[...rows[w].run,...rows[w].land];
    rr.forEach((t,n)=>{
      const x=n*ww*z,y=ri*hh*z,done=isForm?n===contact[w]:n===8;
      const col=done?0x8b694cff:((n+ri)%2?0x485665ff:0x424f60ff);
      const mark=done?0xffcf75ff:0xc1cecfff;
      const ox=x+46*z,oy=y+(hh-10)*z;
      for(let j=0;j<hh*z;j++){
        const a=(y+j)*out.w+x;
        out.p.fill(j===0||j===1?mark:j===z*(hh-8)?0x283541ff:col,a,a+ww*z);
      }
      label(x+6*z,y+6*z,String(n).padStart(2,'0'),mark);
      for(let j=1;j<6;j++)out.p[(oy+3*z+j)*out.w+ox]=mark;
      paste(out,t,ox+t.dx*z,oy+t.dy*z,z);
    });
  });
  png(out,path.join(dir,which==='form'?'proof.png':'stride.png'));
}
if(process.argv.includes('--proof')){
  const dest=process.argv[process.argv.indexOf('--proof')+1];
  fs.mkdirSync(dest,{recursive:true});
  proof(dest,'form');proof(dest,'stride');
  for(const w of arms){
    const keys=[];
    for(let stage=1;stage<=4;stage++){
      const row=rows[w]['attack'+stage];
      keys.push(...row,...Array(8-row.length).fill(row.at(-1)));
    }
    require('./atelier.cjs').sheet(keys,8,156,100,2,path.join(dest,w+'-chain.png'),[0x4e5c6aff,0x435061ff]);
  }
}
