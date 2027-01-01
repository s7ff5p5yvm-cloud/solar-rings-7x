using Toybox.Application;
using Toybox.Activity;
using Toybox.ActivityMonitor;
using Toybox.Graphics as G;
using Toybox.Math;
using Toybox.Position;
using Toybox.SensorHistory;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.Weather;
using Toybox.WatchUi;

class RetroApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() { return [new RetroView()]; }
}
class RetroView extends WatchUi.WatchFace {
    const INK = G.COLOR_BLACK;
    const PAPER = G.COLOR_WHITE;
    var tiny = G.FONT_XTINY;
    var small = G.FONT_TINY;
    var metric = G.FONT_SMALL;
    var clockFont = G.FONT_NUMBER_MEDIUM;
    var ok = false;
    var ringTicks = [[140,7,140,2],[154,5,154,3],[168,7,169,5],[182,11,183,9],[195,16,196,14],[206,25,209,20],[220,30,221,28],[231,39,232,37],[241,49,243,48],[250,60,252,59],[255,74,260,71],[264,85,266,84],[269,98,271,97],[273,112,275,111],[275,126,277,126],[273,140,278,140],[275,154,277,154],[273,168,275,169],[269,182,271,183],[264,195,266,196],[255,206,260,209],[250,220,252,221],[241,231,243,232],[231,241,232,243],[220,250,221,252],[206,255,209,260],[195,264,196,266],[182,269,183,271],[168,273,169,275],[154,275,154,277],[140,273,140,278],[126,275,126,277],[112,273,111,275],[98,269,97,271],[85,264,84,266],[74,255,71,260],[60,250,59,252],[49,241,48,243],[39,231,37,232],[30,220,28,221],[25,207,20,209],[16,195,14,196],[11,182,9,183],[7,168,5,169],[5,154,3,154],[7,140,2,140],[5,126,3,126],[7,112,5,111],[11,98,9,97],[16,85,14,84],[25,73,20,71],[30,60,28,59],[39,49,37,48],[49,39,48,37],[60,30,59,28],[74,25,71,20],[85,16,84,14],[98,11,97,9],[112,7,111,5],[126,5,126,3]];
    var body = "--";
    var hrHistory = [];
    var lastSamples = -1;
    var lastWeather = -1;
    var weather = null;
    var rise = "--:--";
    var set = "--:--";
    var solarDay = -1;
    var solarOffset = null;
    var solarLat = null;
    var solarLon = null;
    var loc = null;
    var days = ["NIEDZIELA","PONIEDZ.","WTOREK","ŚRODA","CZWARTEK","PIĄTEK","SOBOTA"];
    var months = ["STY","LUT","MAR","KWI","MAJ","CZE","LIP","SIE","WRZ","PAŹ","LIS","GRU"];
    var wx = ["Słonecznie","Chmury","Chmury","Deszcz","Śnieg","Wiatr","Burza","Deszcz/śn.","Mgła","Zamglenie","Grad","Przelotny","Burze","Opady","Mżawka","Ulewa","Śnieg","Śnieżyca","Deszcz/śn.","Deszcz/śn.","Pochmurno","Deszcz/śn.","Chmury","Pogodnie","Przelotny","Przelotny","Ulewa","Moż. deszcz","Moż. burza","Mgła","Pył","Mżawka","Tornado","Dym","Lód","Piasek","Szkwał","Pył","Popiół","Zamglenie","Pogodnie","Huragan","Burza","Moż. śnieg","Deszcz/śn.","Moż. deszcz","Moż. śnieg","Deszcz/śn.","Śnieg","Marznący","Mokry śn.","Lód/śnieg","Chmury","Brak pog."];
    function initialize() { WatchFace.initialize(); }
    function onLayout(dc) {
        try {
            tiny=WatchUi.loadResource(Rez.Fonts.Tiny);
            small=WatchUi.loadResource(Rez.Fonts.Small);
            metric=WatchUi.loadResource(Rez.Fonts.Metric);
            clockFont=WatchUi.loadResource(Rez.Fonts.Clock);
            ok=true;
        } catch(e) { ok=false; }
    }
    function txt(dc,x,y,f,s,maxWidth) {
        if (dc.getTextWidthInPixels(s,f)>maxWidth) { f=small; }
        if (dc.getTextWidthInPixels(s,f)>maxWidth) { f=tiny; }
        if (dc.getTextWidthInPixels(s,f)>maxWidth) {
            s="--";
        }
        dc.drawText(x,y,f,s,G.TEXT_JUSTIFY_CENTER|G.TEXT_JUSTIFY_VCENTER);
    }
    function num(v) { return v==null ? "--" : v.format("%d"); }
    function clockText(m) {
        if (m==null) { return "--:--"; }
        var a=Gregorian.info(m,Time.FORMAT_SHORT);
        return a.hour.format("%02d")+":"+a.min.format("%02d");
    }
    function solar(now,date,stamp) {
        var day=date.year*10000+date.month*100+date.day;
        var clock=System.getClockTime();
        var offset=clock.timeZoneOffset+clock.dst;
        if(lastWeather<0 || stamp<lastWeather || stamp-lastWeather>=300 || day!=solarDay || offset!=solarOffset) {
            lastWeather=stamp;
            try { weather=Weather.getCurrentConditions(); } catch(e) { weather=null; }
            var p=weather==null ? null : weather.observationLocationPosition;
            if(p==null) {
                try { var a=Activity.getActivityInfo(); if(a!=null){p=a.currentLocation;} } catch(e) {}
                if(p==null) { try { var q=Position.getInfo(); if(q!=null){p=q.position;} } catch(e) {} }
            }
            if(p!=null){loc=p;}
            if(day!=solarDay || offset!=solarOffset) { rise="--:--";set="--:--"; }
            if(loc==null) { solarDay=day;solarOffset=offset;return; }
            try {
                var coords=loc.toDegrees();
                if(day!=solarDay || offset!=solarOffset || coords[0]!=solarLat || coords[1]!=solarLon || rise.equals("--:--")) {
                    rise=clockText(Weather.getSunrise(loc,now));
                    set=clockText(Weather.getSunset(loc,now));
                    solarDay=day;solarOffset=offset;solarLat=coords[0];solarLon=coords[1];
                }
            } catch(e) { rise="--:--";set="--:--";solarDay=day;solarOffset=offset; }
        }
    }
    function samples(stamp) {
        if(lastSamples>=0 && stamp>=lastSamples && stamp-lastSamples<120){return;}
        lastSamples=stamp;
        body="--";
        try {
            var bb=SensorHistory.getBodyBatteryHistory({:period=>new Time.Duration(3600),:order=>SensorHistory.ORDER_NEWEST_FIRST});
            if(bb!=null) {
                for(var i=0;i<24;i++){
                    var b=bb.next();if(b==null){break;}
                    if(b.data!=null && b.data>=5 && b.data<=100){body=b.data.toNumber().format("%d");break;}
                }
            }
        } catch(e) {}
        hrHistory=[];
        try {
            var it=ActivityMonitor.getHeartRateHistory(20,true);
            if(it!=null){
                for(var j=0;j<20;j++){
                    var h=it.next();if(h==null){break;}
                    hrHistory.add(h.heartRate!=null && h.heartRate>0 && h.heartRate<255 ? h.heartRate : null);
                }
            }
        } catch(e) { hrHistory=[]; }
    }
    function line(dc,x1,y1,x2,y2){dc.drawLine(x1,y1,x2,y2);}
    function ring(dc){
        dc.setColor(INK,G.COLOR_TRANSPARENT);dc.setPenWidth(8);dc.drawCircle(140,140,136);
        dc.setColor(PAPER,G.COLOR_TRANSPARENT);
        for(var i=0;i<ringTicks.size();i++){var t=ringTicks[i];dc.setPenWidth(i%5==0 ? 2 : 1);line(dc,t[0],t[1],t[2],t[3]);}
        dc.setPenWidth(1);dc.setColor(INK,G.COLOR_TRANSPARENT);
    }
    function bt(dc,connected){
        dc.setPenWidth(2);
        line(dc,140,12,140,27);line(dc,140,12,145,16);line(dc,145,16,135,24);
        line(dc,135,15,145,22);line(dc,145,22,140,27);
        if(!connected) {line(dc,131,12,149,27);}
        dc.setPenWidth(1);
    }
    function sun(dc,x,y,up){
        dc.setPenWidth(2);
        line(dc,x-13,y+10,x+13,y+10);
        line(dc,x-9,y+8,x-7,y+3);line(dc,x-7,y+3,x-3,y);line(dc,x-3,y,x+3,y);line(dc,x+3,y,x+7,y+3);line(dc,x+7,y+3,x+9,y+8);
        line(dc,x-15,y+2,x-11,y+4);line(dc,x-10,y-5,x-7,y-2);line(dc,x+10,y-5,x+7,y-2);line(dc,x+15,y+2,x+11,y+4);
        line(dc,x,y-4,x,y-13);
        if(up){line(dc,x,y-13,x-4,y-9);line(dc,x,y-13,x+4,y-9);}
        else {line(dc,x,y-4,x-4,y-8);line(dc,x,y-4,x+4,y-8);}
        dc.setPenWidth(1);
    }
    function heart(dc,x,y){
        dc.fillCircle(x-4,y-3,5);dc.fillCircle(x+4,y-3,5);
        dc.fillPolygon([[x-9,y-2],[x+9,y-2],[x,y+8]]);
    }
    function foot(dc,x,y){
        dc.fillEllipse(x-4,y-6,3,5);dc.fillEllipse(x+5,y+2,3,5);
    }
    function bodyIcon(dc,x,y){
        dc.setPenWidth(3);
        line(dc,x-9,y+3,x-8,y-2);line(dc,x-8,y-2,x-5,y-6);
        line(dc,x-3,y-8,x+3,y-8);line(dc,x+5,y-6,x+8,y-2);line(dc,x+8,y-2,x+9,y+3);
        dc.setPenWidth(1);
        dc.fillPolygon([[x+2,y-5],[x-4,y+2],[x,y+2],[x-2,y+9],[x+5,y],[x+1,y]]);
    }
    function bar(dc,x,y,w,h,val,goal,n){
        dc.drawRectangle(x,y,w,h);
        var ratio=0.0;
        if(val!=null && goal!=null && goal>0){ratio=val.toFloat()/goal;}
        if(ratio>1.0){ratio=1.0;}if(ratio<0){ratio=0;}
        var inner=w-4;
        for(var i=0;i<n;i++){
            var x0=x+2+(inner*i/n).toNumber();
            var x1=x+2+(inner*(i+1)/n).toNumber()-1;
            if(ratio*n>=i+1){dc.fillRectangle(x0,y+2,x1-x0,h-4);}
        }
    }
    function graph(dc,x,y,w,h){
        var lo=255;var hi=0;
        for(var i=0;i<hrHistory.size();i++){var n=hrHistory[i];if(n!=null){if(n<lo){lo=n;}if(n>hi){hi=n;}}}
        if(hi==0||hrHistory.size()<2){txt(dc,x+w/2,y+h/2,tiny,"--",w);return;}
        if(hi-lo<12){lo=lo-6;hi=hi+6;}
        var oldX=null;var oldY=null;
        for(var j=hrHistory.size()-1;j>=0;j--){
            var v=hrHistory[j];
            if(v==null){oldX=null;oldY=null;continue;}
            var px=x+((hrHistory.size()-1-j)*w.toFloat()/(hrHistory.size()-1)).toNumber();
            var py=y+h-((v-lo)*h.toFloat()/(hi-lo)).toNumber();
            if(oldX!=null){line(dc,oldX,oldY,px,py);}
            oldX=px;oldY=py;
        }
    }
    function safeClock(dc){
        dc.setColor(INK,PAPER);dc.clear();var c=System.getClockTime();
        dc.drawText(140,140,G.FONT_NUMBER_MEDIUM,c.hour.format("%02d")+":"+c.min.format("%02d"),G.TEXT_JUSTIFY_CENTER|G.TEXT_JUSTIFY_VCENTER);
    }
    function onUpdate(dc){
        if(!ok){safeClock(dc);return;}
        try {drawFace(dc);} catch(e){safeClock(dc);}
    }
    function drawFace(dc){
        var now=Time.now();var date=Gregorian.info(now,Time.FORMAT_SHORT);
        var stamp=now.value();solar(now,date,stamp);samples(stamp);
        var a=ActivityMonitor.getInfo();
        var steps=a==null ? null : a.steps;
        var stepGoal=a==null ? null : a.stepGoal;
        var week=a==null ? null : a.activeMinutesWeek;
        var minutes=week==null ? null : week.total;
        var weekGoal=a==null ? null : a.activeMinutesWeekGoal;
        var sys=System.getSystemStats();
        var pulse=null;
        try {var live=Activity.getActivityInfo();if(live!=null && live.currentHeartRate!=null && live.currentHeartRate>0 && live.currentHeartRate<255){pulse=live.currentHeartRate;}} catch(e) {}
        var connected=false;try {connected=System.getDeviceSettings().phoneConnected;} catch(e) {}
        var cond="Brak pog.";var temp="--°C";
        if(weather!=null){
            if(weather.condition!=null && weather.condition>=0 && weather.condition<wx.size()){cond=wx[weather.condition];}
            if(weather.temperature!=null){temp=weather.temperature.format("%.0f")+"°C";}
        }
        dc.setColor(INK,PAPER);dc.clear();
        dc.setColor(INK,G.COLOR_TRANSPARENT);dc.setPenWidth(1);
        line(dc,102,8,109,30);line(dc,109,30,171,30);line(dc,171,30,178,8);bt(dc,connected);
        txt(dc,140,42,small,date.day.format("%d")+" "+months[date.month-1],102);
        txt(dc,140,60,small,days[date.day_of_week-1],102);
        sun(dc,64,46,true);sun(dc,216,46,false);
        txt(dc,60,65,small,rise,56);txt(dc,220,65,small,set,56);
        // Angular panels, as in the approved design.
        dc.fillPolygon([[0,56],[39,76],[18,82],[0,82]]);
        dc.fillPolygon([[280,56],[241,76],[262,82],[280,82]]);
        dc.fillPolygon([[0,145],[22,149],[9,167],[0,167]]);
        dc.fillPolygon([[280,145],[258,149],[271,167],[280,167]]);
        line(dc,18,76,262,76);
        line(dc,15,149,134,149);line(dc,134,149,140,153);line(dc,140,153,146,149);line(dc,146,149,265,149);
        txt(dc,140,112,clockFont,date.hour.format("%02d")+":"+date.min.format("%02d"),239);
        line(dc,140,153,140,191);line(dc,18,191,262,191);
        foot(dc,33,166);txt(dc,40,182,tiny,"KROKI",48);
        txt(dc,92,163,metric,num(steps),88);bar(dc,61,177,67,10,steps,stepGoal,12);
        txt(dc,166,161,tiny,"TĘTNO",46);txt(dc,213,162,metric,num(pulse),48);
        heart(dc,247,161);txt(dc,247,178,tiny,"BPM",28);
        graph(dc,151,177,79,10);
        line(dc,95,191,95,246);line(dc,185,191,185,246);
        txt(dc,65,203,tiny,cond,59);txt(dc,66,222,metric,temp,59);
        txt(dc,140,204,tiny,"MIN INT.",84);
        var m=num(minutes);if(weekGoal!=null){m=m+"/"+num(weekGoal);}
        txt(dc,140,223,metric,m,86);bar(dc,102,237,76,8,minutes,weekGoal,10);
        txt(dc,214,202,tiny,"BODY",58);txt(dc,214,214,tiny,"BATTERY",58);
        txt(dc,201,230,metric,body,30);bodyIcon(dc,225,229);
        line(dc,95,246,86,252);line(dc,86,252,76,265);line(dc,185,246,194,252);line(dc,194,252,204,265);line(dc,95,246,185,246);
        var bat=sys.battery;
        txt(dc,140,253,tiny,bat.format("%.0f")+"% BATERIA",100);
        bar(dc,103,260,74,6,bat,100,10);
        ring(dc);
    }
}
