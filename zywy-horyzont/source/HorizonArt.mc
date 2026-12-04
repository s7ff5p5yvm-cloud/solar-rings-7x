using Toybox.Graphics as G;
using Toybox.Math as M;

class HorizonArt {
    private var _sky = 0;
    private var _halo = 0;
    private var _far = 0;
    private var _mid = 0;
    private var _near = 0;
    private var _detail = 0;
    private var _roof = 0;
    private var _cloud = 0;
    private var _snow = 0;
    private var _sun = 0;
    private var _night = false;
    private var _wetSnow = false;
    private var _spring = false;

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
        _wetSnow=wk==4 || (wk==7 && (month==12 || month<=2));
        var cold=month==12 || month<=2;
        _spring=month>=3 && month<=5 && !_wetSnow && !_night;
        var fall=month>=9 && month<=11;
        _sky = 0x55AAFF; _halo = 0xAAFFFF;
        _far = 0x5555AA; _mid = 0x005555; _near=0x005500;
        _detail=0x55AA55; _roof=0xAA5500; _cloud=0xFFFFFF;
        _snow=0xFFFFFF; _sun=0xFFFFAA;
        if (_spring) {_detail=0xAAFF55;}
        if (fall) {_near=0x555500; _mid=0xAA5500; _detail=0xFFAA55;}
        if (cold) {_detail=0x55AAAA; _mid=0x005555; _near=0x005555;}
        if (_wetSnow) {_far=0x5555AA; _mid=0x005555; _near=0x005555; _detail=0xAAFFFF;}
        if (light==1 || light==3) {
            _sky=0x5555AA; _halo=light==1 ? 0xFFAAAA : 0xFFAA55;
            _far=0x555555; _mid=0x005555; _near=0x000000;
            _detail=0x555555; _cloud=0xAAAAAA; _sun=light==1 ? 0xFFFFAA : 0xFFAA00;
        }
        if (_night) {
            _sky=0x000055; _halo=0x000055; _far=0x5555AA; _mid=0x005555;
            _near=0x000000; _detail=0x005555; _roof=0x555555;
            _cloud=0x555555; _snow=0xAAAAAA;
        }
        if (wk==0 || wk==3 || wk==4 || wk==6 || wk==7) {
            _sky=_night ? 0x000055 : (wk==6 ? 0x555555 : 0x5555AA);
            _halo=_night ? 0x000055 : (wk==6 ? 0x5555AA : 0xAAAAAA);
            _cloud=_night ? 0x000000 : 0x555555;
        } else if (wk==5) {
            _sky=_night ? 0x000055 : 0xAAAAAA;
            _halo=_night ? 0x555555 : (light==1 || light==3 ? 0xFFAAAA : 0xAAAAAA);
            _cloud=_night ? 0x555555 : 0xAAAAAA;
        }
        dc.setClip(0,0,280,118);
        fill(dc,_sky,0,0,280,118);
        // Flat color bands preserve the atmospheric contrast in direct sun.
        if (light==1 || light==3) {
            var left=light==1;
            var c=left ? 42 : 238;
            var edge=left ? -1 : 1;
            var warm=(wk==3 || wk==4 || wk==6 || wk==7 || wk==0 || wk==5) ? 0xAAAAAA : 0xAA55AA;
            poly(dc,warm,[[0,67],[44,54],[90,57],[134,65],[181,63],[228,60],[280,68],[280,105],[0,105]]);
            poly(dc,_halo,[[0,82],[42,78],[101,80],[152,77],[197,76],[243,70],[280,77],[280,95],[0,95]]);
            if (wk==1 || wk==2) {
                for(var b=0;b<8;b++) {
                    var dx=c+edge*(b*29-94);
                    var y=50+b*5;
                    line(dc,b%2==0 ? 0xFFAAAA : _halo,dx-15,y,dx+18+(b%3)*12,y);
                    if (b%3==1) { line(dc,_halo,dx-7,y+1,dx+19,y+1); }
                }
            }
        } else { fill(dc,_halo,0,72,280,34); }
        if (_night && (wk==1 || wk==2)) {
            for (var i=0;i<17;i++) {
                var ax=35+(i*91+23)%210; var ay=9+(i*47+7)%49;
                fill(dc,(i%3)==0 ? 0xFFFFFF : 0x55AAFF,ax,ay,1+(i%3==0 ? 1 : 0),1);
            }
        }
        if (sx>=0) { circle(dc,_sun,sx,sy,7); }
        if (mx>=0) { moon(dc,mx,my,phase); }
        if (wk==0 || wk==2 || wk==3 || wk==4 || wk==6 || wk==7) {
            var amount=wk==2 ? 3 : 6;
            for (var ci=0;ci<amount;ci++) {
                cloud(dc,26+ci*43,26+(ci*31)%35,wk==2 ? 30 : 53,_cloud);
            }
        }
        if (scene==4) { coast(dc,sx,sy,light,wind,windLeft); }
        else if (scene==1) { city(dc,landmark,wind,windLeft); }
        else if (scene==5) { fields(dc,wind,windLeft); }
        else { mountains(dc,scene==2,wind,windLeft); }
        if (wk==5) { fog(dc,light); }
        if (wk==3 || wk==6 || wk==7) { rain(dc,wind,windLeft,wk==6); }
        if (wk==4 || wk==7) { flakes(dc,wind); }
        dc.clearClip();
    }
    function cloud(dc,x,y,w,c) {
        poly(dc,c,[[x-w/2,y+5],[x-w/4,y-2],[x-3,y-2],[x+5,y-7],[x+16,y-7],
                   [x+22,y-1],[x+w/2,y+2],[x+w/2+8,y+7],[x-w/2,y+7]]);
    }
    function moon(dc,x,y,phase) {
        var c=0xFFFFFF;
        var waxing=phase<=4;
        var coefficient=phase==1 || phase==7 ? 0.60 : (phase==2 || phase==6 ? 0.0 :
                           (phase==3 || phase==5 ? -0.60 : -1.0));
        for (var row=-6;row<=6;row++) {
            var ext=M.sqrt(36-row*row).toNumber();
            var split=(coefficient*ext).toNumber();
            if (waxing) { line(dc,c,x+split,y+row,x+ext,y+row); }
            else { line(dc,c,x-ext,y+row,x-split,y+row); }
        }
    }
    function mountains(dc,town,wind,windLeft) {
        poly(dc,_far,[[0,86],[23,69],[44,64],[63,66],[88,51],[109,61],[135,56],
             [153,47],[169,52],[181,62],[205,63],[222,74],[248,62],[280,76],[280,118],[0,118]]);
        poly(dc,_mid,[[0,92],[27,87],[57,79],[68,80],[91,82],[109,77],[124,84],
             [149,77],[162,71],[184,75],[208,85],[231,83],[251,77],[280,85],[280,118],[0,118]]);
        if (_wetSnow) {
            poly(dc,_snow,[[65,66],[88,51],[109,61],[96,60],[92,64],[85,58],[80,63],[77,65]]);
            poly(dc,_snow,[[134,58],[153,47],[169,52],[181,62],[168,57],[162,58],[155,53],[144,57]]);
        }
        poly(dc,_near,[[0,101],[34,100],[56,94],[85,98],[110,105],
                        [141,103],[162,96],[181,94],[212,101],[250,93],[280,99],[280,118],[0,118]]);
        if (town) {
            var cabinColor=_night ? 0x555555 : 0xAAAA55;
            house(dc,65,112,21,9,cabinColor);
            house(dc,89,116,22,10,_wetSnow ? _snow : 0xAAAAAA);
            house(dc,117,109,26,12,cabinColor);
            house(dc,143,118,20,11,0xAAAAAA);
            house(dc,172,111,21,10,cabinColor);
            house(dc,195,118,20,10,0xAAAAAA);
            tower(dc,138,103,10,18,false);
        } else {
            var bend=wind ? (windLeft ? -5 : 5) : 0;
            for(var i=0;i<13;i++) { tree(dc,18+i*19,113+(i*11)%4,10+(i*17)%19,bend); }
            poly(dc,_wetSnow ? _snow : 0xAAAA55,[[133,117],[157,117],[175,110],[164,105],
                [170,103],[174,106],[181,110]]);
        }
        if (_spring) { blooms(dc); }
    }
    function blooms(dc) {
        for(var i=0;i<15;i++) {
            var x=38+(i*29+7)%203; var y=109+i%8;
            fill(dc,i%3==0 ? 0xFFAAAA : 0xFFFFAA,x,y,2,1);
        }
    }
    function city(dc,mark,wind,windLeft) {
        poly(dc,_far,[[0,88],[35,80],[67,86],[103,81],[151,87],[183,90],[224,78],[262,83],[280,82],[280,118],[0,118]]);
        for(var i=0;i<20;i++) {
            var x=14+i*13; var h=8+(i*13)%24;
            fill(dc,i%2==0 ? 0x555555 : 0x005555,x,113-h,10,h+5);
            if (i%3==1) { line(dc,_detail,x+2,112-h,x+8,112-h); }
        }
        for(var j=0;j<12;j++) {
            var xx=18+j*22;
            house(dc,xx,117,20,7+(j*13)%12,_night ? 0x555555 : (j%2==0 ? 0xAA5500 : 0xAAAAAA));
        }
        if (mark==1) {
            house(dc,111,116,61,23,_night ? 0x555555 : 0xAA5500);
            tower(dc,116,112,17,48,true); tower(dc,143,112,18,38,false);
        } else {
            var hc=_night ? 0x555555 : 0xAAAAAA;
            fill(dc,hc,105,66,21,52); fill(dc,_mid,128,78,27,40);
            fill(dc,hc,160,63,18,55);
            line(dc,_detail,168,62,168,52);
            for (var yy=80;yy<=106;yy+=9) {
                fill(dc,_night ? 0xFFAA55 : 0x000055,108,yy,13,2);
                fill(dc,_night ? 0xFFAA55 : 0x000055,162,yy-5,11,2);
            }
        }
        var pole=210;
        line(dc,0x555555,pole,78,pole,105);
        var flagDir=windLeft ? -1 : 1;
        if (wind) {
            poly(dc,0xFFFFFF,[[pole,78],[pole+flagDir*18,78],[pole+flagDir*15,82],[pole,83]]);
            poly(dc,0xFF5555,[[pole,83],[pole+flagDir*15,82],[pole+flagDir*17,86],[pole,86]]);
        }
    }
    function fields(dc,wind,windLeft) {
        poly(dc,_far,[[0,80],[33,73],[64,75],[99,79],[139,70],[172,68],[219,70],[249,77],[280,81],[280,118],[0,118]]);
        poly(dc,_mid,[[0,94],[34,84],[71,82],[112,88],[146,95],[183,89],[237,86],[280,88],[280,118],[0,118]]);
        poly(dc,_wetSnow ? _snow : _near,[[0,104],[50,98],[103,97],[139,100],[187,96],[219,94],[250,99],[280,103],[280,118],[0,118]]);
        for(var i=0;i<8;i++) {
            line(dc,_wetSnow ? 0x55AAAA : _detail,121+i*5,103,37+i*29,117);
        }
        var bend=wind ? (windLeft ? -5 : 5) : 0;
        tree(dc,56,107,20,bend); tree(dc,66,108,12,bend);
        tree(dc,214,105,31,bend); tree(dc,227,104,15,bend);
        if (_spring) { blooms(dc); }
    }
    function coast(dc,sx,sy,light,wind,windLeft) {
        fill(dc,_night ? 0x000055 : 0x0055AA,0,86,280,32);
        line(dc,_night ? 0x5555AA : 0x55AAAA,0,86,280,86);
        var foam=_night ? 0x5555AA : (wind ? 0xFFFFFF : 0x55AAAA);
        for(var i=0;i<19;i++) {
            var px=(i*67+31)%269; var py=90+(i*19)%28;
            line(dc,foam,px,py,px+5+(i*17)%13,py);
            if (wind && i%4==0) { line(dc,foam,px,py-1,px+4,py-1); }
        }
        if(sx>=0 && sy>60 && (light==1 || light==3)) {
            for(var j=0;j<8;j++){
                var dx=j%2==0 ? -j : j;
                line(dc,j%2==0 ? 0xFFFF55 : 0xFFAA00,sx-4-j+dx,88+j*4,sx+3+j+dx,88+j*4);
            }
        }
        poly(dc,_night ? 0x000000 : 0xAAAA55,[[0,101],[25,96],[55,99],[78,104],[110,106],
               [134,116],[188,117],[240,114],[280,112],[280,118],[0,118]]);
        var bend=wind ? (windLeft ? -11 : 11) : 2;
        for(var k=0;k<8;k++) {
            var gx=38+k*7;
            var gy=90-(k*13)%16;
            line(dc,_near,gx,117,gx+bend,gy);
            line(dc,_near,gx+bend,gy,gx+bend+(k%2==0 ? 4 : -4),gy-6);
        }
    }
    function tree(dc,x,y,h,bend) {
        var w=(h/4).toNumber();
        poly(dc,_near,[[x+bend,y-h],[x-w,y-7],[x-w-2,y],[x+w+3,y]]);
        poly(dc,_night ? 0x005555 : _detail,[[x+bend,y-h],[x-1,y-2],[x+w+2,y-2]]);
        if (_wetSnow) {
            poly(dc,_snow,[[x+bend,y-h],[x-3,y-h+10],[x+3,y-h+8],[x+8,y-h+11]]);
            line(dc,_snow,x-w,y-5,x+3,y-6);
        }
    }
    function house(dc,x,y,w,h,c) {
        var roof=_wetSnow ? _snow : _roof;
        fill(dc,c,x,y-h,w,h);
        poly(dc,roof,[[x-3,y-h],[x+w/2,y-h-8],[x+w+3,y-h]]);
        var win=_night ? 0xFFAA55 : 0x000055;
        fill(dc,win,x+3,y-h+3,4,4); fill(dc,win,x+w-7,y-h+3,4,4);
    }
    function tower(dc,x,y,w,h,tall) {
        var c=_night ? 0x555555 : (_wetSnow ? _snow : 0xAA5500);
        fill(dc,c,x,y-h,w,h);
        poly(dc,_night ? 0x000000 : 0x000055,[[x-2,y-h],[x+w/2,y-h-(tall ? 22 : 13)],[x+w+2,y-h]]);
        if (tall) {
            line(dc,0xAA5500,x+w/2,y-h-22,x+w/2,y-h-28);
            line(dc,0xFFAA55,x+w/2-2,y-h-26,x+w/2+2,y-h-26);
        }
        for(var i=5;i<h-4;i+=10) {
            fill(dc,_night ? 0xFFAA55 : 0x000055,x+w/2-2,y-h+i,5,6);
        }
    }
    function fog(dc,light) {
        var a=_night ? 0x555555 : 0xAAAAAA;
        var b=_night ? 0x005555 : 0xAAAAFF;
        if (light==1) {
            poly(dc,0xFFAAAA,[[0,49],[42,49],[99,58],[170,58],[63,64],[0,61]]);
        } else if (light==3) {
            poly(dc,0xFFAAAA,[[109,60],[175,55],[238,48],[280,48],[280,57],[212,62]]);
        }
        poly(dc,a,[[0,79],[67,73],[120,78],[180,73],[280,74],[280,79],[180,80],[114,83],[44,81],[0,86]]);
        poly(dc,b,[[0,93],[58,91],[115,92],[174,87],[220,90],[280,89],[280,94],[218,95],[151,96],[78,95],[0,98]]);
        poly(dc,a,[[0,107],[41,102],[93,103],[159,99],[224,104],[280,98],[280,101],[223,108],[168,104],[94,109],[39,106],[0,112]]);
    }
    function rain(dc,wind,windLeft,storm) {
        var d=wind ? (windLeft ? -10 : 10) : -4;
        for(var i=0;i<(storm ? 41 : 33);i++) {
            var x=15+(i*53+7)%252; var y=8+(i*31+2)%102;
            line(dc,i%3==0 ? 0xFFFFFF : 0xAAFFFF,x,y,x+d,y+5+(i%4));
        }
        if(storm) {
            poly(dc,0xFFFFAA,[[193,24],[185,42],[192,42],[185,57],[207,37],[198,37],[203,24]]);
        }
    }
    function flakes(dc,wind) {
        for(var i=0;i<30;i++) {
            var x=10+(i*41+11)%267;
            var y=9+(i*37+3)%106;
            fill(dc,_snow,x,y,i%3==0 ? 2 : 1,i%3==0 ? 2 : 1);
            if(i%5==0) {
                line(dc,_snow,x-2,y,x+2,y); line(dc,_snow,x,y-2,x,y+2);
            } else if (wind && i%4==0) { line(dc,_snow,x-2,y+1,x,y); }
        }
    }
}
