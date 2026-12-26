import Toybox.Application;
import Toybox.Lang;

// Variante ohne eigenen Wetterabruf: nutzt nur das Garmin-Wetter und braucht keinen Hintergrunddienst.
class KlarApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new KlarView(), new KlarDelegate()];
    }
}
