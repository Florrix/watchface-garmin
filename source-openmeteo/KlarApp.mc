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
        // Wake up every 5 minutes (Garmin allows no less). It only loads when the last success is
        // 14 minutes old, so a failed request is retried soon.
        Background.registerForTemporalEvent(new Time.Duration(5 * 60));
        return [new KlarView(), new KlarDelegate()];
    }

    function getServiceDelegate() {
        return [new WeatherService()];
    }

    // Runs in the foreground once the background request is done.
    function onBackgroundData(data) as Void {
        if (data instanceof Lang.Array && data.size() == 4) {
            Application.Storage.setValue("wx", data);
            WatchUi.requestUpdate();
        }
    }
}
