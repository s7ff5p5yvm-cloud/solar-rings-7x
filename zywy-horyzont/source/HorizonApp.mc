using Toybox.Application as App;
using Toybox.Activity as Activity;
using Toybox.ActivityMonitor as Monitor;
using Toybox.Graphics as G;
using Toybox.Math as M;
using Toybox.Position as Position;
using Toybox.SensorHistory as History;
using Toybox.System as S;
using Toybox.Time as Time;
using Toybox.Time.Gregorian as Calendar;
using Toybox.WatchUi as Ui;
using Toybox.Weather as Weather;

function hzClamp(v,lo,hi) { return v < lo ? lo : (v > hi ? hi : v); }
function hzTwo(n) { return n < 10 ? "0"+n.toString() : n.toString(); }
function hzNum(n) { return n == null ? "—" : M.round(n.toFloat()).toNumber().toString(); }
function hzTemp(n) { return n == null ? "—" : (n > 0 ? "+" : "") + hzNum(n) + "°"; }
function hzSteps(n) {
    if (n == null) { return "—"; }
    var a = n.toNumber();
    if (a < 1000) { return a.toString(); }
    if (a > 99999) { return (a/1000).toNumber().toString()+"k"; }
    return (a/1000).toNumber().toString()+" "+(a%1000).format("%03d");
}
function hzFresh(now,moment,limit) {
    if (moment == null) { return false; }
    var age = now - moment.value();
    return age >= -300 && age <= limit;
}
function hzSceneAt(lat,lon) {
    // Deliberately coarse on-device regions, not administrative GIS boundaries.
    // 1 Kraków/large city, 2 mountain town, 3 mountains/forest, 4 Baltic, 5 fields.
    if (!(lat >= 48.95 && lat <= 54.95 && lon >= 14.1 && lon <= 24.2)) { return 5; }
    if (lat > 54.30 && lat < 54.39 && lon > 18.53 && lon < 18.75) { return 1; } // Gdańsk centrum
    if (lat > 53.90 && ((lon < 15.20) || (lon < 18.00 && lat > 54.10) ||
        (lon < 18.86 && lat > 54.35) || (lon < 19.65 && lat > 54.32))) { return 4; }
    if (lat > 50.000 && lat < 50.115 && lon > 19.84 && lon < 20.065) { return 1; }
    if (lat > 49.586 && lat < 49.628 && lon > 19.92 && lon < 20.010) { return 2; } // Rabka
    if ((lat < 49.82 && lon > 18.80 && lon < 22.88) ||
        (lat < 50.88 && lon < 17.25)) { return 3; }
    if ((lat > 52.15 && lat < 52.32 && lon > 20.90 && lon < 21.17) ||
        (lat > 51.03 && lat < 51.17 && lon > 16.91 && lon < 17.15) ||
        (lat > 51.68 && lat < 51.85 && lon > 19.33 && lon < 19.58) ||
        (lat > 52.32 && lat < 52.48 && lon > 16.81 && lon < 17.04) ||
        (lat > 50.22 && lat < 50.34 && lon > 18.90 && lon < 19.10)) { return 1; }
    return 5;
}
function hzWeatherKind(c) {
    if (c == null) { return 0; } // neutral sky, not a claim of clear conditions
    if (c == 0 || c == 23 || c == 40) { return 1; }
    if (c == 1 || c == 5 || c == 22 || c == 52) { return 2; }
    if (c == 2 || c == 20) { return 8; } // no clear sun in mostly/fully cloudy skies
    if (c == 8 || c == 9 || c == 29 || c == 33 || c == 39) { return 5; }
    if (c == 6 || c == 12) { return 6; }
    if (c == 4 || c == 16 || c == 17 || c == 48) { return 4; }
    if (c == 7 || c == 10 || c == 18 || c == 19 || c == 21 ||
        c == 34 || c == 49 || c == 50 || c == 51) { return 7; }
    if (c == 3 || c == 11 || c == 14 || c == 15 || c == 24 || c == 25 || c == 26 || c == 31) { return 3; }
    return 0;
}

class HorizonApp extends App.AppBase {
    private var _view;
    function initialize() { AppBase.initialize(); }
    function getInitialView() {
        _view = new HorizonView();
        return [_view];
    }
    function onSettingsChanged() {
        if (_view != null) { _view.invalidate(); }
        Ui.requestUpdate();
    }
}

