'use strict';
// Run our unmodified drawing methods with a small host emulation of Graphics.Dc.
// This is neither a Garmin simulator nor a Monkey C VM.
const fs=require("node:fs"), vm=require("node:vm"), path=require("node:path"), assert=require("node:assert/strict");
const dir=path.join(__dirname,"..");
const read=(f)=>fs.readFileSync(path.join(dir,f),"utf8");
const nativeMath={sin:Math.sin,cos:Math.cos,tan:Math.tan,asin:Math.asin,acos:Math.acos,atan2:Math.atan2,sqrt:Math.sqrt,
 floor:Math.floor,round:Math.round,abs:Math.abs,PI:Math.PI,toRadians:n=>n*Math.PI/180,toDegrees:n=>n*180/Math.PI};
let loadedBitmaps=0;
const environment=vm.createContext({
 Rez:{Drawables:new Proxy({}, {get:(_,id)=>id})},
 G:{COLOR_BLACK:0,COLOR_WHITE:0xffffff,COLOR_TRANSPARENT:-1,TEXT_JUSTIFY_CENTER:1,TEXT_JUSTIFY_VCENTER:2},
 Ui:{WatchFace:class{},loadResource(f){loadedBitmaps++;return f;}}, App:{AppBase:class{},Storage:{getValue:()=>null}},
 M:nativeMath, console
});
vm.runInContext('Number.prototype.toNumber=function(){return Math.trunc(this)}; Number.prototype.toDouble=function(){return Number(this)}; Number.prototype.toFloat=function(){return Number(this)}; Array.prototype.size=function(){return this.length};',environment);
function transpile(s){
 return s.replace(/^using[^\n]*\n/gm,'').replace(/^    private var /gm,'    ')
  .replace(/^    function /gm,'    ')
  .replace(/\bWatchFace\.initialize\(\);/g,'super.initialize?.();')
  .replace(/\bAppBase\.initialize\(\);/g,'super.initialize?.();')
  .replace(/\b(_[A-Za-z][A-Za-z0-9]*)\b/g,(a,_,offset,str)=>/^    $/.test(str.slice(str.lastIndexOf('\n',offset)+1,offset))?a:'this.'+a)
  .replace(/\{\s*:period=>new Time.Duration\((\d+)\),\s*:order=>History.ORDER_NEWEST_FIRST\s*\}/g,'({period:$1})')
  .replace(/\b(syncClock|syncScenery|syncBody|syncSky|displayData|label|fit|iconHeart|iconSteps|iconBattery|fill|circle|poly|line|moon|sun|stars|skyLine|glimmer|thinClouds|rain|flakes|gust)\(dc,/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset)==='    '?a:'this.'+a)
  .replace(/\b(stars|thinClouds)\(dc\)/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset)==='    '?a:'this.'+a)
  .replace(/\b(skyline|skyMotion)\(/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset)==='    '?a:'this.'+a)
  .replace(/\b(syncClock|syncScenery|syncBody|syncSky|displayData)\(/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset).trim()===''||str.slice(offset-5,offset)==='this.'?a:'this.'+a);
}
vm.runInContext(read('build-landscapes/source/HorizonPremiumAssets.mc'),environment,{filename:'HorizonPremiumAssets.mc'});
for (const name of ['HorizonAstro','HorizonArt','HorizonApp']) vm.runInContext(transpile(read('source/'+name+'.mc')),environment,{filename:name+'.mc'});

