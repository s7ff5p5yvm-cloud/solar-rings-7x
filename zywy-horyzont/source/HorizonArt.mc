using Toybox.Graphics as G;
using Toybox.Math as M;
using Toybox.WatchUi as Ui;

class HorizonArt {
    private var _night = false;
    private var _bitmap = null;
    private var _assetKey = -1;
    private var _horizon = null;

    function initialize() {}
    function fill(dc,c,x,y,w,h) {
        dc.setColor(c,G.COLOR_TRANSPARENT); dc.fillRectangle(x,y,w,h);
    }
    function circle(dc,c,x,y,r) {
        dc.setColor(c,G.COLOR_TRANSPARENT); dc.fillCircle(x,y,r);
    }
    function poly(dc,c,p) {
        dc.setColor(c,G.COLOR_TRANSPARENT); dc.fillPolygon(p);
    }
    function line(dc,c,x,y,x2,y2) {
        dc.setColor(c,G.COLOR_TRANSPARENT); dc.drawLine(x,y,x2,y2);
    }

    function draw(dc,scene,landmark,month,wk,wind,windLeft,light,sx,sy,mx,my,phase) {
        _night=light==0;
        var sceneId=hzPremiumScene(scene,landmark);
        var season=month==12 || month<=2 ? 3 : (month<=5 ? 0 : (month<=8 ? 1 : 2));
        // Current snow has its own landscape grade, then actual flakes; mixed
        // precipitation shows both. No independent weather server/GPS fetch.
        var atmosphere=0;
        if(wk==5) { atmosphere=2; }
        else if(wk==4 || wk==7) { atmosphere=3; }
        else if(wk==0 || wk==3 || wk==6 || wk>=8) { atmosphere=1; }
        var key=((sceneId*4+season)*4+light)*4+atmosphere;
        if(wk==6) { key=hzStormResourceKey(sceneId,season,light); }
        if(_assetKey!=key) {
            _assetKey=key;
            // Do not pin object with .get(); the 5.x graphics pool may evict
            // an older bitmap, while only one reference is retained here.
            _bitmap=null;
            _horizon=hzPremiumSkyline(sceneId,wk==5);
            try { _bitmap=Ui.loadResource(hzPremiumResource(key)); }
            catch(e) { }
        }
        dc.setClip(0,0,280,118);
        if (_bitmap!=null) {
            try { dc.drawBitmap(0,0,_bitmap); }
            catch(e2) { _assetKey=-1; _bitmap=null; fill(dc,0x000055,0,0,280,118); }
        } else {
            // Recover on the next minute rather than leaving a failed bitmap cached.
            _assetKey=-1;
            fill(dc,0x000055,0,0,280,118);
        }
        if (_bitmap!=null && (wk==1 || wk==2)) {
            if (_night) { stars(dc); }
            if (sx>=0) {
                var sunY=skyMotion(sy);
                sun(dc,sx,sunY,light);
                if ((scene==4 || scene==6 || scene==7) && (light==1 || light==3) &&
                    sunY+15>=skyline(sx) && sx>76 && skyline(sx)>18 && sunY<=skyline(sx)+4) {
                    glimmer(dc,sx,scene==4 ? 46 : (scene==6 ? 60 : 69));
                }
            }
            if (mx>=0 && phase>0) { moon(dc,mx,skyMotion(my),phase); }
        }
        if (wk==2) { thinClouds(dc); }
        if (wk==3 || wk==6 || wk==7) { rain(dc,wind,windLeft,wk==6); }
        if (wk==6) { lightning(dc,scene,landmark); }
        if (wk==4 || wk==7) { flakes(dc,wind,windLeft); }
        if (wk==9 || wk==10) { iceGlaze(dc,scene); }
        if (wk==10) { freezingRain(dc,wind,windLeft); }
        if (wk==11 || wk==12) { pellets(dc,wind,windLeft,wk==11); }
        if (wk==13) { dryHaze(dc,wind,windLeft); }
        if (wind) {
            gust(dc,scene,windLeft,wk);
            windMarker(dc);
        }
        dc.clearClip();
    }
    function skyline(x) {
        if (x<0 || x>=280 || _horizon==null) { return 0; }
        return _horizon[(x/20).toNumber()];
    }
    function skyMotion(virtualY) {
        // Use the regional (unobstructed) horizon for the projected rise/set
        // curve, then cut each disk against the actual foreground skyline.
        // Do not snap an orb to the top of a passing steeple or tree.
        var geo=0;
        for(var i=0;i<14;i++){ if (_horizon[i]>geo) { geo=_horizon[i]; } }
        return hzClamp(geo-(87-virtualY),10,88);
    }
    function skyLine(dc,c,left,right,y) {
        var x=left;
        while (x<=right) {
            if (y<skyline(x)) {
                var end=x;
                while (end<right && y<skyline(end+1)) { end++; }
                line(dc,c,x,y,end,y);
                x=end+1;
            } else { x++; }
        }
    }
    function stars(dc) {
        for (var i=0;i<12;i++) {
            var ax=42+(i*91+23)%198; var ay=9+(i*47+7)%48;
            if (ay+2<skyline(ax)) { fill(dc,i%3==0 ? 0xFFFFFF : 0xAAAAFF,ax,ay,1+(i%3==0 ? 1 : 0),1); }
        }
    }
    function sun(dc,x,y,light) {
        var twilight=light==1 || light==3;
        for(var py=-6;py<=6;py++){
            var ext=M.sqrt(36-py*py).toNumber();
            var c=twilight && py>=2 ? 0xFFAA55 : 0xFFFFAA;
            skyLine(dc,c,x-ext,x+ext,y+py);
        }
    }
    function moon(dc,x,y,phase) {
        var c=0xFFFFFF;
        var waxing=phase<=4;
        var coefficient=phase==1 || phase==7 ? 0.60 : (phase==2 || phase==6 ? 0.0 :
                           (phase==3 || phase==5 ? -0.60 : -1.0));
        for (var row=-6;row<=6;row++) {
            var ext=M.sqrt(36-row*row).toNumber();
            var split=(coefficient*ext).toNumber();
            if (waxing) { skyLine(dc,c,x+split,x+ext,y+row); }
            else { skyLine(dc,c,x-ext,x-split,y+row); }
        }
    }
    function glimmer(dc,x,y) {
        for(var j=0;j<7;j++){
            var dx=(j*5)%7-3+(j%2==0?j:0);
            line(dc,j%2==0 ? 0xFFAA55 : 0xFFFFAA,x-3-j+dx,y+j*3,x+3+j+dx,y+j*3);
        }
    }
    function thinClouds(dc) {
        // Open patches and no large overlay stripes; remain quiet against
        // detailed masters. In full clouds the offline color grade dominates.
        var c=_night ? 0x5555AA : 0xAAFFFF;
        for(var j=0;j<5;j++){
            var x=54+j*39;
            var y=11+(j*17)%25;
            skyLine(dc,c,x,x+17+j%3,y);
            skyLine(dc,c,x-4,x+25,y+1);
            if(j%2==0) { skyLine(dc,c,x+6,x+22,y+2); }
        }
    }
    function rain(dc,wind,windLeft,storm) {
        var sign=windLeft ? -1 : 1;
        var count=storm ? 38 : 32;
        // Two droplet planes. Thin distant marks leave the skyline readable;
        // a few longer foreground streaks carry the motion and depth.
        for(var i=0;i<count;i++) {
            var x=13+(i*53+7)%252;
            var y=7+(i*31+2)%99;
            var near=i%5==1 || i%7==1;
            var length=near ? 9+(i*5)%7 : 4+(i*3)%5;
            var drift=wind ? sign*((near?11:6)+i%4) : (near?-5:-3);
            var shade=_night ? (near?0xAAAAFF:0x5555AA) : (near?0xAAFFFF:0xAAAAFF);
            line(dc,shade,x,y,x+drift,y+length);
            if(near && i%4==1) {
                line(dc,0xFFFFFF,x+drift-1,y+length-2,x+drift,y+length);
            }
        }
        // Tiny splash crowns add a foreground plane, without painting out
        // the photo-derived ground or replacing a lake with a flat layer.
        var splash=_night ? 0x5555AA : 0xAAFFFF;
        for(var j=0;j<(storm?5:3);j++) {
            var px=62+(j*41+16)%152; var py=90+(j*13)%22;
            line(dc,splash,px-3,py,px+4,py);
            fill(dc,splash,px,py-2,1,1);
        }
    }
    function lightning(dc,scene,landmark) {
        // Scene-specific opening between towers, mountains or trees. The
        // cloud is illuminated from inside, and the bolt has no dark outline.
        var x=166; var y=15; var d=1; var h=51;
        switch (scene) {
            case 1: x=landmark==1 ? 211 : 181; y=21; d=-1; h=50; break;
            case 2: x=185; y=12; d=-1; h=53; break;
            case 3: x=151; y=13; d=1; h=53; break;
            case 4: x=191; y=16; d=1; h=48; break;
            case 5: x=146; y=16; d=-1; h=54; break;
            case 6: x=176; y=14; d=1; h=51; break;
            case 7: x=150; y=13; d=-1; h=51; break;
            case 8: x=130; y=16; d=-1; h=51; break;
            case 9: x=110; y=19; d=1; h=50; break;
        }
        cloudFlash(dc,x,y,d);
        var a=(h*0.14).toNumber(); var b=(h*0.24).toNumber();
        var c=(h*0.35).toNumber(); var e=(h*0.49).toNumber();
        var f=(h*0.60).toNumber(); var g=(h*0.74).toNumber();
        var j=(h*0.87).toNumber();
        // Uneven alternation and tapering read as a natural fork rather
        // than a bold UI bolt. Keep the 3px bright core in the first bends.
        var main=[[x,y],[x+3*d,y+a],[x-3*d,y+b],[x+3*d,y+c],
                  [x-2*d,y+e],[x+6*d,y+f],[x-7*d,y+g],[x-4*d,y+j],[x-11*d,y+h]];
        var branch1=[[x+3*d,y+a],[x+13*d,y+b-1],[x+17*d,y+c],[x+24*d,y+e-1],[x+26*d,y+e+3]];
        var branch2=[[x-2*d,y+e],[x-12*d,y+e+3],[x-17*d,y+f+4],[x-24*d,y+g+2],[x-26*d,y+j-2]];
        var branch3=[[x-7*d,y+g],[x-1*d,y+j-3],[x+4*d,y+j],[x+6*d,y+h-1]];
        boltPath(dc,branch1,_night?0xAAAAFF:0xAAFFFF,0);
        boltPath(dc,branch2,0xAAAAFF,0);
        boltPath(dc,branch3,0xAAAAFF,0);
        boltPath(dc,main,0xFFFFFF,1);
        // Brief, small atmospheric white wisps remain fixed in a minute
        // frame. There is deliberately no simulated pulse or flashing.
        line(dc,0xAAFFFF,x-7*d,y-1,x-3*d,y-1);
        line(dc,0xAAFFFF,x+4*d,y+4,x+7*d,y+4);
    }
    function cloudFlash(dc,x,y,d) {
        var mid=_night?0x5555AA:0xAAAAFF;
        var bright=_night?0xAAAAFF:0xAAFFFF;
        // Wisps and irregular strokes make a broad flash in the clouds;
        // no box, outline, circular icon or solid halo around the strike.
        for (var k=0;k<11;k++) {
            var yy=y-11+k;
            var n=15+(k*11)%16;
            var drift=(k*7)%8-4;
            if (k%3==0) {
                line(dc,mid,x-n-9+drift,yy,x-8+drift,yy);
                line(dc,mid,x+7+drift,yy,x+n+6+drift,yy);
            } else {
                line(dc,mid,x-n+drift,yy,x+n/2+drift,yy);
                if (k%2==0) {
                    line(dc,mid,x+n/2+8+drift,yy,x+n+drift,yy);
                }
            }
        }
        for(var q=0;q<5;q++) {
            var oy=y-5+q;
            line(dc,bright,x-9-q,oy,x+8+(q*7)%8,oy);
            if(q%2==0) { fill(dc,bright,x+17*d,oy,2,1); }
        }
    }
    function boltPath(dc,points,color,pad) {
        for (var i=1;i<points.size();i++) {
            var p=points[i-1]; var q=points[i];
            var w=i<6 ? pad : 0;
            for (var dx=-w;dx<=w;dx++) {
                line(dc,color,p[0]+dx,p[1],q[0]+dx,q[1]);
            }
        }
    }

