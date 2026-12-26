import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

class KlarView extends WatchUi.WatchFace {

    // ---- Hier lässt sich das Aussehen anpassen -------------------------------
    private const C_TEXT = 0xFFFFFF;
    private const C_DIM = 0xD3D9E0;
    private const C_TRACK = 0x16243C;
    private const C_STEPS = 0x3DDC97;
    private const C_BATTERY = 0xFFD166;
    private const C_PULSE = 0xFF6B6B;
    private const C_LOW = 0xFF7A3D;
    private const C_OLD = 0xFFE08A;
    private const C_AOD = 0x8C8C8C;

    private const CX = 208;
    private const RING_R = 205;
    private const RING_W = 6;
    private const Y_AGE = 32;
    private const Y_WEATHER = 70;
    private const Y_TIME = 170;
    private const Y_ROW = 322;
    private const Y_PULSE = 364;
    private const PEAK_GAP = 48;     // Platz für den Gipfel zwischen Stunde und Minute
    private const X_STEPS = 130;
    private const X_BATTERY = 286;

    // Zeilenhöhen der Bitmap-Fonts
    private const H_TIME = 100;
    private const H_TEMP = 34;
    private const H_VALUE = 27;
    private const H_SMALL = 17;
    private const H_WEATHER = 50;
    private const H_ICON = 32;
    // --------------------------------------------------------------------------

