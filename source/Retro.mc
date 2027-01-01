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
    var wx = ["Słonecznie","Chmury","Chmury","Deszcz","Śnieg","Wiatr","Burza","Deszcz/śn.","Mgła","Zamglenie","Grad","Przelotny","Burze","Opady","Mżawka","Ulewa","Śnieg","Śnieżyca","Deszcz/śn.","Deszcz/śn.","Pochmurno","Deszcz/śn.","Chmury","Pogodnie","Przelotny","Przelotny","Ulewa","Moż. deszcz","Moż. burza","Mgła","Pył","Mżawka","Tornado","Dym","Lód","Piasek","Szkwał","Pył","Popiół","Zamglenie","Pogodnie","Huragan","Burza","Moż. śnieg","Deszcz/śn.","Moż. deszcz","Moż. śnieg","Deszcz/śn.","Śnieg","Marznący","Mokry śn.","Lód/śnieg","Chmury","Brak danych"];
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
    function bt(dc,connected){
        dc.setPenWidth(2);
        line(dc,140,6,140,23);line(dc,140,6,146,11);line(dc,146,11,134,20);
        line(dc,134,9,146,18);line(dc,146,18,140,23);
        if(!connected) {line(dc,130,7,150,23);}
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
        dc.fillEllipse(x-4,y-7,4,7);dc.fillEllipse(x+1,y+1,4,7);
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
        var cond="Brak danych";var temp="--°C";
        if(weather!=null){
            if(weather.condition!=null && weather.condition>=0 && weather.condition<wx.size()){cond=wx[weather.condition];}
            if(weather.temperature!=null){temp=weather.temperature.format("%.0f")+"°C";}
        }
        dc.setColor(INK,PAPER);dc.clear();
        dc.setColor(INK,G.COLOR_TRANSPARENT);dc.setPenWidth(1);
        line(dc,104,4,109,26);line(dc,109,26,171,26);line(dc,171,26,176,4);bt(dc,connected);
        txt(dc,140,38,small,date.day.format("%d")+" "+months[date.month-1],102);
        txt(dc,140,56,small,days[date.day_of_week-1],102);
        sun(dc,50,45,true);sun(dc,230,45,false);
        txt(dc,50,66,small,rise,55);txt(dc,230,66,small,set,55);
        dc.setPenWidth(2);line(dc,18,76,262,76);line(dc,1,149,279,149);dc.setPenWidth(1);
        txt(dc,140,111,clockFont,date.hour.format("%02d")+":"+date.min.format("%02d"),246);
        line(dc,140,149,140,191);line(dc,10,191,270,191);
        foot(dc,26,167);txt(dc,35,183,tiny,"KROKI",48);
        txt(dc,92,162,metric,num(steps),90);bar(dc,58,177,70,10,steps,stepGoal,12);
        txt(dc,166,161,tiny,"TĘTNO",46);txt(dc,213,162,metric,num(pulse),48);
        heart(dc,256,160);txt(dc,253,176,tiny,"BPM",28);
        graph(dc,151,177,79,10);
        line(dc,95,191,95,246);line(dc,185,191,185,246);
        txt(dc,58,204,tiny,cond,70);txt(dc,62,224,metric,temp,63);
        txt(dc,140,204,tiny,"MIN INT.",84);
        var m=num(minutes);if(weekGoal!=null){m=m+"/"+num(weekGoal);}
        txt(dc,140,223,metric,m,86);bar(dc,102,237,76,8,minutes,weekGoal,10);
        txt(dc,220,201,tiny,"BODY",64);txt(dc,220,212,tiny,"BATTERY",64);
        txt(dc,212,230,metric,body,41);bodyIcon(dc,243,229);
        line(dc,95,246,86,252);line(dc,86,252,76,265);line(dc,185,246,194,252);line(dc,194,252,204,265);line(dc,95,246,185,246);
        var bat=sys.battery;
        txt(dc,140,254,tiny,bat.format("%.0f")+"% BATERIA",100);
        bar(dc,96,264,88,7,bat,100,10);
    }
}
