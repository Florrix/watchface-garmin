import Toybox.Application;
import Toybox.Lang;

// Variant without its own weather request: uses only Garmin weather and needs no background service.
class KlarApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new KlarView(), new KlarDelegate()];
    }
}
