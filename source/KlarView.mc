import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Application;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

class KlarView extends WatchUi.WatchFace {

    // ---- Adjust the look here ------------------------------------------------
    private const C_TEXT = 0xFFFFFF;
    private const C_DIM = 0xD3D9E0;
    private const C_TRACK = 0x16243C;
    private const C_STEPS = 0x3DDC97;
    private const C_BATTERY = 0xFFD166;
    private const C_PULSE = 0xFF6B6B;
    private const C_LOW = 0xFF7A3D;
    private const C_OLD = 0xFFE08A;
    private const C_AOD = 0x8C8C8C;

    // Positions and sizes for a 416 x 416 display. px() scales them to the watch.
    private const BASE = 416;
    private const CX = 208;
    private const RING_R = 205;
    private const RING_W = 6;
    private const Y_DATE = 28;
    private const Y_WEATHER = 72;
    private const Y_TIME = 170;
    private const Y_ROW = 322;
    private const Y_PULSE = 364;
    private const PEAK_GAP = 48;     // room for the summit between hours and minutes
    private const X_MOON = 325;
    private const Y_MOON = 88;
    private const MOON_R = 18;
    private const X_STEPS = 130;
    private const X_BATTERY = 286;

    // Line heights of the bitmap fonts, scaled the same way in tools/make_fonts.py
    private const H_TIME = 100;
    private const H_TEMP = 34;
    private const H_VALUE = 27;
    private const H_SMALL = 19;
    private const H_WEATHER = 50;
    private const H_ICON = 32;
    // --------------------------------------------------------------------------