const fonts={};
for(const name of ["clock","stat","small"]) {
  const fnt=read("resources/fonts/"+name+".fnt");
  fonts[name]={height:Number(fnt.match(/lineHeight=(\d+)/)[1]),chars:{}};
  for (const match of fnt.matchAll(/^char id=(\d+).*?xadvance=(-?\d+)/gm)) fonts[name].chars[String.fromCodePoint(Number(match[1]))]=Number(match[2]);
}
function recorder(){
 const ops=[]; let c=0;
 const push=(op,args)=>ops.push([op,c,...args]);
 return {ops,
 setColor(v){c=v;}, clear(){push('fillRectangle',[0,0,280,280])},
 setClip(...a){push('setClip',a);},clearClip(){push('clearClip',[]);},
 fillRectangle(...a){push('fillRectangle',a);},fillCircle(...a){push('fillCircle',a);},
 drawBitmap(...a){push('drawBitmap',a);},
 drawRectangle(...a){push('drawRectangle',a);},drawLine(...a){push('drawLine',a);},fillPolygon(...a){push('fillPolygon',a);},
 drawText(...a){push('drawText',a);},
 getTextWidthInPixels(str,font){return [...str].reduce((a,c)=>a+(fonts[font].chars[c]??0),0);}
 };
}
const fixtures=[
 ['krakow-deszcz',1,1,6,3,true,false,2,-1,-1,-1,-1,0,'13:24','PT 12 CZE','78','6 240','72','+19°','+17°',87,'7:51',false],
 ['rabka-mgla',2,0,11,5,false,false,3,200,76,187,45,2,'15:37','PT 6 LIS','68','6 240','72','+2°','-1°',87,'0:27',false],
 ['koninki-snieg',3,0,12,4,true,true,2,-1,-1,-1,-1,0,'09:16','PT 4 GRU','73','4 025','71','-4°','-8°',92,'6:49',false],
 ['baltyk-zachod',4,0,8,1,true,false,3,200,76,-1,-1,0,'20:29','SB 15 SIE','69','9 641','66','+21°','+18°',83,'0:33',false],
 ['luczyce-noc',5,0,4,1,false,false,0,-1,-1,98,70,2,'22:08','PT 10 KWI','55','12 345','25','+7°','+6°',72,'7:42',true],
 ['luczyce-dzien',5,0,5,1,false,false,2,140,28,-1,-1,0,'12:23','WT 5 MAJ','74','8 390','64','+19°','+18°',93,'8:08',false],
 ['miasto-pogodnie',1,0,6,1,false,false,1,77,68,-1,-1,0,'05:41','PT 12 CZE','78','1 240','72','+19°','+17°',87,'16:08',false],
 ['layout-extremes',2,0,12,6,true,true,0,-1,-1,-1,-1,0,'23:58','ŚR 30 WRZ','199','99 999','100','+39°','-40°',100,'18:33',true],
 ['layout-no-data',5,0,12,0,false,false,0,-1,-1,-1,-1,0,'00:00','ŚR 30 WRZ','—','—','—','—','—',100,'—',false]
];
const View=vm.runInContext('HorizonView',environment);
const Painter=vm.runInContext('HorizonArt',environment);
const all={};
for(const fixture of fixtures){
 const [id,...args]=fixture;
 const dc=recorder();
 const p=new Painter();
 const prior=loadedBitmaps;
 p.draw(dc,...args.slice(0,12));
 assert.equal(loadedBitmaps,prior+1);
 p.draw(recorder(),...args.slice(0,12)); // Same grade must reuse its reference.
 assert.equal(loadedBitmaps,prior+1);
 const assets=dc.ops.filter(([name])=>name==='drawBitmap');
 assert.equal(assets.length,1, id);
 const name=assets[0][4]+'.png';
 assert.ok(fs.existsSync(path.join(dir,'build-landscapes/resources',name)),name);
 if (id==='rabka-mgla') assert.equal(dc.ops.filter(([op])=>op==='drawLine').length,0,
                                    'provided sun/moon must disappear in fog');
 if (id==='luczyce-noc') assert.ok(dc.ops.some(([op,c,...p])=>op==='drawLine' && c===0xffffff && p[0]>=92 && p[0]<=104),
                                   'moon should remain visible in unobstructed sky');
 if (id==='baltyk-zachod') assert.ok(dc.ops.some(([op,c,...p])=>op==='drawLine' && c===0xffaa55 && p[1]<43),
                                     'sun should remain visible above shore horizon');
 const w=new View();
 [w._clock,w._date,w._hr,w._steps,w._body,w._t,w._f,w._battery,w._count,w._dawn]=args.slice(12);
 w._fontClock='clock';w._fontStat='stat';w._fontSmall='small';
 w.displayData(dc);
 // Face layout is a 280×280 round area. Every font cell must fit, including
 // the longest test strings. Weather artwork is clipped by design.
 const texts=[];
 for(const [op,color,...args] of dc.ops) {
  if(op!=='drawText') continue;
  const [x,y,font,val]=args;
  for(const char of val) assert.ok(char in fonts[font].chars,`missing glyph ${char}`);
  const width=dc.getTextWidthInPixels(val,font);
  assert.ok(width>0);
  for (const xx of [x-width/2,x+width/2]) for(const yy of [y-fonts[font].height/2,y+fonts[font].height/2]){
   assert.ok((xx-140)**2+(yy-140)**2<139**2,`${id} ${val} cell over round edge`);
  }
  texts.push({x,y,left:x-width/2,right:x+width/2,value:val});
 }
 for(const a of texts) for(const b of texts){
  if (a.x<b.x&&a.y===b.y) assert.ok(a.right+3<b.left,`${id}: overlaps ${a.value} and ${b.value}`);
 }
 all[id]=dc.ops;
}
if(process.argv[2]) fs.writeFileSync(process.argv[2],JSON.stringify(all));
const run=(expr)=>vm.runInContext(expr,environment);
assert.equal(run("hzSceneAt(50.061,19.937)"),1);
assert.equal(run("hzSceneAt(49.609,19.965)"),2);
assert.equal(run("hzSceneAt(49.582,20.075)"),3);
assert.equal(run("hzSceneAt(54.52,18.55)"),4);
assert.equal(run("hzSceneAt(54.352,18.646)"),1);
assert.equal(run("hzSceneAt(50.144,20.11)"),5);
assert.equal(run("hzWeatherKind(8)"),5);
assert.equal(run("hzWeatherKind(15)"),3);
assert.equal(run("hzWeatherKind(17)"),4);
assert.equal(run("hzWeatherKind(49)"),7);
assert.equal(run("hzWeatherKind(28)"),0);
assert.equal(run("hzWeatherKind(20)"),8); // mere chance is not observed thunder
assert.equal(run("hzFresh(100000,{value:()=>80000},10800)"),false);
const time=(x)=>Date.parse(x)/1000;
const checks=[['2026-03-20T12:00Z',50.061,19.937,6],['2026-06-21T12:00Z',50.061,19.937,7],['2026-12-21T12:00Z',50.061,19.937,4]];
for(const [date,lat,lon,minDay] of checks) {
 const t=time(date);
 const [dawn,rise,set,dusk]=Array.from(run(`(()=>{const d=srSunSolarDay(${t},${lon});return [srSunEpoch(d,${lat},${lon},96,true),srSunEpoch(d,${lat},${lon},90.833,true),srSunEpoch(d,${lat},${lon},90.833,false),srSunEpoch(d,${lat},${lon},96,false)];})()`));
 assert.ok(dawn<rise&&rise<t&&t<set&&set<dusk);
 assert.ok((set-rise)/3600>minDay);
}
let phases=new Set();
for(let day=1;day<=30;day++){
 const t=time("2026-12-01T22:00Z")+(day-1)*86400;
 const moon=Array.from(run(`hzMoon(${t},50.061,19.937)`));
 assert.ok(moon[0]>=-90&&moon[0]<=90&&moon[1]>=-180&&moon[1]<=180);
 phases.add(moon[2]);
}
assert.equal(phases.size,8);
console.log("PASS: 9 rendered fixtures, one lazy bitmap per grade, celestial masking, circle/overlap/character bounds, 6 location examples, 6 weather cases, data age, 3 solar seasons and 8 lunar phases.");
