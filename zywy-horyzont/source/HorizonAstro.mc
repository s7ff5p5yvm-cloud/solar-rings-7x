using Toybox.Math as M;

// NOAA/Meeus solar coordinates. Day is an integer Unix day; minute may
// be negative or >1440 when the unwrapped event crosses UTC midnight.
function srSunNormalize(degrees) {
    return degrees - 360.0 * M.floor(degrees / 360.0);
}

function srSunMinutes(day, minute, lat, lon, zenith, rising) {
    // Split the epoch into days and minutes before introducing decimals.
    // Avoid losing minute-level precision in a 1.7-billion-second Float.
    var t = (day.toDouble() - 10957.5 + minute / 1440.0) / 36525.0;
    var l = srSunNormalize(280.46646 + t * (36000.76983 + t * 0.0003032));
    var a = M.toRadians(357.52911 + t * (35999.05029 - 0.0001537 * t));
    var e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
    var c = M.sin(a) * (1.914602 - t * (0.004817 + 0.000014 * t)) +
            M.sin(2.0 * a) * (0.019993 - 0.000101 * t) + M.sin(3.0 * a) * 0.000289;
    var omega = M.toRadians(125.04 - 1934.136 * t);
    var lambda = M.toRadians(l + c - 0.00569 - 0.00478 * M.sin(omega));
    var epsilon = M.toRadians(23.0 + (26.0 + (21.448 - t *
                   (46.815 + t * (0.00059 - t * 0.001813))) / 60.0) /
                   60.0 + 0.00256 * M.cos(omega));
    var decl = M.asin(M.sin(epsilon) * M.sin(lambda));
    var roll = M.tan(epsilon / 2.0);
    var y = roll * roll;
    var lRad = M.toRadians(l);
    var eq = 4.0 * M.toDegrees(y * M.sin(2.0 * lRad) -
             2.0 * e * M.sin(a) + 4.0 * e * y * M.sin(a) * M.cos(2.0 * lRad) -
             0.5 * y * y * M.sin(4.0 * lRad) - 1.25 * e * e * M.sin(2.0 * a));
    var latRad = M.toRadians(lat.toDouble());
    var denom = M.cos(latRad) * M.cos(decl);
    if (denom < 0.0000001) { return null; }
    var angleCos = (M.cos(M.toRadians(zenith.toDouble())) - M.sin(latRad) * M.sin(decl)) / denom;
    // At polar latitudes a crossing may not exist. Don't invent an event.
    if (!(angleCos >= -1.0 && angleCos <= 1.0)) { return null; }
    var hourAngle = M.toDegrees(M.acos(angleCos));
    return 720.0 - 4.0 * (lon + (rising ? hourAngle : -hourAngle)) - eq;
}

function srSunEpoch(day, lat, lon, zenith, rising) {
    var minutes = srSunMinutes(day, 720.0 - lon * 4.0, lat, lon, zenith, rising);
    if (minutes == null) { return null; }
    minutes = srSunMinutes(day, minutes, lat, lon, zenith, rising);
    if (minutes == null) { return null; }
    // Never wrap across 00:00 UTC; a positive offset can exceed one day.
    return day * 86400 + M.round(minutes * 60.0).toNumber();
}

function srSunSolarDay(seconds, lon) {
    return ((seconds + (lon * 240.0).toNumber()) / 86400).toNumber();
}

function srSunDayEvents(day, lat, lon) {
    // Both countdown events use the civil twilight horizon (-6°).
    // The side sunrise/sunset fields use separately resolved Garmin times.
    return [srSunEpoch(day, lat, lon, 96.0, true),
            srSunEpoch(day, lat, lon, 96.0, false)];
}

function srSunTarget(seconds, events) {
    var today = events[1];
    if (today[0] == null || today[1] == null) { return null; }
    var last = 0;
    var next = null;
    var lastKind = -1;
    var nextKind = -1;
    for (var i = 0; i < 3; i++) {
        for (var kind = 0; kind < 2; kind++) {
            var t = events[i][kind];
            if (t == null) { continue; }
            if (t <= seconds && t > last) { last = t; lastKind = kind; }
            if (t > seconds && (next == null || t < next)) { next = t; nextKind = kind; }
        }
    }
    // Ambiguous polar transitions and missing/long-gap events stay hidden.
    return (next == null || nextKind == lastKind || next - seconds >= 86400)
           ? null : [nextKind, next];
}


