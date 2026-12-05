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
vm.runInContext('Number.prototype.format=function(){return String(this).padStart(3,0)}; Number.prototype.toNumber=function(){return Math.trunc(this)}; Number.prototype.toDouble=function(){return Number(this)}; Number.prototype.toFloat=function(){return Number(this)}; Array.prototype.size=function(){return this.length}; Array.prototype.add=function(v){this.push(v)}; String.prototype.equals=function(s){return String(this)===String(s)}; String.prototype.toLower=function(){return String(this).toLowerCase()}; String.prototype.toCharArray=function(){return Array.from(String(this))};',environment);
function transpile(s){
 return s.replace(/^using[^\n]*\n/gm,'').replace(/^    private var /gm,'    ')
  .replace(/^    function /gm,'    ')
  .replace(/info has :stepGoal/g, '"stepGoal" in info')
  .replace(/\bWatchFace\.initialize\(\);/g,'super.initialize?.();')
  .replace(/\bAppBase\.initialize\(\);/g,'super.initialize?.();')
  .replace(/\b(_[A-Za-z][A-Za-z0-9]*)\b/g,(a,_,offset,str)=>/^    $/.test(str.slice(str.lastIndexOf('\n',offset)+1,offset))?a:'this.'+a)
  .replace(/\{\s*:period=>new Time.Duration\((\d+)\),\s*:order=>History.ORDER_NEWEST_FIRST\s*\}/g,'({period:$1})')
  .replace(/\b(syncClock|syncScenery|syncBody|syncSky|displayData|label|fit|iconHeart|iconSteps|iconBattery|iconBodyBattery|fill|circle|poly|line|drawArc|sunIcon|moonIcon|solarEnds|stars|skyLine|glimmer|thinClouds|rain|lightning|cloudFlash|boltPath|flakes|iceGlaze|freezingRain|pellets|dryHaze|windCrest|windGrass|windFlag|windStreak|gust)\(dc,/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset)==='    '?a:'this.'+a)
  .replace(/\b(stars|thinClouds|windMarker)\(dc\)/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset)==='    '?a:'this.'+a)
  .replace(/\b(skyline|arcY)\(/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset)==='    '?a:'this.'+a)
  .replace(/\b(syncClock|syncScenery|syncBody|syncSky|displayData)\(/g,(a,fn,offset,str)=>str.slice(str.lastIndexOf('\n',offset)+1,offset)==='    '||str.slice(offset-5,offset)==='this.'?a:'this.'+a);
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
 ['mazury-dzien',6,0,6,1,false,false,2,161,45,-1,-1,0,'12:22','PT 12 CZE','67','6 200','71','+22°','+22°',86,'8:52',false],
 ['mazury-mgla',6,0,10,5,false,false,1,65,58,150,68,2,'07:31','ŚR 28 PAŹ','63','1 475','78','+8°','+5°',94,'9:14',false],
 ['mazury-deszcz',6,0,6,3,true,true,2,-1,-1,-1,-1,0,'13:54','PT 12 CZE','77','8 019','60','+17°','+15°',79,'7:20',false],
 ['mazury-noc',6,0,7,1,false,false,0,-1,-1,176,68,3,'22:47','PT 10 LIP','58','18 312','30','+15°','+14°',71,'5:12',true],
 ['czorsztyn-dzien',7,0,8,1,false,false,2,195,36,-1,-1,0,'13:58','SB 15 SIE','72','9 883','70','+25°','+25°',81,'6:43',false],
 ['czorsztyn-mgla',7,0,10,5,false,false,1,115,40,142,40,3,'07:23','ŚR 28 PAŹ','66','1 095','78','+4°','+3°',94,'9:32',false],
 ['czorsztyn-deszcz',7,0,7,3,true,false,2,-1,-1,-1,-1,0,'15:16','PT 10 LIP','91','16 101','40','+16°','+12°',79,'6:31',false],
 ['czorsztyn-noc',7,0,8,1,false,false,0,-1,-1,205,64,5,'23:12','SB 15 SIE','62','22 530','28','+12°','+11°',66,'5:54',true],
 ['tatry-snieg',8,0,1,4,true,true,2,-1,-1,-1,-1,0,'10:37','PT 9 STY','89','4 822','68','-8°','-16°',93,'5:44',false],
 ['las-nizinny',9,0,9,1,false,false,2,60,55,-1,-1,0,'11:41','SB 19 WRZ','71','3 450','83','+19°','+19°',99,'6:53',false],
 ['mazury-marznacy-deszcz',6,0,11,10,true,false,2,-1,-1,-1,-1,0,'12:22','PT 27 LIS','67','6 200','71','0°','-4°',86,'3:30',false],
 ['mazury-burza',6,0,7,6,true,true,2,-1,-1,-1,-1,0,'16:47','PT 10 LIP','78','6 370','64','+21°','+19°',80,'4:26',false],
 ['mazury-snieg',6,0,1,4,false,false,2,-1,-1,-1,-1,0,'09:24','PT 9 STY','65','3 450','83','-5°','-8°',90,'6:54',false],
 ['czorsztyn-spokojnie',7,0,8,1,false,true,2,195,36,-1,-1,0,'13:58','SB 15 SIE','72','9 883','70','+25°','+23°',81,'6:43',false],
 ['czorsztyn-wiatr-lewo',7,0,8,1,true,true,2,195,36,-1,-1,0,'13:58','SB 15 SIE','72','9 883','70','+25°','+23°',81,'6:43',false],
 ['czorsztyn-wiatr-prawo',7,0,8,1,true,false,2,195,36,-1,-1,0,'13:58','SB 15 SIE','72','9 883','70','+25°','+23°',81,'6:43',false],
 ['czorsztyn-grad',7,0,7,11,true,false,2,-1,-1,-1,-1,0,'15:16','PT 10 LIP','91','16 101','40','+12°','+9°',79,'6:31',false],
 ['las-lod',9,0,11,9,false,false,1,-1,-1,-1,-1,0,'07:31','PT 27 LIS','64','2 495','81','-2°','-5°',92,'8:23',false],
 ['krakow-burza',1,1,7,6,false,false,2,-1,-1,-1,-1,0,'16:47','PT 10 LIP','78','6 370','64','+21°','+19°',80,'4:26',false],
 ['tatry-burza',8,0,7,6,true,false,2,-1,-1,-1,-1,0,'16:47','PT 10 LIP','78','6 370','64','+21°','+19°',80,'4:26',false],
 ['czorsztyn-burza',7,0,7,6,true,true,3,-1,-1,-1,-1,0,'20:21','PT 10 LIP','64','12 342','45','+20°','+18°',80,'0:37',false],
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
 const [s,l,m,wk,v,vl,light,sx,sy,mx,my,phase]=args;
 const x=(t)=>t<0?-1:Math.max(64,Math.min(216,Math.round(64+(t-42)*152/196)));
 const sky=[s,l,m,wk,v,vl,light,x(sx),x(mx),phase,true];
 p.draw(dc,...sky);
 assert.equal(loadedBitmaps,prior+1);
 p.draw(recorder(),...sky); // Same grade must reuse its reference.
 assert.equal(loadedBitmaps,prior+1);
 const assets=dc.ops.filter(([name])=>name==='drawBitmap');
 assert.equal(assets.length,1, id);
 const name=assets[0][4]+'.png';
 assert.ok(fs.existsSync(path.join(dir,'build-landscapes/resources',name)),name);
 if (id.endsWith('-mgla') && sx>=0) assert.ok(dc.ops.some(o=>o[0]==='drawLine'&&o[1]===0xffffaa),
                                      'sun is visible on the independent lane in fog');
 if (id==='luczyce-noc') assert.ok(dc.ops.some(o=>o[0]==='drawLine'&&o[1]===0xffffff),
                                   'moon remains visible in the night lane');
 if (id==='baltyk-zachod') assert.ok(dc.ops.some(o=>o[0]==='fillCircle'&&o[1]===0xffaa55&&o[2]>176),
                                     'sun near the right endpoint at sunset');
 const w=new View();
 [w._clock,w._date,w._hr,w._steps,w._body,w._t,w._f,w._battery,w._count,w._dawn]=args.slice(12);
 w._t=w._t.replace(/^\+/,''); w._f=w._f.replace(/^\+/,'');
 w._stepFill=46;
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
   assert.ok((xx-140)**2+(yy-140)**2<139**2,`${id} ${val} cell over round edge (${x},${y} width ${width} height ${fonts[font].height} xx ${xx} yy ${yy})`);
  }
  texts.push({x,y,left:x-width/2,right:x+width/2,value:val});
 }
 for(const a of texts) for(const b of texts){
  if (a.x<b.x&&a.y===b.y) assert.ok(a.right+3<b.left,`${id}: overlaps ${a.value} and ${b.value}`);
 }
 all[id]=dc.ops;
}
// Wind comparison has the same bitmap, clock, sky and statistics. The
// crest vertices mirror at fixed anchor x; do not rely on flight direction
// merely changing thin rain streaks.
const calm=all['czorsztyn-spokojnie'];
const west=all['czorsztyn-wiatr-lewo'];
const east=all['czorsztyn-wiatr-prawo'];
const select=(items,ops)=>items.filter(k=>ops.includes(k[0]));
assert.deepEqual(select(calm,['drawBitmap','drawText']),select(west,['drawBitmap','drawText']));
assert.deepEqual(select(calm,['drawBitmap','drawText']),select(east,['drawBitmap','drawText']));
assert.equal(select(calm,['fillPolygon']).filter(a=>a[1]===0xffffff).length,0);
const wCrews=select(west,['fillPolygon']).filter(a=>a[1]===0xffffff);
const eCrews=select(east,['fillPolygon']).filter(a=>a[1]===0xffffff);
assert.equal(wCrews.length,4);
assert.equal(eCrews.length,4);
for(let crest=0;crest<4;crest++){
 const polyA=wCrews[crest][2],polyB=eCrews[crest][2];
 const anchor=polyA[0][0];
 assert.equal(anchor,polyB[0][0]);
 assert.ok(Math.max(...polyA.map(row=>row[0]))-Math.min(...polyA.map(row=>row[0]))>=18);
 for(let point=0;point<polyA.length;point++){
  assert.equal(polyA[point][0]+polyB[point][0],anchor*2);
  assert.equal(polyA[point][1],polyB[point][1]);
 }
}
const run=(expr)=>vm.runInContext(expr,environment);
assert.equal(run("hzSceneAt(50.061,19.937)"),1);
assert.equal(run("hzSceneAt(49.609,19.965)"),2);
assert.equal(run("hzSceneAt(49.582,20.075)"),3);
assert.equal(run("hzSceneAt(54.52,18.55)"),4);
assert.equal(run("hzSceneAt(54.352,18.646)"),1);
assert.equal(run("hzSceneAt(50.144,20.11)"),5);
const towns=[
  [53.803,21.571,' MIKOŁAJKI, warmińsko-mazurskie',6],
  [54.036,21.765,'Giżycko (Mazury)',6],
  [49.434,20.328,'Czorsztyn',6],
  [49.414,20.304,'Niedzica-Zamek',6],
  [49.397,22.452,'Solina',6],
  [49.369,22.421,'Polańczyk',6],
  [49.757,20.736,'Bartkowa-Posadowa',6],
  [49.745,20.733,'Gródek nad Dunajcem',6],
  [49.807,19.547,'Mucharz',6],
  [49.299,19.950,'Zakopane',8],
  [49.609,19.966,'Rabka-Zdrój',2],
  [49.579,20.086,'Koninki',3],
  [54.791,18.403,'Władysławowo',4],
  [54.351,18.653,'Gdańsk',1],
  [53.778,20.479,'Olsztyn',1],
  [52.703,23.852,'Białowieża',9],
  [50.143,20.115,'Łuczyce',5],
  [52.229,21.012,'Łuczyce',1], // wrong/old weather name cannot override the coordinate
  [53.778,20.479,'Mikołajki',1],
  [54.791,18.403,'Czorsztyn',4],
];
for(const [lat,lon,name,scene] of towns) {
  assert.equal(run(`hzPlaceScene(${lat},${lon},hzPlaceKey(${JSON.stringify(name)}))`),scene,name);
  assert.equal(run(`hzSceneAt(${lat},${lon})`),scene,`coordinate fallback: ${name}`);
}
assert.equal(run('hzPlaceKey("Niedzica-Zamek, Małopolska")'),'niedzicazamek');
assert.equal(run('hzPlaceKey("BIAŁOWIEŻA / Podlasie")'),'bialowieza');
assert.equal(run('hzPlaceKey(null)'),'');
assert.equal(run('hzCanonicalScene(7)'),6);
assert.equal(run('hzPremiumScene(7,0)'),run('hzPremiumScene(6,0)'));
assert.equal(run('hzCanonicalScene(8)'),8);
assert.equal(run('hzCanonicalScene(9)'),9);
assert.notEqual(run('hzPremiumScene(8,0)'),run('hzPremiumScene(6,0)'));
assert.ok(!read('resources/settings/settings.xml').includes('value="7"'));
{
 const first=recorder(),legacy=recorder(),clear=recorder();
 new Painter().draw(first,6,0,8,6,true,false,3,-1,-1,0,true);
 new Painter().draw(legacy,7,0,8,6,true,false,3,-1,-1,0,true);
 assert.deepEqual(first.ops,legacy.ops,'legacy 7 renders exactly the same lake and weather');
 new Painter().draw(clear,6,0,8,1,false,false,0,-1,-1,0,true);
 const phases=new Set();
 for(let phase=1;phase<=7;phase++){
   const moon=recorder();
   new Painter().draw(moon,6,0,8,1,false,false,0,-1,176,phase,true);
   const shapes=moon.ops.filter(a=>a[0]==='drawLine'&&a[1]===0xffffff);
   assert.ok(shapes.length>0,`visible phase ${phase}`);
   phases.add(JSON.stringify(shapes));
 }
 assert.equal(phases.size,7,'all visible phase silhouettes are distinct');
 const newMoon=recorder();
 new Painter().draw(newMoon,6,0,8,1,false,false,0,-1,176,0,true);
 assert.deepEqual(newMoon.ops,clear.ops,'phase 0 has no visible disc');
}
assert.equal(run("hzWeatherKind(8)"),5);
assert.equal(run("hzWeatherKind(15)"),3);
assert.equal(run("hzWeatherKind(17)"),4);
assert.equal(run("hzWeatherKind(49)"),10);
const expectedKinds=[
  1,2,8,3,4,8,6,7,5,5,11,3,6,0,3,3,4,4,7,7,8,7,2,1,3,3,3,
  0,0,5,13,3,8,13,9,13,8,13,13,5,1,8,8,0,0,8,8,8,4,10,12,12,2,0
];
assert.equal(expectedKinds.length,54);
for (let i=0;i<expectedKinds.length;i++) assert.equal(run(`hzWeatherKind(${i})`),expectedKinds[i],`Garmin condition ${i}`);
assert.equal(run('hzWeatherKind(null)'),0);
assert.equal(run('hzWeatherKind(99)'),0);
assert.equal(run('hzWind(0,7.99)'),false);
assert.equal(run('hzWind(0,8)'),true);
assert.equal(run('hzWind(5,null)'),true);
assert.equal(run('hzWind(36,null)'),true);
assert.equal(run('hzWind(28,null)'),false);

