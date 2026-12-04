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
        var d=wind ? (windLeft ? -8 : 8) : -4;
        for(var i=0;i<(storm ? 38 : 32);i++) {
            var x=12+(i*53+7)%255; var y=8+(i*31+2)%102;
            var c=_night ? (i%2==0?0xAAAAFF:0x5555AA) : (i%4==0?0xFFFFFF:0xAAAAFF);
            line(dc,c,x,y,x+d,y+5+(i%4));
        }
    }
    function lightning(dc,scene,landmark) {
        // Scene-specific opening away from the city towers, castle, or tall
        // trees. The branched stroke is fixed throughout the weather state.
        var x=166; var y=19; var d=1; var h=43;
        switch (scene) {
            case 1: x=landmark==1 ? 207 : 181; y=24; d=-1; h=39; break;
            case 2: x=185; y=17; d=-1; h=44; break;
            case 3: x=151; y=15; d=1; h=44; break;
            case 4: x=185; y=19; d=1; h=37; break;
            case 5: x=146; y=18; d=-1; h=45; break;
            case 6: x=176; y=16; d=1; h=42; break;
            case 7: x=150; y=16; d=-1; h=40; break;
            case 8: x=124; y=19; d=-1; h=39; break;
            case 9: x=105; y=20; d=1; h=37; break;
        }
        var a=(h*0.16).toNumber(); var b=(h*0.30).toNumber();
        var c=(h*0.42).toNumber(); var e=(h*0.61).toNumber();
        var f=(h*0.77).toNumber(); var g=(h*0.90).toNumber();
        // Sparse lilac branches and narrow white main channel on a cool
        // edge; static vector lines require no assets or animation ticks.
        var fork=0xAAAAFF;
        line(dc,fork,x+3*d,y+a,x-3*d,y+b);
        line(dc,fork,x-3*d,y+b,x-11*d,y+c-2);
        line(dc,fork,x-11*d,y+c-2,x-13*d,y+e-1);
        line(dc,0x5555AA,x-7*d,y+c-1,x-16*d,y+c+4);
        line(dc,fork,x+12*d,y+e,x+20*d,y+e+1);
        line(dc,fork,x+20*d,y+e+1,x+25*d,y+f-1);
        line(dc,0xAAAAFF,x+25*d,y+f-1,x+26*d,y+g-2);
        line(dc,0x5555AA,x+20*d,y+e+1,x+24*d,y+e-3);
        line(dc,fork,x+7*d,y+f,x+4*d,y+g);
        line(dc,fork,x+4*d,y+g,x-2*d,y+g+2);
        var edge=0x5555AA;
        line(dc,edge,x+d,y,x+4*d,y+a);
        line(dc,edge,x+4*d,y+a,x+3*d,y+b);
        line(dc,edge,x+3*d,y+b,x+9*d,y+c);
        line(dc,edge,x+9*d,y+c,x+13*d,y+e);
        line(dc,edge,x+13*d,y+e,x+8*d,y+f);
        line(dc,edge,x+8*d,y+f,x+10*d,y+g);
        var core=0xFFFFFF;
        line(dc,core,x,y,x+3*d,y+a);
        line(dc,core,x+3*d,y+a,x+2*d,y+b);
        line(dc,core,x+2*d,y+b,x+8*d,y+c);
        line(dc,core,x+8*d,y+c,x+12*d,y+e);
        line(dc,core,x+12*d,y+e,x+7*d,y+f);
        line(dc,core,x+7*d,y+f,x+9*d,y+g);
        line(dc,fork,x+9*d,y+g,x+6*d,y+h);
    }
    function flakes(dc,wind,windLeft) {
        var d=windLeft ? -3 : 3;
        for(var i=0;i<35;i++) {
            var x=10+(i*41+11)%267;
            var y=9+(i*37+3)%106;
            fill(dc,0xFFFFFF,x,y,i%3==0 ? 2 : 1,i%3==0 ? 2 : 1);
            if(i%7==0) {
                line(dc,0xFFFFFF,x-2,y,x+2,y); line(dc,0xFFFFFF,x,y-2,x,y+2);
            } else if (wind && i%4==0) { line(dc,0xAAAAFF,x+d,y+2,x,y); }
        }
    }
    function iceGlaze(dc,scene) {
        // Recognizable shallow glass-like ribbons low in the scene. The
        // water view only picks up reflections near the foreground edge.
        var water=scene==4 || scene==6 || scene==7;
        var end=water ? 112 : 117;
        var fillColor=_night ? 0x0055AA : 0x55AAAA;
        var glint=_night ? 0x55AAFF : 0xAAFFFF;
        for(var i=0;i<6;i++) {
            var x=57+(i*47)%165;
            var y=end-9+(i*11)%8;
            var w=(water ? 6 : 8)+(i*7)%7;
            poly(dc,fillColor,[[x,y],[x+w-4,y-2],[x+w+5,y],[x+w-3,y+3],[x+2,y+2]]);
            line(dc,glint,x+2,y,x+w-2,y-1);
        }
    }
    function freezingRain(dc,wind,windLeft) {
        var dx=wind ? (windLeft ? -8 : 8) : -3;
        for(var i=0;i<31;i++){
            var x=12+(i*47+13)%254;
            var y=8+(i*29+7)%91;
            var d=4+(i*3)%4;
            line(dc,_night ? 0x55AAFF : 0xAAFFFF,x,y,x+dx,y+d);
            if(i%3==0) { fill(dc,0x55FFFF,x+dx,y+d,2,1); }
        }
    }
    function pellets(dc,wind,windLeft,hail) {
        var d=windLeft ? -1 : 1;
        var outer=_night ? 0x55AAFF : 0x55FFFF;
        var total=hail ? 22 : 27;
        for(var i=0;i<total;i++) {
            var x=12+(i*61+23)%252;
            var y=12+(i*41+2)%96;
            if(hail) {
                if(wind) { line(dc,0xAAFFFF,x-4*d,y-3,x-d,y-1); }
                poly(dc,outer,[[x,y-2],[x+2,y],[x,y+2],[x-2,y]]);
                fill(dc,0xFFFFFF,x-1,y-1,2,2);
            } else {
                if (i%4==0) { line(dc,0xAAFFFF,x-(wind?3*d:1),y-2,x,y); }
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