// Low-precision topocentric Moon (mean orbital elements plus dominant
// longitude/latitude perturbations). Sufficient for a stylized 8-phase sky,
// not an ephemeris for navigation.
function hzS(a) { return M.sin(M.toRadians(a.toDouble())); }
function hzC(a) { return M.cos(M.toRadians(a.toDouble())); }
function hzAD(y,x) { return M.toDegrees(M.atan2(y,x)); }
function hzWrap(a) { return srSunNormalize(a + 180.0) - 180.0; }
function hzMoon(seconds, lat, lon) {
    var d = seconds.toDouble() / 86400.0 - 10956.0;
    var n = srSunNormalize(125.1228 - 0.0529538083 * d);
    var w = srSunNormalize(318.0634 + 0.1643573223 * d);
    var m = srSunNormalize(115.3654 + 13.0649929509 * d);
    var ms = srSunNormalize(356.0470 + 0.9856002585 * d);
    var ws = srSunNormalize(282.9404 + 0.0000470935 * d);
    var ls = srSunNormalize(ms + ws);
    var sl = ls + 1.915 * hzS(ms) + 0.020 * hzS(2.0 * ms);
    var lm = srSunNormalize(m+w+n);
    var elong = hzWrap(lm-ls);
    var f = hzWrap(lm-n);
    var e = 0.05490;
    var ee = m + M.toDegrees(e * hzS(m) * (1.0 + e * hzC(m)));
    ee -= M.toDegrees((M.toRadians(ee-m) - e * hzS(ee)) / (1.0 - e * hzC(ee)));
    var xv = 60.2666 * (hzC(ee)-e);
    var yv = 60.2666 * M.sqrt(1.0-e*e) * hzS(ee);
    var v = hzAD(yv,xv);
    var r = M.sqrt(xv*xv + yv*yv);
    var vw = v+w;
    var x = r*(hzC(n)*hzC(vw) - hzS(n)*hzS(vw)*hzC(5.1454));
    var y = r*(hzS(n)*hzC(vw) + hzC(n)*hzS(vw)*hzC(5.1454));
    var z = r*hzS(vw)*hzS(5.1454);
    var ml = hzAD(y,x) - 1.274*hzS(m-2.0*elong) + 0.658*hzS(2.0*elong)
             - 0.186*hzS(ms) - 0.059*hzS(2.0*m-2.0*elong)
             - 0.057*hzS(m-2.0*elong+ms) + 0.053*hzS(m+2.0*elong)
             + 0.046*hzS(2.0*elong-ms) + 0.041*hzS(m-ms)
             - 0.035*hzS(elong) - 0.031*hzS(m+ms) - 0.015*hzS(2.0*f-2.0*elong)
             + 0.011*hzS(m-4.0*elong);
    var mb = hzAD(z,M.sqrt(x*x+y*y)) - 0.173*hzS(f-2.0*elong)
             - 0.055*hzS(m-f-2.0*elong) - 0.046*hzS(m+f-2.0*elong)
             + 0.033*hzS(f+2.0*elong) + 0.017*hzS(2.0*m+f);
    r -= 0.58*hzC(m-2.0*elong) + 0.46*hzC(2.0*elong);
    var eps = 23.4393 - 0.0000003563*d;
    var ex = hzC(ml)*hzC(mb);
    var ey = hzS(ml)*hzC(mb)*hzC(eps) - hzS(mb)*hzS(eps);
    var ez = hzS(ml)*hzC(mb)*hzS(eps) + hzS(mb)*hzC(eps);
    var ra = hzAD(ey,ex);
    var dec = hzAD(ez,M.sqrt(ex*ex+ey*ey));
    var ut = ((seconds % 86400).toDouble() / 240.0);
    var hour = hzWrap(ls + 180.0 + ut + lon - ra);
    var alt = M.toDegrees(M.asin(hzS(lat)*hzS(dec) + hzC(lat)*hzC(dec)*hzC(hour)));
    alt -= M.toDegrees(M.asin(1.0/r))*hzC(alt);
    var illuminationAngle = srSunNormalize(ml-sl);
    var phase = (M.floor((illuminationAngle+22.5)/45.0).toNumber()) % 8;
    return [alt, hour, phase];
}