const boltStarts=[[181,21,-1,50],[211,21,-1,50],[185,12,-1,53],[151,13,1,53],[191,16,1,48],[146,16,-1,54],[176,14,1,51],[176,14,1,51],[130,16,-1,51],[110,19,1,50]];
let boltIndex=0;
const hasWindMarker=ops=>ops.some(a=>a[0]==='fillPolygon'&&a[1]===0x000055&&a[2][0][0]===80&&a[2][0][1]===31);
for(const [scene,landmark] of [[1,0],[1,1],[2,0],[3,0],[4,0],[5,0],[6,0],[7,0],[8,0],[9,0]]) {
  const traces={};
  for(const [name,wk,wind] of [
    ['clear',1,false],['wind',1,true],['overcast',8,false],
    ['rain',3,false],['snow',4,false],['fog',5,false],['storm',6,false],
    ['windAndRain',3,true],['windAndSnow',4,true],['windAndStorm',6,true],
    ['mix',7,false],['ice',9,false],['freezing',10,false],['hail',11,false],['sleet',12,false],['haze',13,false],
  ]) {
    const dc=recorder();
    new Painter().draw(dc,scene,landmark,11,wk,wind,false,2,-1,-1,0,true);
    traces[name]=dc.ops;
    assert.equal(dc.ops.filter(o=>o[0]==='drawBitmap').length,1,`${name} must preserve scene ${scene}`);
  }
  const ops=(k,n)=>traces[k].filter(o=>o[0]===n);
  const [bx,by,bd,bh]=boltStarts[boltIndex++];
  const startsBolt=o=>o[0]==='drawLine'&&o[1]===0xffffff&&o[2]===bx&&o[3]===by&&o[4]===bx+3*bd;
  assert.ok(traces.storm.some(startsBolt),`static bolt for scene ${scene}`);
  assert.ok(traces.windAndStorm.some(startsBolt),`same static bolt when windy in scene ${scene}`);
  for (const k of ['clear','wind','rain','fog','overcast','windAndRain','windAndSnow','hail','freezing']) {
    assert.ok(!traces[k].some(startsBolt),`no bolt for ${k} in scene ${scene}`);
  }
  for (const shift of [-1,0,1]) {
    assert.ok(ops('storm','drawLine').some(o=>o[1]===0xffffff&&o[2]===bx+shift&&o[3]===by&&o[4]===bx+3*bd+shift));
  }
  assert.ok(!ops('storm','drawLine').some(o=>o[1]===0x000055), 'no dark outline around lightning');
  assert.ok(ops('storm','drawLine').some(o=>o[1]===0xffffff&&o[4]===bx-11*bd&&o[5]===by+bh),
            'visible full-length tapered strike');
  const insideCloud=o=>o[0]==='drawLine'&&(o[1]===0xaaaaff||o[1]===0xaaffff)&&
                             o[3]===o[5]&&o[3]<by&&o[3]>=by-11&&Math.abs(o[4]-o[2])>=14;
  assert.ok(traces.storm.filter(insideCloud).length>=8, 'illuminated horizontal cloud wisps');
  assert.notDeepEqual(ops('storm','drawBitmap'),ops('rain','drawBitmap'), 'storm has its own cloud grade');

  assert.notDeepEqual(ops('clear','drawBitmap'),ops('fog','drawBitmap'));
  assert.notDeepEqual(ops('clear','drawBitmap'),ops('overcast','drawBitmap'));
  assert.ok(ops('wind','drawLine').length>0);
  assert.ok(!hasWindMarker(traces.clear) && !hasWindMarker(traces.storm));
  for (const k of ['wind','windAndRain','windAndSnow','windAndStorm']) {
    assert.ok(hasWindMarker(traces[k]),`marker required for ${k} in scene ${scene}`);
  }
  assert.ok(ops('windAndRain','drawLine').length>ops('wind','drawLine').length);
  assert.ok(ops('windAndSnow','fillRectangle').length>0);
  assert.ok(ops('snow','fillRectangle').length>0);
  const rainLengths=new Set(ops('rain','drawLine').map(o=>Math.abs(o[5]-o[3])));
  assert.ok([...rainLengths].some(n=>n>=10)&&[...rainLengths].some(n=>n>=4&&n<=6), 'visibly separate rain planes');
  assert.ok(ops('mix','drawLine').length>0 && ops('mix','fillRectangle').length>0);
  assert.ok(ops('ice','fillPolygon').length>0);
  assert.ok(ops('freezing','fillPolygon').length===ops('ice','fillPolygon').length);
  assert.ok(ops('freezing','drawLine').length>ops('ice','drawLine').length);
  assert.ok(ops('hail','fillPolygon').some(o=>o[1]===0x55ffff&&o[2].length>=8), 'faceted hail grains');
  assert.ok(ops('snow','drawLine').some(o=>o[1]===0xffffff&&Math.abs(o[4]-o[2])===4&&Math.abs(o[5]-o[3])===4),
            'foreground flakes branch apart from hail');
  assert.ok(ops('sleet','fillRectangle').length>0 && !ops('sleet','fillPolygon').length);
  assert.ok(ops('haze','fillRectangle').length>0);
}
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

