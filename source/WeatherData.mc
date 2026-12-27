import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.Time;
import Toybox.Weather;

// Picks the freshest weather source: Open-Meteo first, otherwise Garmin.
module WeatherData {

    const FRESH = 45 * 60;      // Open-Meteo counts as current for this long without comparing
    const MAX_AGE = 6 * 3600;   // older values are not shown at all

    // Result: [temperature °C, icon character, age in seconds] or null
    function current() as Lang.Array? {
        var now = Time.now().value();
        var garmin = Weather.getCurrentConditions();
        rememberLocation(garmin);

        var best = null;
        var wx = Application.Storage.getValue("wx");
        if (wx instanceof Lang.Array) {
            best = [wx[0], wmoIcon(wx[1], wx[2] != 0), now - wx[3]];
            if (best[2] < FRESH) {
                return best;
            }
        }
        if (garmin != null && garmin.temperature != null && garmin.observationTime != null) {
            var age = now - garmin.observationTime.value();
            if (best == null || age < best[2]) {
                best = [garmin.temperature, garminIcon(garmin.condition, phase() != 3), age];
            }
        }
        return (best != null && best[2] < MAX_AGE) ? best : null;
    }

    // Rounded to 2 decimals (about 1 km), the weather needs no more.
    function rememberLocation(garmin) as Void {
        var pos = (garmin != null) ? garmin.observationLocationPosition : null;
        if (pos == null) {
            var info = Activity.getActivityInfo();
            pos = (info != null) ? info.currentLocation : null;
        }
        if (pos == null) {
            return;
        }
        var deg = pos.toDegrees();
        var lat = Math.round(deg[0] * 100) / 100.0;
        var lon = Math.round(deg[1] * 100) / 100.0;
        if ((lat == 0 && lon == 0) || lat.abs() > 90 || lon.abs() > 180) {
            return;     // placeholder instead of a real position
        }
        var old = Application.Storage.getValue("loc");
        if (!(old instanceof Lang.Array) || old[0].toFloat() != lat.toFloat() || old[1].toFloat() != lon.toFloat()) {
            Application.Storage.setValue("loc", [lat.toFloat(), lon.toFloat()]);
        }
    }

    // Time of day from the real sun: 0 morning, 1 day, 2 evening, 3 night
    function phase() as Lang.Number {
        var now = Time.now().value();
        var today = Time.today().value();
        var rise = today + 7 * 3600;
        var set = today + 19 * 3600;
        var loc = Application.Storage.getValue("loc");
        if (loc instanceof Lang.Array) {
            var pos = new Position.Location({:latitude => loc[0], :longitude => loc[1], :format => :degrees});
            var noon = new Time.Moment(today + 12 * 3600);
            var r = Weather.getSunrise(pos, noon);
            var s = Weather.getSunset(pos, noon);
            if (r != null && s != null) {
                rise = r.value();
                set = s.value();
            }
        }
        if (now < rise - 2400 || now > set + 2400) { return 3; }
        if (now < rise + 3600) { return 0; }
        if (now > set - 3600) { return 2; }
        return 1;
    }

    // Icon characters: A sun, B moon, C/D cloudy day/night, E overcast, F fog,
    // G rain, H heavy rain, I snow, J sleet, K thunderstorm, L wind
    function wmoIcon(code, day) as Lang.String {
        if (code <= 1) { return day ? "A" : "B"; }
        if (code == 2) { return day ? "C" : "D"; }
        if (code == 3) { return "E"; }
        if (code <= 48) { return "F"; }
        if (code == 56 || code == 57 || code == 66 || code == 67) { return "J"; }
        if (code == 65 || code == 82) { return "H"; }
        if (code >= 95) { return "K"; }
        if ((code >= 71 && code <= 77) || code == 85 || code == 86) { return "I"; }
        return "G";
    }

    function garminIcon(c, day) as Lang.String {
        switch (c) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                return day ? "A" : "B";
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_THIN_CLOUDS:
                return day ? "C" : "D";
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_HAZY:
            case Weather.CONDITION_HAZE:
                return "F";
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:
                return "G";
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_HEAVY_SHOWERS:
                return "H";
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_FLURRIES:
                return "I";
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_FREEZING_RAIN:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_HAIL:
                return "J";
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
                return "K";
            case Weather.CONDITION_WINDY:
            case Weather.CONDITION_SQUALL:
                return "L";
            default:
                return "E";
        }
    }
}
