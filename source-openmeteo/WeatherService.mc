import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Fetches the current temperature directly from Open-Meteo (through the phone connection).
(:background)
class WeatherService extends System.ServiceDelegate {

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var loc = Application.Storage.getValue("loc");
        var last = Application.Storage.getValue("fetched");
        var fresh = (last instanceof Lang.Number) && (Time.now().value() - last < 14 * 60);
        if (fresh || !(loc instanceof Lang.Array) || !System.getDeviceSettings().phoneConnected) {
            Background.exit(null);
            return;
        }
        Communications.makeWebRequest(
            "https://api.open-meteo.com/v1/forecast",
            {
                "latitude" => loc[0],
                "longitude" => loc[1],
                "current" => "temperature_2m,weather_code,is_day",
                "timeformat" => "unixtime"
            },
            {
                :method => Communications.HTTP_REQUEST_METHOD_GET,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
            },
            method(:onWeather)
        );
    }

    function onWeather(code as Lang.Number, data as Lang.Dictionary or Lang.String or Null) as Void {
        var result = null;
        if (code == 200 && data instanceof Lang.Dictionary) {
            var cur = data["current"];
            if (cur instanceof Lang.Dictionary && cur["temperature_2m"] != null && cur["weather_code"] != null) {
                // [temperature °C, WMO code, day (1/0), time of request]
                result = [cur["temperature_2m"], cur["weather_code"], cur["is_day"], Time.now().value()];
            }
        }
        if (result != null) {
            Application.Storage.setValue("fetched", result[3]);
        }
        Background.exit(result);
    }
}
