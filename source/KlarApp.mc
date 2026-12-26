import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background)
class KlarApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    (:typecheck(disableBackgroundCheck))
    function getInitialView() {
        // Alle 5 Minuten aufwachen (kürzer erlaubt Garmin nicht). Geladen wird nur, wenn der
        // letzte Erfolg 14 Minuten her ist. Nach einem Fehlschlag folgt so schnell ein neuer Versuch.
        Background.registerForTemporalEvent(new Time.Duration(5 * 60));
        return [new KlarView(), new KlarDelegate()];
    }

    function getServiceDelegate() {
        return [new WeatherService()];
    }

    // Läuft im Vordergrund, sobald der Hintergrundabruf fertig ist.
    function onBackgroundData(data) as Void {
        if (data instanceof Lang.Array && data.size() == 4) {
            Application.Storage.setValue("wx", data);
            WatchUi.requestUpdate();
        }
    }
}