// Exercise the real onUpdate lifecycle with a stub for Fenix firmware
// missing symbol 0x008000a6. Drawing-only fixtures never hit syncScenery.
{
  const timepoint=time('2026-12-05T12:00Z');
  let now=timepoint, manual=0, fix=null, weather=null, monitor={steps:null};
  const stamp=()=>({value:()=>now});
  const position=(lat,lon)=>({toDegrees:()=>run(`[${lat},${lon}]`)});
  const conditions=(lat,lon,condition=0)=>({observationTime:stamp(),
    condition,temperature:5,feelsLikeTemperature:2,windSpeed:2,windBearing:0,
    observationLocationPosition:position(lat,lon),observationLocationName:null});
  const gps=(lat,lon)=>({position:position(lat,lon),when:stamp()});
  environment.M.abs=()=>{throw new Error('0x008000a6 unavailable');};
  environment.Time={now:stamp,FORMAT_SHORT:0,Duration:function(){}};
  environment.Calendar={info:()=>({month:12,day_of_week:7,day:5})};
  environment.S={getClockTime:()=>({hour:13,min:Math.trunc((now-timepoint)/60),timeZoneOffset:3600}),
    getDeviceSettings:()=>({is24Hour:true}),getSystemStats:()=>({battery:94})};
  environment.Weather={getCurrentConditions:()=>weather};
  environment.Position={getInfo:()=>fix};
  environment.History={getHeartRateHistory:()=>null,getBodyBatteryHistory:()=>null,ORDER_NEWEST_FIRST:0};
  environment.Activity={getActivityInfo:()=>({currentHeartRate:null})};
  environment.Monitor={getInfo:()=>monitor};
  environment.App.Properties={getValue:k=>k==='scene'?manual:true};
  environment.App.Storage.setValue=()=>{};
  environment.Rez.Fonts={Clock:'clock',Stat:'stat',Small:'small'};
  const v=new View();
  v.initialize();
  v.onLayout(recorder());
  v.onShow();
  const draw=()=>{const dc=recorder();v.onUpdate(dc);return dc.ops;};
  let ops=draw();
  assert.ok(ops.some(x=>x[0]==='drawBitmap'),'cold start without optional data');
  assert.equal(v._anchorScene,5);
  assert.equal(v._count,'—');
  assert.equal(v._stepFill,-1);
  assert.ok(!ops.some(o=>o[0]==='fillCircle'&&o[3]===43));
  now+=300;
  monitor={steps:7353,stepGoal:10000};
  weather=conditions(50.061,19.937,6);
  fix=gps(50.143,20.115);
  ops=draw();
  assert.equal(v._anchorScene,5,'GPS takes priority when local weather and fix coexist');
  assert.equal(v._lat,50.143);
  assert.equal(v._kind,6);
  assert.equal(v._stepFill,44);
  assert.ok(ops.some(o=>o[0]==='fillCircle'&&o[1]===0xffaa55));
  assert.deepEqual(draw(),[],'same minute does not redraw');
  assert.notEqual(v._count,'—');
  assert.ok(ops.some(x=>x[0]==='drawText'&&x[5]==='13:05'));
  now+=300;
  weather=conditions(50.061,19.937,6);
  fix=gps(49.397,22.452);
  ops=draw();
  assert.equal(v._anchorScene,6,'faraway GPS switches to generic lake');
  assert.equal(v._kind,0,'old region weather not drawn');
  assert.equal(v._t,'—');
  assert.ok(ops.some(x=>x[0]==='drawBitmap'));
  now+=300;
  weather=conditions(49.397,22.452);
  fix=gps(49.389,22.425);
  manual=7;
  draw();
  assert.equal(v._manual,6,'old manual setting migrates during first refresh');
  assert.equal(v._kind,1);
  assert.equal(v._moonSample,null,'no lunar calculation during daytime');
  now=time('2026-12-05T22:00Z');
  weather=conditions(49.397,22.452,5);
  fix=gps(49.389,22.425);
  monitor={steps:10000,stepGoal:10000};
  draw();
  assert.equal(v._stepFill,61);
  const oldMoon=v._moonSample;
  assert.ok(oldMoon);
  now+=300;
  fix=gps(49.389,22.400);
  draw();
  assert.equal(v._moonSample,oldMoon,'same moon sample under thresholds');
  now+=300;
  draw();
  assert.notEqual(v._moonSample,oldMoon,'moon sample refresh after eight minutes');
  // The user's December fog photo (16:32 CET) occurs after civil dusk.
  const day=run('srSunSolarDay('+timepoint+',19.937)');
  const set=run(`srSunEpoch(${day},50.061,19.937,90.833,false)`);
  const dusk=run(`srSunEpoch(${day},50.061,19.937,96,false)`);
  fix=null;
  manual=0;
  let frames=[];
  for(const [suffix,epoch,light,asset,count] of [
    ['przed-zachodem',set-60,3,574,'ZMR.'],
    ['zmierzch',set+300,4,897,'ZMR.'],
    ['noc',dusk+60,0,562,'ŚWIT'],
    ['zdjecie-1632',time('2026-12-05T15:32Z'),0,562,'ŚWIT'],
  ]) {
    now=epoch;
    weather=conditions(50.061,19.937,8);
    environment.S.getClockTime=()=>({hour:new Date(now*1000+3600000).getUTCHours(),
      min:new Date(now*1000).getUTCMinutes(),timeZoneOffset:3600});
    ops=draw();
    assert.equal(v._anchorScene,1);
    assert.equal(v._landmark,1);
    assert.equal(v._kind,5);
    assert.equal(v._light,light);
    assert.equal(ops.find(o=>o[0]==='drawBitmap')[4],`Landscape_${asset}`);
    assert.equal(v._dawn,count==='ŚWIT');
    assert.equal(v._sunX>=0,light===3);
    assert.equal(v._moonX,-1,'Kraków evening moon is below the horizon');
    frames.push(ops);
    all['krakow-mgla-'+suffix]=ops;
  }
  assert.deepEqual(frames[2].find(o=>o[0]==='drawBitmap'),frames[3].find(o=>o[0]==='drawBitmap'));
  assert.doesNotMatch(read('source/HorizonApp.mc'), /(?:M|Math)\.abs\s*\(/);
}
console.log("PASS: 30 rendered fixtures; scene-specific white lightning, illuminated cloud wisps and exact mirrored wind; all 54 Garmin codes, 160 weather/landscape combinations, minutely bitmap reuse, icons on a weather-independent celestial arc, circular layout, 26 geographic examples and legacy lake migration, data freshness, seasons and Moon phases.");
console.log("PASS: cold start and five refreshes with GPS, Garmin Weather and firmware abs unavailable.");

{
 const painter = new Painter();
 assert.equal(painter.arcY(64),43); assert.equal(painter.arcY(140),14); assert.equal(painter.arcY(216),43);
 for(let x=64;x<=216;x++) {
  for(const dx of [-10,10]) for(const dy of [-10,10])
   assert.ok((x+dx-140)**2+(painter.arcY(x)+dy-140)**2 < 140**2, 'icon is inside the MIP circle');
 }
 for(let w=0;w<=13;w++) {
  const dc=recorder(); painter.draw(dc,1,1,12,w,true,false,2,140,-1,0,true);
  assert.ok(dc.ops.some(o=>o[0]==='fillCircle'&&o[1]===0xffaa55&&o[3]===14));
  assert.equal(dc.ops.filter(o=>o[0]==='drawLine'&&o[1]===0xffffaa&&o[3]<24&&o[5]<24&&Math.abs(o[2]-140)<=8&&Math.abs(o[4]-140)<=8).length,8);
 }
 assert.equal(run('hzStepFill(0,10000)'),0);
 assert.equal(run('hzStepFill(7353,10000)'),44);
 assert.equal(run('hzStepFill(9999,10000)'),60);
 assert.equal(run('hzStepFill(10000,10000)'),61);
 assert.equal(run('hzStepFill(99999,10000)'),61);
 assert.equal(run('hzStepFill(1,0)'),-1);
}

{
 const painter = new Painter();
 const noIcon=recorder(), nightNoMoon=recorder(), withSun=recorder();
 const args=[1,1,12,5,false,false,0,-1,-1,0];
 painter.draw(noIcon,...args,false);
 painter.draw(nightNoMoon,...args,true);
 assert.deepEqual(noIcon.ops,nightNoMoon.ops,'no dotted track or endpoints, even at new moon');
 painter.draw(withSun,1,1,12,5,false,false,2,140,-1,0,true);
 const markOps=withSun.ops.filter(o=>(o[0]==='fillCircle'||o[0]==='drawLine')&&o[3]>=55);
 const iconOps=withSun.ops.filter(o=>(o[0]==='fillCircle'||o[0]==='drawLine')&&o[3]<55);
 assert.equal(markOps.length,10,'five small render ops per endpoint');
 assert.ok(markOps.every(o=>o[2]>=60&&o[2]<=68 || o[2]>=212&&o[2]<=220),'endpoints only, no track');
 assert.equal(iconOps.length,11,'sun only: three circles and eight rays');
 assert.ok(iconOps.every(o=>o[2]>=130&&o[2]<=150),'all solar paint is local to the icon');
}

if(process.argv[2]) fs.writeFileSync(process.argv[2],JSON.stringify(all));