    private var mScale = 1.0;       // display width / BASE
    private var mBold, mMid, mLight, mTemp, mValue, mSmall, mWeather, mIcons;
    private var mSleeping = false;
    private var mScene = null;      // loaded background image
    private var mSceneId = -1;
    private var mWx = null;         // weather, refreshed once a minute
    private var mMinute = -1;
    private var mDate = "";
    private var mMoon = null;       // lit part of the moon, null outside clear nights

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        mScale = dc.getWidth().toFloat() / BASE;
        mBold = WatchUi.loadResource(Rez.Fonts.TimeBold);
        mMid = WatchUi.loadResource(Rez.Fonts.TimeMid);
        mLight = WatchUi.loadResource(Rez.Fonts.TimeLight);
        mTemp = WatchUi.loadResource(Rez.Fonts.Temp);
        mValue = WatchUi.loadResource(Rez.Fonts.Value);
        mSmall = WatchUi.loadResource(Rez.Fonts.Small);
        mWeather = WatchUi.loadResource(Rez.Fonts.WeatherIcons);
        mIcons = WatchUi.loadResource(Rez.Fonts.Icons);
    }

    // Layout value (416 x 416) in pixels on this watch
    private function px(v) as Lang.Number {
        return Math.round(v * mScale).toNumber();
    }

    function onEnterSleep() as Void {
        mSleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        mSleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        var clock = System.getClockTime();
        var settings = System.getDeviceSettings();
        var hour = clock.hour;
        if (!settings.is24Hour) {
            hour = (hour % 12 == 0) ? 12 : hour % 12;
        }
        var hh = hour.format("%02d");
        var mm = clock.min.format("%02d");

        if (mSleeping && settings.requiresBurnInProtection) {
            // Always-on: thin, grey and shifted slightly every minute (burn-in protection)
            var dx = px((clock.min % 5 - 2) * 6);
            var dy = px((clock.min * 2 % 5 - 2) * 8);
            drawTime(dc, hh, mm, C_AOD, dx, dy);
            return;
        }

        if (mMinute != clock.min) {
            mMinute = clock.min;
            mWx = WeatherData.current();
            loadScene();
            mDate = dateText(isGerman(settings));
            mMoon = (mSceneId == 3 || mSceneId == 7) ? moonShape(moonPhase()) : null;
        }
        if (mScene != null) {
            dc.drawBitmap(0, 0, mScene);
        }
        drawMoon(dc);
        drawPrecipitation(dc, clock.sec);
        text(dc, px(CX) - dc.getTextWidthInPixels(mDate, mSmall) / 2, px(Y_DATE) - px(H_SMALL) / 2, mSmall, mDate, C_TEXT);
        drawWeather(dc, settings);
        // Hours and minutes left and right of the summit
        var top = px(Y_TIME) - px(H_TIME) / 2;
        text(dc, px(CX) - px(PEAK_GAP) / 2 - dc.getTextWidthInPixels(hh, mBold), top, mBold, hh, C_TEXT);
        text(dc, px(CX) + px(PEAK_GAP) / 2, top, mMid, mm, C_TEXT);
        drawSteps(dc);
        drawBattery(dc);
        drawPulse(dc);
    }

    // Always-on time, centred
    private function drawTime(dc, hh, mm, color, dx, dy) as Void {
        var str = hh + ":" + mm;
        text(dc, px(CX) - dc.getTextWidthInPixels(str, mLight) / 2 + dx, px(CX) - px(H_TIME) / 2 + dy, mLight, str, color);
    }

    // Picks one of 24 scenes: 6 weather moods times 4 times of day
    private function loadScene() as Void {
        var id = WeatherData.phase();
        if (mWx != null) {
            id += 4 * sceneGroup(mWx[1]);
        }
        if (id == mSceneId) {
            return;
        }
        var scenes = [
            Rez.Drawables.ClearDawn, Rez.Drawables.ClearDay, Rez.Drawables.ClearDusk, Rez.Drawables.ClearNight,
            Rez.Drawables.CloudyDawn, Rez.Drawables.CloudyDay, Rez.Drawables.CloudyDusk, Rez.Drawables.CloudyNight,
            Rez.Drawables.GreyDawn, Rez.Drawables.GreyDay, Rez.Drawables.GreyDusk, Rez.Drawables.GreyNight,
            Rez.Drawables.SnowDawn, Rez.Drawables.SnowDay, Rez.Drawables.SnowDusk, Rez.Drawables.SnowNight,
            Rez.Drawables.FogDawn, Rez.Drawables.FogDay, Rez.Drawables.FogDusk, Rez.Drawables.FogNight,
            Rez.Drawables.StormDawn, Rez.Drawables.StormDay, Rez.Drawables.StormDusk, Rez.Drawables.StormNight
        ];
        mScene = null;
        mScene = WatchUi.loadResource(scenes[id]);
        mSceneId = id;
    }

    // 0 clear, 1 cloudy, 2 overcast or rain, 3 snow, 4 fog, 5 thunderstorm
    private function sceneGroup(icon) as Lang.Number {
        if (icon.equals("A") || icon.equals("B")) { return 0; }
        if (icon.equals("C") || icon.equals("D") || icon.equals("L")) { return 1; }
        if (icon.equals("I")) { return 3; }
        if (icon.equals("F")) { return 4; }
        if (icon.equals("K")) { return 5; }
        return 2;
    }

    private function dateText(german) as Lang.String {
        var d = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        if (german) {
            var weekdays = ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"];
            var monthNames = ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"];
            return weekdays[d.day_of_week - 1] + ", " + d.day + ". " + monthNames[d.month - 1];
        }
        var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        return days[d.day_of_week - 1] + ", " + months[d.month - 1] + " " + d.day;
    }

    // Moon phase from the mean cycle length: 0 new moon, 0.25 first quarter, 0.5 full moon.
    // Counted from the new moon of 2000-01-06, 18:14 UTC. Off by about half a day at most.
    private function moonPhase() as Lang.Double {
        var cycles = (Time.now().value() - 947182440).toDouble() / 2551442.8769d;
        return cycles - cycles.toLong();
    }

    // Outline of the lit part: the moon's edge outside, the shadow line (half an ellipse) inside
    private function moonShape(phase) as Lang.Array? {
        if (phase < 0.02 || phase > 0.98) {
            return null;    // new moon
        }
        var side = (phase < 0.5) ? 1 : -1;      // waxing is lit on the right
        var inner = Math.cos(2 * Math.PI * phase);
        var loc = Application.Storage.getValue("loc");
        if (loc instanceof Lang.Array && loc[0] < 0) {
            side = -side;                       // southern hemisphere: mirrored
        }
        var tilt = side * 0.42;                 // tilted slightly towards the sun
        var n = 14;
        var points = new [2 * n + 2];
        for (var i = 0; i <= n; i++) {
            var a = Math.PI * i / n - Math.PI / 2;
            var y = MOON_R * Math.sin(a);
            var w = MOON_R * Math.cos(a) * side;
            points[i] = moonPoint(w, y, tilt);
            points[2 * n + 1 - i] = moonPoint(w * inner, y, tilt);
        }
        return points;
    }

    private function moonPoint(x, y, tilt) as Lang.Array {
        var c = Math.cos(tilt);
        var s = Math.sin(tilt);
        return [((X_MOON + x * c - y * s) * mScale).toFloat(), ((Y_MOON + x * s + y * c) * mScale).toFloat()];
    }

    private function drawMoon(dc) as Void {
        if (mSceneId != 3 && mSceneId != 7) {
            return;
        }
        // Dark disc: the unlit side stays faintly visible, as in the real sky
        dc.setColor(0x1B2A50, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(px(X_MOON), px(Y_MOON), px(MOON_R));
        if (mMoon != null) {
            dc.setColor(0xFFF3CF, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(mMoon);
        }
    }

    // Rain, snow and lightning move in the scene while the display is active
    private function drawPrecipitation(dc, sec) as Void {
        if (mWx == null) {
            return;
        }
        var icon = mWx[1];
        var snow = icon.equals("I") || icon.equals("J");
        var rain = icon.equals("G") || icon.equals("H") || icon.equals("J") || icon.equals("K");
        if (rain) {
            var n = icon.equals("H") ? 60 : 34;
            dc.setPenWidth(px(2));
            dc.setColor(0x9CC4DE, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < n; i++) {
                var x = (i * i * 37 + i * 101 + sec * 31) % BASE;
                var y = (i * i * 23 + i * 59 + sec * 83) % 262;
                dc.drawLine(px(x), px(y), px(x - 4), px(y + 13));
            }
        }
        if (snow) {
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 46; i++) {
                dc.fillCircle(px((i * i * 37 + i * 89 + sec * 5) % BASE), px((i * i * 23 + i * 57 + sec * 17) % 272), 1 + i % 3);
            }
        }
        if (icon.equals("K") && sec % 4 < 2) {
            dc.setColor(0xFFE27A, Graphics.COLOR_TRANSPARENT);
            var bolt = [[342, 62], [324, 92], [336, 92], [328, 116], [354, 84], [341, 84], [352, 62]];
            for (var i = 0; i < bolt.size(); i++) {
                bolt[i] = [px(bolt[i][0]), px(bolt[i][1])];
            }
            dc.fillPolygon(bolt);
        }
    }

    // The cable car climbs with your steps and reaches the top at the step goal.
    // The cable is part of the background image, same formula as in tools/make_scenes.py.
    private function drawGondola(dc, part) as Void {
        if (part > 1) { part = 1; }
        var t = 0.05 + part * 0.90;
        var x = ((44 + 328 * t) * mScale).toNumber();
        var y = ((244 - 22 * t + 56 * t * (1 - t)) * mScale).toNumber();
        dc.setPenWidth(px(2));
        dc.setColor(0x1B202B, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x, y - px(2), x, y + px(9));
        dc.fillRectangle(x - px(5), y - px(2), 2 * px(5) + 1, px(3));
        dc.setColor(0xF0503C, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - px(12), y + px(8), 2 * px(12) + 1, px(18), px(4));
        dc.setColor(0xFFF3D6, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - px(2) + 1 - px(8), y + px(12), px(8), px(6));
        dc.fillRectangle(x + px(2), y + px(12), px(8), px(6));
    }

    private function drawWeather(dc, settings) as Void {
        var w = mWx;
        if (w == null) {
            iconAndText(dc, px(CX), px(Y_WEATHER), mWeather, H_WEATHER, "E", C_DIM, mTemp, H_TEMP, "-", C_DIM, 9);
            return;
        }
        var t = w[0];
        if (settings.temperatureUnits == System.UNIT_STATUTE) {
            t = t * 9.0 / 5.0 + 32;
        }
        var label = Math.round(t).toNumber().toString() + "°";
        var old = w[2] > 3600;
        var cx = px(CX);
        if (old) {
            // Label old values honestly instead of passing them off as current
            var h = w[2] / 3600;
            var s = isGerman(settings) ? "vor " + h + " h" : h + " h ago";
            var ws = dc.getTextWidthInPixels(s, mSmall);
            var wl = dc.getTextWidthInPixels(w[1], mWeather) + px(9) + dc.getTextWidthInPixels(label, mTemp);
            cx = px(CX) - (ws + px(9)) / 2;
            text(dc, cx + wl / 2 + px(9), px(Y_WEATHER) + px(H_TEMP) / 2 - px(H_SMALL), mSmall, s, C_OLD);
        }
        iconAndText(dc, cx, px(Y_WEATHER), mWeather, H_WEATHER, w[1], old ? C_DIM : iconColor(w[1]),
            mTemp, H_TEMP, label, old ? C_DIM : C_TEXT, 9);
    }

    private function iconColor(icon) as Lang.Number {
        if (icon.equals("A") || icon.equals("C") || icon.equals("K")) { return 0xFFDC73; }
        if (icon.equals("B") || icon.equals("D")) { return 0xFFF3CF; }
        if (icon.equals("G") || icon.equals("H")) { return 0xBFE4FF; }
        if (icon.equals("I") || icon.equals("J")) { return 0xBFE9FF; }
        return C_TEXT;
    }

    private function drawSteps(dc) as Void {
        var info = ActivityMonitor.getInfo();
        var steps = (info.steps != null) ? info.steps : 0;
        var goal = (info.stepGoal != null && info.stepGoal > 0) ? info.stepGoal : 10000;
        // Left arc, fills from bottom to top
        dc.setPenWidth(px(RING_W));
        dc.setColor(C_TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(px(CX), px(CX), px(RING_R), Graphics.ARC_CLOCKWISE, 225, 135);
        var sweep = arcSweep(steps.toFloat() / goal);
        if (sweep > 0) {
            dc.setColor(C_STEPS, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(px(CX), px(CX), px(RING_R), Graphics.ARC_CLOCKWISE, 225, 225 - sweep);
        }
        drawGondola(dc, steps.toFloat() / goal);
        var s = steps.toString();
        if (steps >= 1000) {
            s = (steps / 1000).toString() + (isGerman(System.getDeviceSettings()) ? "." : ",") + (steps % 1000).format("%03d");
        }
        iconAndText(dc, px(X_STEPS), px(Y_ROW), mIcons, H_ICON, "b", C_STEPS, mValue, H_VALUE, s, C_TEXT, 7);
    }

    private function drawBattery(dc) as Void {
        var stats = System.getSystemStats();
        var level = stats.battery;
        var color = (level <= 15 && !stats.charging) ? C_LOW : C_BATTERY;
        // Right arc, fills from bottom to top
        dc.setPenWidth(px(RING_W));
        dc.setColor(C_TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(px(CX), px(CX), px(RING_R), Graphics.ARC_COUNTER_CLOCKWISE, 315, 45);
        var sweep = arcSweep(level / 100.0);
        if (sweep > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(px(CX), px(CX), px(RING_R), Graphics.ARC_COUNTER_CLOCKWISE, 315, (315 + sweep) % 360);
        }
        iconAndText(dc, px(X_BATTERY), px(Y_ROW), mIcons, H_ICON, stats.charging ? "c" : "d", color,
            mValue, H_VALUE, Math.round(level).toNumber().toString() + "%", C_TEXT, 3);
    }

    private function isGerman(settings) as Lang.Boolean {
        return settings.systemLanguage == System.LANGUAGE_DEU;
    }

    private function arcSweep(part) as Lang.Number {
        if (part > 1) { part = 1; }
        return Math.round(part * 90).toNumber();
    }

    private function drawPulse(dc) as Void {
        var hr = null;
        var info = Activity.getActivityInfo();
        if (info != null) {
            hr = info.currentHeartRate;
        }
        if (hr == null) {
            // No live value: use the last stored reading
            var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
            if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                hr = sample.heartRate;
            }
        }
        iconAndText(dc, px(CX), px(Y_PULSE), mIcons, H_ICON, "a", C_PULSE, mValue, H_VALUE,
            (hr != null) ? hr.toString() : "--", C_TEXT, 7);
    }

    // Icon and text side by side, centred together on (cx, cy). iconH, fontH and gap are layout values.
    private function iconAndText(dc, cx, cy, iconFont, iconH, icon, tint, font, fontH, str, color, gap) as Void {
        var wi = dc.getTextWidthInPixels(icon, iconFont);
        var wt = dc.getTextWidthInPixels(str, font);
        var x = cx - (wi + px(gap) + wt) / 2;
        text(dc, x, cy - px(iconH) / 2, iconFont, icon, tint);
        text(dc, x + wi + px(gap), cy - px(fontH) / 2, font, str, color);
    }

    private function text(dc, x, y, font, str, color) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_LEFT);
    }
}
