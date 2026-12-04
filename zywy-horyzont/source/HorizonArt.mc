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
        if (wk==4 || wk==7) { flakes(dc,wind,windLeft); }
        if (wk==9 || wk==10) { iceGlaze(dc,scene); }
        if (wk==10) { freezingRain(dc,wind,windLeft); }
        if (wk==11 || wk==12) { pellets(dc,wind,windLeft,wk==11); }
        if (wk==13) { dryHaze(dc,wind,windLeft); }
        if (wind) { gust(dc,scene,windLeft,wk); }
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
        if(storm) {
            poly(dc,0xFFFFAA,[[193,24],[185,42],[192,42],[185,57],[207,37],[198,37],[203,24]]);
        }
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
    function gust(dc,scene,left,wk) {
        if (scene==4 || scene==6 || scene==7) {
            // Sea has whitecaps; lakes get shorter, less bright water ripples.
            var sea=scene==4;
            var top=sea ? 48 : (scene==6 ? 62 : 71);
            for(var i=0;i<(sea ? 10 : 7);i++){
                var px=(sea ? 70 : 125)+(i*57+23)%(sea ? 186 : 92);
                var py=top+(i*11)%(sea ? 24 : 15);
                var c=_night ? 0x5555AA : (sea ? 0xFFFFFF : 0xAAFFFF);
                line(dc,c,px,py,px+(sea ? 4 : 2)+(i*9)%(sea ? 10 : 6),py);
            }
        } else if (wk!=3 && wk!=4 && wk!=6 && wk!=7 && wk!=10 && wk!=11 && wk!=12) {
            var d=left ? -1 : 1;
            var c=_night ? 0xAAAAFF : 0xFFFFAA;
            for(var j=0;j<6;j++){
                var x=59+(j*57)%165;
                var y=82+(j*17)%22;
                line(dc,c,x,y,x+4*d,y-1);
                line(dc,c,x+4*d,y-1,x+8*d,y-1);
            }
        }
    }
}
