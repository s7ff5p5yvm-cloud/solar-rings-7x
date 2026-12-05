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

// Do not dispatch Math.abs or Numeric.abs: some 7X Pro firmware
// reports symbol 0x008000a6 missing during location/sky updates.
function hzAbs(v) { return v < 0 ? -v : v; }
function hzClamp(v,lo,hi) { return v < lo ? lo : (v > hi ? hi : v); }
function hzTwo(n) { return n < 10 ? "0"+n.toString() : n.toString(); }
function hzNum(n) { return n == null ? "—" : M.round(n.toFloat()).toNumber().toString(); }
// Pixel width of the fill; do not mark a near-goal value as complete.
function hzStepFill(steps,goal) {
    if (steps==null || goal==null || goal<=0) { return -1; }
    if (steps>=goal) { return 61; }
    return hzClamp((steps.toFloat()*61.0/goal).toNumber(),0,60);
}
function hzTemp(n) { return n == null ? "—" : hzNum(n) + "°"; }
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
function hzNear(lat,lon,y1,y2,x1,x2) {
    return lat>=y1 && lat<=y2 && lon>=x1 && lon<=x2;
}
function hzPlaceKey(raw) {
    if (raw==null) { return ""; }
    var chars=raw.toLower().toCharArray();
    var key="";
    for(var i=0;i<chars.size() && i<65;i++) {
        var c=chars[i].toString();
        if (c=="," || c=="/" || c=="(" || c==";") { break; }
        if (c=="ą" || c=="Ą") {c="a";}
        else if (c=="ć" || c=="Ć") {c="c";}
        else if (c=="ę" || c=="Ę") {c="e";}
        else if (c=="ł" || c=="Ł") {c="l";}
        else if (c=="ń" || c=="Ń") {c="n";}
        else if (c=="ó" || c=="Ó") {c="o";}
        else if (c=="ś" || c=="Ś") {c="s";}
        else if (c=="ź" || c=="ż" || c=="Ź" || c=="Ż") {c="z";}
        if (c!=" " && c!="-" && c!="." && c!=" ") { key+=c; }
    }
    return key;
}
function hzCanonicalScene(scene) {
    // Migrate old LakeMountain settings and cached automatic scene without
    // rewriting the user's selection or storing another preference.
    return scene==7 ? 6 : scene;
}
function hzSceneAt(lat,lon) { return hzPlaceScene(lat,lon,""); }
function hzPlaceScene(lat,lon,key) {
    // Stable IDs (compatibility with 1.0/1.1 saved preferences):
    // 1 city, 2 mountain town, 3 Gorce/Beskid, 4 Baltic, 5 fields,
    // 6 lake, 7 legacy alias for lake, 8 Tatras, 9 lowland forest.
    // Approximate municipal/regional rectangles; NOT shoreline distance.
    if (!hzNear(lat,lon,48.95,54.95,14.1,24.2)) { return 5; }
    // A name alone is never sufficient. Keep priority only inside its region;
    // a name near the edge of a known box may still describe its municipality.
    if ((key=="gdansk" && hzNear(lat,lon,54.28,54.41,18.46,18.80)) ||
        (key=="olsztyn" && hzNear(lat,lon,53.69,53.88,20.33,20.61)) ||
        (key=="krakow" && hzNear(lat,lon,49.97,50.14,19.78,20.12))) { return 1; }
    if ((key=="czorsztyn" || key=="niedzica" || key=="niedzicazamek" ||
         key=="kluszkowce" || key=="maniowy" || key=="frydman" || key=="sromowcewyzne") &&
         hzNear(lat,lon,49.39,49.51,20.17,20.40)) { return 6; }
    if ((key=="solina" || key=="polanczyk" ||
         key=="bobrka" || key=="wolkowyja") &&
         hzNear(lat,lon,49.27,49.50,22.30,22.63)) { return 6; }
    if ((key=="bartkowaposadowa" || key=="bartkowa" || key=="grodeknaddunajcem" ||
         key=="roznow" || key=="tegoborze" || key=="znamirowice") &&
         hzNear(lat,lon,49.65,49.85,20.59,20.83)) { return 6; }
    if ((key=="mucharz" || key=="swinnaporeba" || key=="jaszczurowa") &&
         hzNear(lat,lon,49.77,49.89,19.51,19.67)) { return 6; }
    if ((key=="mikolajki" || key=="gizycko" || key=="ryn" || key=="rucianenida" ||
         key=="wegorzewo") && hzNear(lat,lon,53.60,54.27,21.32,22.09)) { return 6; }
    if ((key=="zakopane" || key=="koscielisko" || key=="kuznice" || key=="morskieoko") &&
         hzNear(lat,lon,49.15,49.38,19.69,20.19)) { return 8; }
    if ((key=="rabkazdroj" || key=="rabka" || key=="chabowka") &&
         hzNear(lat,lon,49.55,49.66,19.86,20.09)) { return 2; }
    if (key=="koninki" && hzNear(lat,lon,49.50,49.64,19.96,20.18)) { return 3; }
    if ((key=="bialowieza" || key=="puszczabialowieska") &&
         hzNear(lat,lon,52.60,52.87,23.55,24.06)) { return 9; }
    if ((key=="wladyslawowo" || key=="jastarnia" || key=="hel" || key=="jatrzebiagora") &&
         hzNear(lat,lon,54.55,54.87,18.14,18.89)) { return 4; }
    if (key=="luczyce" && hzNear(lat,lon,50.10,50.19,20.05,20.18)) { return 5; }
    // Urban centers before coast or lakes; then inland lakes before mountains.
    if (hzNear(lat,lon,54.30,54.39,18.53,18.75) || hzNear(lat,lon,53.72,53.83,20.40,20.57) ||
        hzNear(lat,lon,50.000,50.115,19.84,20.065) || hzNear(lat,lon,52.15,52.32,20.90,21.17) ||
        hzNear(lat,lon,51.03,51.17,16.91,17.15) || hzNear(lat,lon,51.68,51.85,19.33,19.58) ||
        hzNear(lat,lon,52.32,52.48,16.81,17.04) || hzNear(lat,lon,50.22,50.34,18.90,19.10)) { return 1; }
    if (hzNear(lat,lon,49.405,49.490,20.204,20.355) ||  // Czorsztyn–Niedzica
        hzNear(lat,lon,49.327,49.433,22.37,22.53) ||    // Solina–Polańczyk
        hzNear(lat,lon,49.70,49.80,20.66,20.77) ||      // Rożnowskie
        hzNear(lat,lon,49.785,49.838,19.54,19.635)) { return 6; } // Mucharskie
    if (hzNear(lat,lon,53.69,54.225,21.42,22.015) ||
        hzNear(lat,lon,53.74,53.98,21.28,21.42)) { return 6; }
    if (hzNear(lat,lon,53.875,54.22,14.16,16.08) ||
        hzNear(lat,lon,54.14,54.82,16.08,17.85) ||
        hzNear(lat,lon,54.42,54.90,17.85,18.87) ||
        hzNear(lat,lon,54.31,54.43,18.75,19.63)) { return 4; }
    if (hzNear(lat,lon,49.15,49.345,19.70,20.183)) { return 8; }
    if (hzNear(lat,lon,49.586,49.628,19.92,20.010)) { return 2; }
    if (hzNear(lat,lon,49.35,49.82,18.80,22.88) ||
        hzNear(lat,lon,49.18,49.36,18.82,19.70) ||
        hzNear(lat,lon,50.06,50.88,14.65,17.25)) { return 3; }
    if (hzNear(lat,lon,52.62,52.86,23.56,24.03) ||
        hzNear(lat,lon,53.57,53.89,17.48,18.14) ||
        hzNear(lat,lon,52.23,52.39,20.21,20.76)) { return 9; }
    return 5;
}
function hzWeatherKind(c) {
    // Observed Garmin Weather CONDITION_* values, not IMGW warnings and
    // not inferred from temperature. Weather scenes are not safety alerts.
    if (c==null || c==13 || c==27 || c==28 || c==43 || c==44 || c==53) { return 0; }
    if (c==0 || c==23 || c==40) { return 1; } // clear, mostly clear, fair
    if (c==1 || c==22 || c==52) { return 2; } // part/thin clouds
    if (c==3 || c==11 || c==14 || c==15 || c==24 || c==25 || c==26 || c==31) { return 3; }
    if (c==4 || c==16 || c==17 || c==48) { return 4; }
    if (c==8 || c==9 || c==29 || c==39) { return 5; } // fog, mist, haze
    if (c==6 || c==12) { return 6; } // thunder explicitly reported
    if (c==7 || c==18 || c==19 || c==21) { return 7; } // rain + snow mix
    if (c==5 || c==2 || c==20 || (c>=45 && c<=47) ||
        c==32 || c==36 || c==41 || c==42) { return 8; } // wind/cloud, no invented precipitation
    if (c==34) { return 9; } // observed ice, no falling rain inferred
    if (c==49) { return 10; } // freezing rain
    if (c==10) { return 11; } // hail
    if (c==50 || c==51) { return 12; } // sleet / ice snow
    if (c==30 || c==33 || c==35 || c==37 || c==38) { return 13; } // dust/smoke/ash haze
    return 0;
}
function hzWind(c,speed) {
    // Garmin uses m/s; wind-only statuses also work with missing speed.
    return (speed!=null && speed>=8.0) ||
           c==5 || c==32 || c==36 || c==37 || c==41 || c==42;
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
    private var _dateKey = -1;
    private var _clockFormatAt = -1;
    private var _clock24 = true;
    private var _localHour = 12;
    private var _t = "—";
    private var _f = "—";
    private var _hr = "—";
    private var _hrHint = false;
    private var _hrCache = null;
    private var _hrAt = null;
    private var _hrHistoryAt = -1;
    private var _rawHeart = null;
    private var _steps = "—";
    private var _rawSteps = null;
    private var _stepFill = -1;
    private var _body = "—";
    private var _battery = 0;
    private var _month = 1;
    private var _kind = 0;
    private var _wind = false;
    private var _windLeft = false;
    private var _lastAuto = 5;
    private var _lastLat = null;
    private var _lastSceneName = "";
    private var _weatherNameRaw = "";
    private var _weatherNameKey = "";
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
    private var _targetAt = null;
    private var _targetCheckedAt = -1;
    private var _targetIsDawn = false;
    private var _dawn = false;
    private var _count = "—";
    private var _light = 2;
    private var _sunX = -1;
    private var _moonX = -1;
    private var _phase = 0;
    private var _moonSample = null;
    private var _moonAt = -1;
    private var _moonLat = null;
    private var _moonLon = null;
    private var _moonSampleX = -1;
    private var _paint;
    private var _fontClock;
    private var _fontStat;
    private var _fontSmall;
    function initialize() {
        WatchFace.initialize();
        _paint = new HorizonArt();
        try {
            var stored = App.Storage.getValue("scene.auto");
            if (stored != null && stored >= 1 && stored <= 9) { _lastAuto = hzCanonicalScene(stored); }
        } catch(e) { }
    }
    function onLayout(dc) {
        _fontClock=Ui.loadResource(Rez.Fonts.Clock);
        _fontStat=Ui.loadResource(Rez.Fonts.Stat);
        _fontSmall=Ui.loadResource(Rez.Fonts.Small);
    }
    function onShow() { _minute = -1; _dateKey = -1; _clockFormatAt = -1; }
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
            _battery = hzClamp(S.getSystemStats().battery.toNumber(),0,100);
        }
        var steps = null;
        var goal = null;
        try {
            var info=Monitor.getInfo();
            if (info!=null) {
                steps=info.steps;
                if (info has :stepGoal) { goal=info.stepGoal; }
            }
        } catch(e) { }
        _stepFill=hzStepFill(steps,goal);
        if (steps!=_rawSteps) {
            _rawSteps=steps;
            _steps=hzSteps(steps);
        }
        var bpm = null;
        try {
            var h=Activity.getActivityInfo().currentHeartRate;
            if (h != null && h > 0 && h < 255) { bpm=h; }
        } catch(e2) { }
        _hrHint = false;
        if (bpm==null) {
            if (_hrHistoryAt<0 || now<_hrHistoryAt || now-_hrHistoryAt>=120) {
                _hrHistoryAt=now; _hrCache=null; _hrAt=null;
                try {
                    var history=History.getHeartRateHistory({:period=>new Time.Duration(300), :order=>History.ORDER_NEWEST_FIRST});
                    if (history!=null) {
                        var pulse=history.next();
                        for(var q=0; q<4 && pulse!=null; q++){
                            if (pulse.data!=null && pulse.data>0 && pulse.data<255 && hzFresh(now,pulse.when,300)) {
                                _hrCache=pulse.data;
                                _hrAt=pulse.when;
                                break;
                            }
                            pulse=history.next();
                        }
                    }
                } catch(e3) { }
            }
            if (_hrCache!=null && hzFresh(now,_hrAt,300)) {
                bpm=_hrCache; _hrHint=true;
            }
        }
        if (bpm!=_rawHeart) {
            _rawHeart=bpm;
            _hr=hzNum(bpm);
        }
        syncSky(now);
        // The renderer repaints all of rows 0..117 on every frame (opaque
        // bitmap or solid fallback). Avoid clearing them just before that.
        dc.setColor(G.COLOR_BLACK,G.COLOR_BLACK);
        dc.fillRectangle(0,118,280,162);
        _paint.draw(dc, _manual == 0 ? _anchorScene : _manual, _landmark, _month,
                    _kind, _wind, _windLeft, _light,
                    _sunX,_moonX,_phase,_skyOn && _lat!=null && _lon!=null);
        displayData(dc);
    }
    function syncClock(moment) {
        var c = S.getClockTime();
        var now=moment.value();
        _localHour=c.hour;
        var h=_localHour;
        // Re-read immediately on returning from settings; the time itself
        // remains a freshly sampled local HH:MM on every minute update.
        if (_clockFormatAt<0 || now<_clockFormatAt || now-_clockFormatAt>=300) {
            _clock24=S.getDeviceSettings().is24Hour;
            _clockFormatAt=now;
        }
        if (!_clock24) { h=h%12; if(h==0) { h=12; } }
        _clock = hzTwo(h) + ":" + hzTwo(c.min);
        // Gregorian conversion is only needed when the local date changes.
        // ClockTime supplies the current UTC offset, not a stale travel zone.
        var key=((now+c.timeZoneOffset)/86400).toNumber();
        if (key==_dateKey) { return; }
        _dateKey=key;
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
            if (manual != null && manual >= 0 && manual <= 9) { _manual=hzCanonicalScene(manual); }
            _skyOn=App.Properties.getValue("showSky") != false;
        } catch(e) { }
        _lat=null; _lon=null;
        _kind=0; _wind=false; _windLeft=false; _t="—"; _f="—";
        var pos = null;
        var name = "";
        try {
            var w=Weather.getCurrentConditions();
            if (w != null && hzFresh(now,w.observationTime,10800)) {
                _kind=hzWeatherKind(w.condition);
                _t=hzTemp(w.temperature);
                _f=hzTemp(w.feelsLikeTemperature);
                _wind=hzWind(w.condition,w.windSpeed);
                _windLeft=w.windBearing!=null && w.windBearing>=0 && w.windBearing<180;
                if (w.observationLocationPosition!=null) {
                    pos=w.observationLocationPosition.toDegrees();
                    try {
                        var raw=w.observationLocationName;
                        if (raw!=null) {
                            if (!_weatherNameRaw.equals(raw)) {
                                _weatherNameRaw=raw;
                                _weatherNameKey=hzPlaceKey(raw);
                            }
                            name=_weatherNameKey;
                        }
                    } catch(nameUnavailable) { }
                }
            }
        } catch(e2) { }
        // May read a recent existing fix (e.g. after outdoor activity), never
        // request one. Gives scenery and astronomy priority to the local fix.
        try {
            var p=Position.getInfo();
            if (p!=null && p.position!=null && hzFresh(now,p.when,1800)) {
                var fix=p.position.toDegrees();
                if (pos!=null && (hzAbs(pos[0]-fix[0])>0.4 || hzAbs(pos[1]-fix[1])>0.6)) {
                    // Weather belongs to a different location; do not draw it.
                    _kind=0; _wind=false; _windLeft=false; _t="—"; _f="—";
                    name="";
                } else if (pos!=null && (hzAbs(pos[0]-fix[0])>0.065 || hzAbs(pos[1]-fix[1])>0.09)) {
                    // Same weather region but not a confident municipality.
                    name="";
                }
                pos=fix;
            }
        } catch(e3) { }
        if (pos!=null && pos.size()>=2 && pos[0]>=-90.0 && pos[0]<=90.0 && pos[1]>=-180.0 && pos[1]<=180.0) {
            _lat=pos[0]; _lon=pos[1];
            if (_lastLat==null || !_lastSceneName.equals(name) ||
                    hzAbs(_lat-_lastLat)>=0.015 || hzAbs(_lon-_lastLon)>=0.020) {
                _lastLat=_lat; _lastLon=_lon; _lastSceneName=name;
                _anchorScene=hzPlaceScene(_lat,_lon,name);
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
            _light=(_localHour<6 || _localHour>=21) ? 0 : 2;
            return;
        }
        var day=srSunSolarDay(now,_lon);
        if (_events==null || day!=_solarDay || hzAbs(_lat-_solarLat)>=0.01 || hzAbs(_lon-_solarLon)>=0.01) {
            _solarDay=day; _solarLat=_lat; _solarLon=_lon;
            _events=[srSunDayEvents(day-1,_lat,_lon), srSunDayEvents(day,_lat,_lon), srSunDayEvents(day+1,_lat,_lon)];
            _rise=srSunEpoch(day,_lat,_lon,90.833,true);
            _set=srSunEpoch(day,_lat,_lon,90.833,false);
            _targetAt=null;
        }
        // No need to search nearby civil events again while a known future
        // event remains valid. Recheck after clock jumps or event rollover.
        if (_targetAt==null || now>=_targetAt || now<_targetCheckedAt) {
            var target=srSunTarget(now,_events);
            _targetCheckedAt=now;
            _targetAt=target==null ? null : target[1];
            _targetIsDawn=target!=null && target[0]==0;
        }
        if (_targetAt!=null) {
            _dawn=_targetIsDawn;
            var rem=((_targetAt-now+59)/60).toNumber();
            _count=(rem/60).toNumber().toString()+":"+hzTwo(rem%60);
        }
        var civilA=_events[1][0]; var civilZ=_events[1][1];
        var daylight=false;
        if (_rise!=null && _set!=null && civilA!=null && civilZ!=null && _set>_rise) {
            if (now<civilA || now>=civilZ) {_light=0;}
            else if (now>=_set) {_light=4;}
            else if (now<_rise+2700) {_light=1;}
            else if (now>=_set-2700) {_light=3;}
            else {_light=2;}
            daylight=now>=_rise && now<_set;
            if (_skyOn && daylight) {
                var f=(now-_rise).toDouble()/(_set-_rise);
                _sunX=64+(152*f).toNumber();
            }
        }
        // The Moon occupies the lane at night, even behind weather overlays.
        // Never show a disk below the astronomical horizon or during new moon.
        if (_skyOn && !daylight && (_light==0 || (_rise!=null && _set!=null && _set>_rise))) {
            if (_moonSample==null || _moonAt<0 || now<_moonAt || now-_moonAt>=480 ||
                hzAbs(_moonLat-_lat)>=0.02 || hzAbs(_moonLon-_lon)>=0.03) {
                _moonSample=hzMoon(now,_lat,_lon);
                _moonAt=now; _moonLat=_lat; _moonLon=_lon;
                _moonSampleX=140+(76*hzClamp(_moonSample[1]/110.0,-1.0,1.0)).toNumber();
            }
            if (_moonSample[0]>0 && _moonSample[2]>0) {
                _phase=_moonSample[2];
                _moonX=_moonSampleX;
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
        // Deliberate 15×12 outline, with a notch that stays visible on MIP.
        dc.setColor(c,G.COLOR_TRANSPARENT);
        dc.fillPolygon([[x,y-3],[x-3,y-6],[x-5,y-6],[x-7,y-4],
                        [x-7,y-1],[x-5,y+2],[x,y+6],[x+5,y+2],
                        [x+7,y-1],[x+7,y-4],[x+5,y-6],[x+3,y-6]]);
        if (c==0xFF5555) {
            dc.setColor(0xFFAAAA,G.COLOR_TRANSPARENT);
            dc.drawLine(x-5,y-3,x-3,y-3);
        }
    }
    function iconSteps(dc,x,y,c) {
        // Offset toe and heel on both feet; opposing angles imply movement.
        dc.setColor(c,G.COLOR_TRANSPARENT);
        dc.fillPolygon([[x-6,y-6],[x-4,y-6],[x-2,y-4],[x-2,y-2],
                        [x-5,y],[x-7,y-2],[x-7,y-5]]);
        dc.fillRectangle(x-4,y+1,3,2);
        dc.fillPolygon([[x+4,y-2],[x+6,y-2],[x+7,y-1],[x+7,y+2],
                        [x+5,y+4],[x+2,y+2],[x+2,y]]);
        dc.fillRectangle(x+1,y+5,3,2);
    }
    function iconBodyBattery(dc,x,y,c) {
        // A cyan bolt is distinct from the white horizontal battery gauge.
        dc.setColor(c,G.COLOR_TRANSPARENT);
        dc.fillPolygon([[x+2,y-9],[x-7,y+1],[x-1,y+1],[x-3,y+8],
                        [x+8,y-3],[x+1,y-3]]);
    }
    function iconBattery(dc,x,y) {
        // Device battery: horizontal rounded outline, terminal and gauge.
        dc.setColor(G.COLOR_WHITE,G.COLOR_TRANSPARENT);
        dc.drawLine(x-6,y-5,x+6,y-5);
        dc.drawLine(x-7,y-4,x-7,y+4);
        dc.drawLine(x-6,y+5,x+6,y+5);
        dc.drawLine(x+7,y-4,x+7,y+4);
        dc.fillRectangle(x+8,y-2,2,5);
        if (_battery>0) {
            dc.fillRectangle(x-5,y-3,((_battery*11+99)/100).toNumber(),7);
        }
    }
    function displayData(dc) {
        label(dc,140,146,_fontClock,_clock,G.COLOR_WHITE);
        label(dc,140,184,_fontSmall,_date,0xAAAAAA);
        dc.setColor(0x555555,G.COLOR_TRANSPARENT);
        dc.drawLine(100,196,100,216);
        dc.drawLine(181,196,181,216);
        iconHeart(dc,49,207,_hrHint ? 0xAAAAAA : 0xFF5555);
        fit(dc,75,207,_hr,39,G.COLOR_WHITE);
        iconSteps(dc,112,206,0x55FF55);
        fit(dc,150,207,_steps,53,G.COLOR_WHITE);
        if (_stepFill>=0) {
            dc.setColor(0x555555,G.COLOR_TRANSPARENT);
            dc.fillRectangle(110,218,61,3);
            if (_stepFill>0) {
                dc.setColor(0x55FF55,G.COLOR_TRANSPARENT);
                dc.fillRectangle(110,218,_stepFill,3);
            }
        }
        iconBodyBattery(dc,200,207,_body=="—" ? 0xAAAAAA : 0x55FFFF);
        fit(dc,230,207,_body,39,G.COLOR_WHITE);

        var temp=_t;
        var feels="ODCZ. "+_f;
        var b=_battery.toString()+"%";
        var tw=dc.getTextWidthInPixels(temp,_fontSmall);
        var fw=dc.getTextWidthInPixels(feels,_fontSmall);
        var bw=dc.getTextWidthInPixels(b,_fontSmall);
        // Space stays between the temperature, felt temperature, and device gauge.
        var gap=tw+fw+bw+38>190 ? 5 : 8;
        if (tw+fw+bw+32>190) {
            feels="OD. "+_f;
            fw=dc.getTextWidthInPixels(feels,_fontSmall);
        }
        var left=140-((tw+fw+bw+22+2*gap)/2).toNumber();
        label(dc,left+(tw/2).toNumber(),230,_fontSmall,temp,G.COLOR_WHITE);
        left+=tw+gap;
        label(dc,left+(fw/2).toNumber(),230,_fontSmall,feels,0xAAFFFF);
        left+=fw+gap;
        iconBattery(dc,left+7,230);
        label(dc,left+22+(bw/2).toNumber(),230,_fontSmall,b,G.COLOR_WHITE);
        label(dc,140,251,_count=="—" ? _fontSmall : _fontStat,
              _count=="—" ? "ŚWIT / ZMR. —" : (_dawn ? "ŚWIT " : "ZMR. ")+_count,
              _dawn ? 0xAAFFFF : (_count=="—" ? 0xAAAAAA : 0xFFAA55));
    }
}