    function flakes(dc,wind,windLeft) {
        var d=windLeft ? -3 : 3;
        for(var i=0;i<36;i++) {
            var x=11+(i*41+11)%263;
            var y=8+(i*37+3)%104;
            var front=i%8==0 || i%11==0;
            var near=i%3==0;
            if (front) {
                // A few asymmetric flake arms stay distinct from the round
                // pellets of hail. Use the blue-white highlights sparingly.
                line(dc,0xAAFFFF,x-3,y,x+3,y);
                line(dc,0xAAFFFF,x,y-3,x,y+3);
                line(dc,0xFFFFFF,x-2,y-2,x+2,y+2);
                line(dc,0xFFFFFF,x+2,y-2,x-2,y+2);
                fill(dc,0xFFFFFF,x-1,y-1,2,2);
            } else {
                fill(dc,near?0xFFFFFF:0xAAFFFF,x,y,near?2:1,near?2:1);
                if (wind && i%4==0) { line(dc,0xAAAAFF,x+d,y+2,x,y); }
            }
        }
    }
    function iceGlaze(dc,scene) {
        // Separate irregular pools of cold sheen, low in the scene. The
        // shadows and interrupted glints keep the artwork underneath legible.
        var water=scene==4 || scene==6 || scene==7;
        var end=water ? 112 : 117;
        var fillColor=_night ? 0x0055AA : 0x55AAAA;
        var glint=_night ? 0x55AAFF : 0xAAFFFF;
        for(var i=0;i<6;i++) {
            var x=57+(i*47)%165;
            var y=end-10+(i*11)%7;
            var w=(water ? 6 : 8)+(i*7)%9;
            poly(dc,fillColor,[[x,y],[x+w-5,y-3],[x+w-2,y-1],[x+w+5,y],
                 [x+w+1,y+2],[x+w-4,y+2],[x+3,y+3]]);
            line(dc,glint,x+2,y,x+w-5,y-2);
            line(dc,glint,x+w-2,y,x+w+3,y);
            if(i%2==1) { fill(dc,0xFFFFFF,x+6,y-2,1,1); }
        }
    }
    function freezingRain(dc,wind,windLeft) {
        var drift=wind ? (windLeft ? -9 : 9) : -4;
        for(var i=0;i<31;i++){
            var x=12+(i*47+13)%254;
            var y=8+(i*29+7)%91;
            var front=i%4==0;
            var tail=front ? 9 : 5+(i*3)%4;
            var dx=front ? drift : (drift/2).toNumber();
            var c=_night?0x55AAFF:(front?0xAAFFFF:0x55FFFF);
            line(dc,c,x,y,x+dx,y+tail);
            if(front) {
                fill(dc,0xFFFFFF,x+dx,y+tail-1,1,2);
                fill(dc,0x55FFFF,x+dx-1,y+tail,3,1);
            }
        }
    }
    function pellets(dc,wind,windLeft,hail) {
        var direction=windLeft ? -1 : 1;
        var outer=_night ? 0x55AAFF : 0x55FFFF;
        var total=hail ? 22 : 27;
        for(var i=0;i<total;i++) {
            var x=12+(i*61+23)%252;
            var y=12+(i*41+2)%96;
            if(hail) {
                var r=i%4==0 ? 3 : 2;
                if(wind) { line(dc,0xAAFFFF,x-(r+3)*direction,y-4,x-(r-1)*direction,y-1); }
                poly(dc,outer,[[x-r,y-1],[x-1,y-r],[x+1,y-r],[x+r,y-1],
                               [x+r,y+1],[x+1,y+r],[x-1,y+r],[x-r,y+1]]);
                fill(dc,0xFFFFFF,x-1,y-1,2,2);
                if(r==3) { fill(dc,0xAAFFFF,x+1,y+1,2,1); }
            } else {
                if (i%4==0) { line(dc,0xAAFFFF,x-(wind?3*direction:1),y-2,x,y); }
                fill(dc,i%3==0?0xAAFFFF:0xFFFFFF,x,y,2,1+(i%3==0?1:0));
            }
        }
    }
    function dryHaze(dc,wind,windLeft) {
        // Airborne material has no claimed visibility threshold or warning.
        var c=_night ? 0x5555AA : 0xAAAAAA;
        for(var i=0;i<18;i++) {
            var x=21+(i*53+7)%235; var y=26+(i*29)%65;
            var w=wind ? 3 : 1;
            fill(dc,c,x-(windLeft?w:0),y,w,1);
        }
    }
    function windCrest(dc,x,y,d,w) {
        // A short, shaped breaking crest rather than a thin straight scratch.
        // Mirrored geometry carries the wind direction even during rain.
        var shadow=_night ? 0x0055AA : 0x005555;
        var white=_night ? 0xAAAAFF : 0xFFFFFF;
        var tint=_night ? 0x5555AA : 0xAAFFFF;
        poly(dc,shadow,[[x-3*d,y+3],[x+(w+3)*d,y+2],[x+(w+7)*d,y+4],[x+2*d,y+5]]);
        poly(dc,white,[[x,y],[x+(w-7)*d,y-1],[x+(w-3)*d,y-4],
            [x+(w+2)*d,y-3],[x+(w+5)*d,y-1],[x+(w+1)*d,y],[x+w*d,y+1],[x+3*d,y+1]]);
        line(dc,tint,x-4*d,y+2,x+4*d,y+2);
        fill(dc,tint,x+(w+6)*d,y-3,2,1);
    }
    function windGrass(dc,x,y,d,tall) {
        var ink=0x005500;
        var dark=_night ? 0x000000 : 0x005555;
        var light=_night ? 0xAAAAAA : 0xFFFFAA;
        // Three foreground stalks lean together. The stalk ends and stems
        // change direction without moving the base of the shore planting.
        for(var i=0;i<3;i++) {
            var bx=x+(i-1)*7;
            var height=tall-i*5;
            var kx=bx+7*d;
            var ky=y-height/2;
            var ex=bx+(21-i*3)*d;
            var ey=y-height;
            poly(dc,dark,[[bx-2,y],[bx+2,y],[kx+2,ky],[ex+2,ey],[ex-1,ey-2],[kx-2,ky-1]]);
            line(dc,light,bx,y-2,kx,ky);
            line(dc,light,kx,ky,ex,ey);
            poly(dc,ink,[[kx,ky],[kx+10*d,ky-3],[kx+14*d,ky-1],[kx+4*d,ky+1]]);
            poly(dc,light,[[ex-3*d,ey+1],[ex+4*d,ey-2],[ex+7*d,ey-2],[ex+2*d,ey+1]]);
        }
    }
    function windFlag(dc,x,y,d) {
        var white=_night ? 0xAAAAAA : 0xFFFFFF;
        var red=_night ? 0xAA5555 : 0xFF5555;
        line(dc,0x000000,x-1,y,x-1,y+27);
        line(dc,white,x,y,x,y+26);
        poly(dc,white,[[x,y],[x+9*d,y-2],[x+19*d,y],[x+25*d,y-2],
                       [x+25*d,y+3],[x+19*d,y+5],[x+9*d,y+3],[x,y+5]]);
        poly(dc,red,[[x,y+5],[x+9*d,y+3],[x+19*d,y+5],[x+25*d,y+3],
                     [x+25*d,y+8],[x+19*d,y+10],[x+9*d,y+8],[x,y+10]]);
    }
    function windStreak(dc,x,y,d,w) {
        var bright=_night ? 0xAAAAAA : 0xFFFFAA;
        var soft=_night ? 0x5555AA : 0xAAFFFF;
        line(dc,bright,x,y,x+(w-7)*d,y);
        line(dc,bright,x+(w-7)*d,y,x+(w-3)*d,y-2);
        line(dc,soft,x+3*d,y+2,x+(w-2)*d,y+2);
        fill(dc,bright,x+w*d,y-3,2,1);
    }
    function windMarker(dc) {
        // Fixed weather mark, not a directional arrow or a warning badge.
        // Positioned away from the lightning and below the round screen edge.
        poly(dc,0x000000,[[79,30],[104,30],[109,34],[109,46],[104,50],[79,50],[75,46],[75,34]]);
        poly(dc,0x000055,[[80,31],[103,31],[108,35],[108,45],[103,49],[80,49],[76,45],[76,35]]);
        var paper=0xAAFFFF;
        line(dc,paper,80,40,96,40); line(dc,paper,80,41,95,41);
        line(dc,paper,96,40,100,38); line(dc,paper,100,38,100,35);
        line(dc,paper,100,35,97,34); line(dc,paper,97,34,94,35);
        line(dc,paper,85,36,93,36);
        line(dc,paper,84,44,98,44); line(dc,paper,84,45,97,45);
        line(dc,paper,98,44,102,46); line(dc,paper,102,46,105,44);
    }
    function gust(dc,scene,left,wk) {
        var d=left ? -1 : 1;
        if (scene==4) {
            windCrest(dc,119,51,d,20);
            windCrest(dc,174,62,d,25);
            windCrest(dc,218,58,d,19);
            windCrest(dc,151,72,d,23);
            windCrest(dc,207,75,d,20);
            windGrass(dc,61,116,d,35);
        } else if (scene==6) {
            // Reserve room beside the Mazury pier; don't paint on the boards.
            windCrest(dc,161,67,d,19);
            windCrest(dc,197,75,d,22);
            windCrest(dc,176,90,d,24);
            windCrest(dc,154,101,d,18);
            windGrass(dc,left ? 57 : 227,116,d,33);
        } else if (scene==7) {
            windCrest(dc,115,74,d,21);
            windCrest(dc,178,78,d,23);
            windCrest(dc,146,91,d,24);
            windCrest(dc,199,97,d,22);
            windCrest(dc,130,103,d,16);
            windGrass(dc,left ? 60 : 220,117,d,35);
        } else {
            if (scene==1 || scene==2) { windFlag(dc,200,83,d); }
            else { windGrass(dc,left ? 65 : 214,117,d,31); }
            windStreak(dc,111,85,d,22);
            windStreak(dc,144,99,d,27);
            if (wk==1 || wk==2 || wk==5 || wk==8) { windStreak(dc,177,75,d,20); }
        }
    }
}