    private var mBold, mMid, mLight, mTemp, mValue, mSmall, mWeather, mIcons;
    private var mSleeping = false;
    private var mScene = null;      // geladenes Hintergrundbild
    private var mSceneId = -1;
    private var mWx = null;         // Wetter, wird einmal pro Minute aufgefrischt
    private var mMinute = -1;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        mBold = WatchUi.loadResource(Rez.Fonts.TimeBold);
        mMid = WatchUi.loadResource(Rez.Fonts.TimeMid);
        mLight = WatchUi.loadResource(Rez.Fonts.TimeLight);
        mTemp = WatchUi.loadResource(Rez.Fonts.Temp);
        mValue = WatchUi.loadResource(Rez.Fonts.Value);
        mSmall = WatchUi.loadResource(Rez.Fonts.Small);
        mWeather = WatchUi.loadResource(Rez.Fonts.WeatherIcons);
        mIcons = WatchUi.loadResource(Rez.Fonts.Icons);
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
            // Always-on: dünn, grau und jede Minute leicht versetzt (Einbrennschutz)
            var dx = (clock.min % 5 - 2) * 6;
            var dy = (clock.min * 2 % 5 - 2) * 8;
            drawTime(dc, hh, mm, C_AOD, dx, dy);
            return;
        }

        if (mMinute != clock.min) {
            mMinute = clock.min;
            mWx = WeatherData.current();
            loadScene();
        }
        if (mScene != null) {
            dc.drawBitmap(0, 0, mScene);
        }
        drawPrecipitation(dc, clock.sec);
        drawWeather(dc, settings);
        // Stunde und Minute links und rechts vom Gipfel
        var top = Y_TIME - H_TIME / 2;
        text(dc, CX - PEAK_GAP / 2 - dc.getTextWidthInPixels(hh, mBold), top, mBold, hh, C_TEXT);
        text(dc, CX + PEAK_GAP / 2, top, mMid, mm, C_TEXT);
        drawSteps(dc);
        drawBattery(dc);
        drawPulse(dc);
    }

    // Always-on-Uhrzeit, zentriert
    private function drawTime(dc, hh, mm, color, dx, dy) as Void {
        var str = hh + ":" + mm;
        text(dc, CX - dc.getTextWidthInPixels(str, mLight) / 2 + dx, CX - H_TIME / 2 + dy, mLight, str, color);
    }

    // Wählt eine der 24 Szenen: 6 Wetterlagen mal 4 Tageszeiten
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

    // 0 klar, 1 wolkig, 2 bedeckt oder Regen, 3 Schnee, 4 Nebel, 5 Gewitter
    private function sceneGroup(icon) as Lang.Number {
        if (icon.equals("A") || icon.equals("B")) { return 0; }
        if (icon.equals("C") || icon.equals("D") || icon.equals("L")) { return 1; }
        if (icon.equals("I")) { return 3; }
        if (icon.equals("F")) { return 4; }
        if (icon.equals("K")) { return 5; }
        return 2;
    }

    // Regen, Schnee und Blitz fallen in der Szene, solange das Display aktiv ist
    private function drawPrecipitation(dc, sec) as Void {
        if (mWx == null) {
            return;
        }
        var icon = mWx[1];
        var snow = icon.equals("I") || icon.equals("J");
        var rain = icon.equals("G") || icon.equals("H") || icon.equals("J") || icon.equals("K");
        if (rain) {
            var n = icon.equals("H") ? 60 : 34;
            dc.setPenWidth(2);
            dc.setColor(0x9CC4DE, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < n; i++) {
                var x = (i * i * 37 + i * 101 + sec * 31) % 416;
                var y = (i * i * 23 + i * 59 + sec * 83) % 262;
                dc.drawLine(x, y, x - 4, y + 13);
            }
        }
        if (snow) {
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 46; i++) {
                dc.fillCircle((i * i * 37 + i * 89 + sec * 5) % 416, (i * i * 23 + i * 57 + sec * 17) % 272, 1 + i % 3);
            }
        }
        if (icon.equals("K") && sec % 4 < 2) {
            dc.setColor(0xFFE27A, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[318, 62], [300, 92], [312, 92], [304, 116], [330, 84], [317, 84], [328, 62]]);
        }
    }

    // Die Gondel fährt mit den Schritten zur Bergstation und kommt beim Schrittziel an.
    // Das Seil ist im Hintergrundbild, gleiche Formel wie in tools/make_scenes.py.
    private function drawGondola(dc, part) as Void {
        if (part > 1) { part = 1; }
        var t = 0.05 + part * 0.90;
        var x = (44 + 328 * t).toNumber();
        var y = (244 - 22 * t + 56 * t * (1 - t)).toNumber();
        dc.setPenWidth(2);
        dc.setColor(0x1B202B, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x, y - 2, x, y + 9);
        dc.fillRectangle(x - 5, y - 2, 11, 3);
        dc.setColor(0xF0503C, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - 12, y + 8, 25, 18, 4);
        dc.setColor(0xFFF3D6, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 9, y + 12, 8, 6);
        dc.fillRectangle(x + 2, y + 12, 8, 6);
    }

    private function drawWeather(dc, settings) as Void {
        var w = mWx;
        if (w == null) {
            iconAndText(dc, CX, Y_WEATHER, mWeather, H_WEATHER, "E", C_DIM, mTemp, H_TEMP, "-", C_DIM, 9);
            return;
        }
        var t = w[0];
        if (settings.temperatureUnits == System.UNIT_STATUTE) {
            t = t * 9.0 / 5.0 + 32;
        }
        var label = Math.round(t).toNumber().toString() + "°";
        var old = w[2] > 3600;
        iconAndText(dc, CX, Y_WEATHER, mWeather, H_WEATHER, w[1], old ? C_DIM : iconColor(w[1]),
            mTemp, H_TEMP, label, old ? C_DIM : C_TEXT, 9);
        if (old) {
            // Veraltete Werte ehrlich kennzeichnen statt als aktuell auszugeben
            var h = w[2] / 3600;
            var s = isGerman(settings) ? "vor " + h + " h" : h + " h ago";
            text(dc, CX - dc.getTextWidthInPixels(s, mSmall) / 2, Y_AGE - H_SMALL / 2, mSmall, s, C_OLD);
        }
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
        // Linker Bogen, füllt sich von unten nach oben
        dc.setPenWidth(RING_W);
        dc.setColor(C_TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(CX, CX, RING_R, Graphics.ARC_CLOCKWISE, 225, 135);
        var sweep = arcSweep(steps.toFloat() / goal);
        if (sweep > 0) {
            dc.setColor(C_STEPS, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(CX, CX, RING_R, Graphics.ARC_CLOCKWISE, 225, 225 - sweep);
        }
        drawGondola(dc, steps.toFloat() / goal);
        var s = steps.toString();
        if (steps >= 1000) {
            s = (steps / 1000).toString() + (isGerman(System.getDeviceSettings()) ? "." : ",") + (steps % 1000).format("%03d");
        }
        iconAndText(dc, X_STEPS, Y_ROW, mIcons, H_ICON, "b", C_STEPS, mValue, H_VALUE, s, C_TEXT, 7);
    }

    private function drawBattery(dc) as Void {
        var stats = System.getSystemStats();
        var level = stats.battery;
        var color = (level <= 15 && !stats.charging) ? C_LOW : C_BATTERY;
        // Rechter Bogen, füllt sich von unten nach oben
        dc.setPenWidth(RING_W);
        dc.setColor(C_TRACK, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(CX, CX, RING_R, Graphics.ARC_COUNTER_CLOCKWISE, 315, 45);
        var sweep = arcSweep(level / 100.0);
        if (sweep > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(CX, CX, RING_R, Graphics.ARC_COUNTER_CLOCKWISE, 315, (315 + sweep) % 360);
        }
        iconAndText(dc, X_BATTERY, Y_ROW, mIcons, H_ICON, stats.charging ? "c" : "d", color,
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
            // Kein Live-Wert: letzten gespeicherten Messwert nehmen
            var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
            if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                hr = sample.heartRate;
            }
        }
        iconAndText(dc, CX, Y_PULSE, mIcons, H_ICON, "a", C_PULSE, mValue, H_VALUE,
            (hr != null) ? hr.toString() : "--", C_TEXT, 7);
    }

    // Icon und Text nebeneinander, gemeinsam um (cx, cy) zentriert
    private function iconAndText(dc, cx, cy, iconFont, iconH, icon, tint, font, fontH, str, color, gap) as Void {
        var wi = dc.getTextWidthInPixels(icon, iconFont);
        var wt = dc.getTextWidthInPixels(str, font);
        var x = cx - (wi + gap + wt) / 2;
        text(dc, x, cy - iconH / 2, iconFont, icon, tint);
        text(dc, x + wi + gap, cy - fontH / 2, font, str, color);
    }

    private function text(dc, x, y, font, str, color) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_LEFT);
    }
}