class HorizonView extends Ui.WatchFace {
    private var _minute = -1;
    private var _sceneMinute = -1;
    private var _clock = "";
    private var _date = "";
    private var _t = "—";
    private var _f = "—";
    private var _hr = "—";
    private var _hrHint = false;
    private var _steps = "—";
    private var _body = "—";
    private var _battery = 0;
    private var _month = 1;
    private var _kind = 0;
    private var _wind = false;
    private var _windLeft = false;
    private var _lastAuto = 5;
    private var _lastLat = null;
    private var _lastLon = null;
    private var _lat = null;
    private var _lon = null;
    private var _anchorScene = 5;
    private var _landmark = 0;
    private var _manual = 0;
    private var _skyOn = true;
    private var _solarDay = -1;
    private var _solarLat = null;
    private var _solarLon = null;
    private var _events = null;
    private var _rise = null;
    private var _set = null;
    private var _dawn = false;
    private var _count = "—";
    private var _light = 2;
    private var _sunX = -1;
    private var _sunY = -1;
    private var _moonX = -1;
    private var _moonY = -1;
    private var _phase = 0;
    private var _paint;
    private var _fontClock;
    private var _fontStat;
    private var _fontSmall;
    function initialize() {
        WatchFace.initialize();
        _paint = new HorizonArt();
        try {
            var stored = App.Storage.getValue("scene.auto");
            if (stored != null && stored >= 1 && stored <= 5) { _lastAuto = stored; }
        } catch(e) { }
    }
    function onLayout(dc) {
        _fontClock=Ui.loadResource(Rez.Fonts.Clock);
        _fontStat=Ui.loadResource(Rez.Fonts.Stat);
        _fontSmall=Ui.loadResource(Rez.Fonts.Small);
    }
    function onShow() { _minute = -1; }
    function invalidate() { _minute = -1; _sceneMinute = -1; }
    function onUpdate(dc) {
        var moment = Time.now();
        var now = moment.value();
        var min = (now/60).toNumber();
        if (min == _minute) { return; }
        _minute = min;
        syncClock(moment);
        if (_sceneMinute < 0 || min - _sceneMinute >= 5 || min < _sceneMinute) {
            _sceneMinute = min;
            syncScenery(now);
            syncBody();
        }
        try { _steps = hzSteps(Monitor.getInfo().steps); } catch(e) { _steps = "—"; }
        _hr = "—";
        try {
            var h=Activity.getActivityInfo().currentHeartRate;
            if (h != null && h > 0 && h < 255) { _hr=hzNum(h); }
        } catch(e2) { }
        _hrHint = false;
        if (_hr == "—") {
            try {
                var history=History.getHeartRateHistory({:period=>new Time.Duration(300), :order=>History.ORDER_NEWEST_FIRST});
                if (history!=null) {
                    var pulse=history.next();
                    for(var q=0; q<4 && pulse!=null; q++){
                        if (pulse.data!=null && pulse.data>0 && pulse.data<255 && hzFresh(now,pulse.when,300)) {
                            _hr=hzNum(pulse.data); _hrHint=true; break;
                        }
                        pulse=history.next();
                    }
                }
            } catch(e3) { }
        }
        _battery = hzClamp(S.getSystemStats().battery.toNumber(),0,100);
        syncSky(now);
        dc.setColor(G.COLOR_BLACK,G.COLOR_BLACK); dc.clear();
        _paint.draw(dc, _manual == 0 ? _anchorScene : _manual, _landmark, _month,
                    _kind, _wind, _windLeft, _light,
                    _sunX,_sunY,_moonX,_moonY,_phase);
        displayData(dc);
    }
    function syncClock(moment) {
        var c = S.getClockTime();
        var h = c.hour;
        if (!S.getDeviceSettings().is24Hour) { h = h%12; if (h == 0) { h=12; } }
        _clock = hzTwo(h) + ":" + hzTwo(c.min);
        var gi = Calendar.info(moment,Time.FORMAT_SHORT);
        _month=gi.month;
        var days=["ND","PN","WT","ŚR","CZ","PT","SB"];
        var months=["STY","LUT","MAR","KWI","MAJ","CZE","LIP","SIE","WRZ","PAŹ","LIS","GRU"];
        _date=days[gi.day_of_week-1]+" "+gi.day.toString()+" "+months[_month-1];
    }
    function syncBody() {
        _body="—";
        try {
            var it=History.getBodyBatteryHistory({:period=>new Time.Duration(1800), :order=>History.ORDER_NEWEST_FIRST});
            if (it != null) {
                var m=it.next();
                if (m != null && m.data != null && m.data >= 0 && m.data <= 100) { _body=hzNum(m.data); }
            }
        } catch(e) { }
    }
    function syncScenery(now) {
        _manual = 0; _skyOn = true;
        try {
            var manual=App.Properties.getValue("scene");
            if (manual != null && manual >= 0 && manual <= 5) { _manual=manual; }
            _skyOn=App.Properties.getValue("showSky") != false;
        } catch(e) { }
        _lat=null; _lon=null;
        _kind=0; _wind=false; _windLeft=false; _t="—"; _f="—";
        var pos = null;
        try {
            var w=Weather.getCurrentConditions();
            if (w != null && hzFresh(now,w.observationTime,10800)) {
                _kind=hzWeatherKind(w.condition);
                _t=hzTemp(w.temperature);
                _f=hzTemp(w.feelsLikeTemperature);
                _wind=w.windSpeed!=null && w.windSpeed >= 8.0;
                _windLeft=w.windBearing!=null && w.windBearing>=0 && w.windBearing<180;
                if (w.observationLocationPosition!=null) { pos=w.observationLocationPosition.toDegrees(); }
            }
        } catch(e2) { }
        // May read a recent existing fix (e.g. after outdoor activity), never
        // request one. Gives scenery and astronomy priority to the local fix.
        try {
            var p=Position.getInfo();
            if (p!=null && p.position!=null && hzFresh(now,p.when,1800)) {
                var fix=p.position.toDegrees();
                if (pos!=null && (M.abs(pos[0]-fix[0])>0.4 || M.abs(pos[1]-fix[1])>0.6)) {
                    // Weather belongs to a different location; do not draw it.
                    _kind=0; _wind=false; _windLeft=false; _t="—"; _f="—";
                }
                pos=fix;
            }
        } catch(e3) { }
        if (pos!=null && pos.size()>=2 && pos[0]>=-90.0 && pos[0]<=90.0 && pos[1]>=-180.0 && pos[1]<=180.0) {
            _lat=pos[0]; _lon=pos[1];
            if (_lastLat==null || M.abs(_lat-_lastLat)>=0.015 || M.abs(_lon-_lastLon)>=0.020) {
                _lastLat=_lat; _lastLon=_lon;
                _anchorScene=hzSceneAt(_lat,_lon);
                if (_lastAuto!=_anchorScene) {
                    _lastAuto=_anchorScene;
                    try { App.Storage.setValue("scene.auto",_lastAuto); } catch(e4) { }
                }
            } else { _anchorScene=_lastAuto; }
        } else { _anchorScene=_lastAuto; }
        _landmark = (_lat != null && _lat > 50.025 && _lat < 50.095 && _lon > 19.88 && _lon < 20.025) ? 1 : 0;
    }
    function syncSky(now) {
        _sunX=-1; _moonX=-1; _count="—"; _dawn=false; _light=2;
        if (_lat == null || _lon == null) {
            var h=S.getClockTime().hour;
            _light=(h<6 || h>=21) ? 0 : 2;
            return;
        }
        var day=srSunSolarDay(now,_lon);
        if (_events==null || day!=_solarDay || M.abs(_lat-_solarLat)>=0.01 || M.abs(_lon-_solarLon)>=0.01) {
            _solarDay=day; _solarLat=_lat; _solarLon=_lon;
            _events=[srSunDayEvents(day-1,_lat,_lon), srSunDayEvents(day,_lat,_lon), srSunDayEvents(day+1,_lat,_lon)];
            _rise=srSunEpoch(day,_lat,_lon,90.833,true);
            _set=srSunEpoch(day,_lat,_lon,90.833,false);
        }
        var target = srSunTarget(now,_events);
        if (target!=null) {
            _dawn=target[0]==0;
            var rem=((target[1]-now+59)/60).toNumber();
            _count=(rem/60).toNumber().toString()+":"+hzTwo(rem%60);
        }
        var civilA=_events[1][0]; var civilZ=_events[1][1];
        var clear = _kind == 1 || _kind == 2;
        if (_rise!=null && _set!=null && civilA!=null && civilZ!=null && _set>_rise) {
            if (now<civilA || now>=civilZ) {_light=0;}
            else if (now<_rise+2700) {_light=1;}
            else if (now>=_set-2700) {_light=3;}
            else {_light=2;}
            if (_skyOn && clear && now>=_rise && now<_set) {
                var f=(now-_rise).toDouble()/(_set-_rise);
                var arc=hzClamp(20+(_set-_rise)/1500,37,62);
                _sunX=(42+196*f).toNumber();
                _sunY=(87-arc*M.sin(f*M.PI)).toNumber();
            }
        }
        if (_skyOn && clear) {
            var moon=hzMoon(now,_lat,_lon);
            if (moon[0]>0 && moon[2]>0 && (_light!=2 || (moon[2]!=4 && moon[0]>10))) {
                _phase=moon[2];
                _moonX=(140+100*hzClamp(moon[1]/110.0,-1.0,1.0)).toNumber();
                _moonY=(87-65*hzClamp(moon[0]/75.0,0.0,1.0)).toNumber();
            }
        }
    }
    function label(dc,x,y,font,t,color) {
        dc.setColor(color,G.COLOR_TRANSPARENT);
        dc.drawText(x,y,font,t,G.TEXT_JUSTIFY_CENTER|G.TEXT_JUSTIFY_VCENTER);
    }
    function fit(dc,x,y,t,w,color) {
        var font=_fontStat;
        if (dc.getTextWidthInPixels(t,font)>w) { font=_fontSmall; }
        label(dc,x,y,font,t,color);
    }
    function iconHeart(dc,x,y,c) {
        dc.setColor(c,G.COLOR_TRANSPARENT);
        dc.fillCircle(x-3,y-2,4); dc.fillCircle(x+3,y-2,4);
        dc.fillPolygon([[x-7,y],[x+7,y],[x,y+8]]);
    }
    function iconSteps(dc,x,y,c) {
        dc.setColor(c,G.COLOR_TRANSPARENT);
        dc.fillCircle(x-3,y-3,3); dc.fillCircle(x-4,y+2,2);
        dc.fillCircle(x+4,y+1,3); dc.fillCircle(x+5,y+6,2);
    }
    function iconBattery(dc,x,y) {
        dc.setColor(G.COLOR_WHITE,G.COLOR_TRANSPARENT);
        dc.drawRectangle(x-7,y-5,14,10);
        dc.fillRectangle(x+7,y-2,2,4);
        dc.fillRectangle(x-5,y-3,((_battery+9)/10).toNumber(),6);
    }
    function displayData(dc) {
        label(dc,140,146,_fontClock,_clock,G.COLOR_WHITE);
        label(dc,140,184,_fontSmall,_date,0xAAAAAA);
        var font=_fontStat;
        if (dc.getTextWidthInPixels(_steps,font)>70) { font=_fontSmall; }
        var width=dc.getTextWidthInPixels(_hr,_fontStat);
        iconHeart(dc,67-width/2-9,206,_hrHint ? 0xAAAAAA : 0xFF5555); fit(dc,71,206,_hr,38,G.COLOR_WHITE);
        var stepsW=dc.getTextWidthInPixels(_steps,font);
        iconSteps(dc,141-stepsW/2-10,206,0xAAFFAA);
        label(dc,145,206,font,_steps,G.COLOR_WHITE);
        fit(dc,214,206,"BB "+_body,61,G.COLOR_WHITE);
        var feels="ODCZ. "+_f;
        var b=_battery.toString()+"%";
        var tw=dc.getTextWidthInPixels(_t,_fontSmall);
        var fw=dc.getTextWidthInPixels(feels,_fontSmall);
        var bw=dc.getTextWidthInPixels(b,_fontSmall);
        var left=140-(tw+fw+bw+28)/2;
        label(dc,left+tw/2,225,_fontSmall,_t,G.COLOR_WHITE);
        left+=tw+6;
        label(dc,left+fw/2,225,_fontSmall,feels,0xAAFFFF);
        left+=fw+6;
        iconBattery(dc,left+7,225);
        label(dc,left+16+bw/2,225,_fontSmall,b,G.COLOR_WHITE);
        label(dc,140,249,_count=="—" ? _fontSmall : _fontStat,
              _count=="—" ? "ŚWIT / ZMR. —" : (_dawn ? "ŚWIT " : "ZMR. ")+_count,
              _dawn ? 0xAAFFFF : (_count=="—" ? 0xAAAAAA : 0xFFAA55));
    }
}
