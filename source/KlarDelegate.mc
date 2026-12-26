import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

// Finger auf einen Wert halten öffnet die passende Garmin-Ansicht.
class KlarDelegate extends WatchUi.WatchFaceDelegate {

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Lang.Boolean {
        var pos = clickEvent.getCoordinates();
        var type;
        if (pos[1] < 115) {
            type = Complications.COMPLICATION_TYPE_CURRENT_WEATHER;
        } else if (pos[1] < 295) {
            return false;
        } else if (pos[1] >= 345) {
            type = Complications.COMPLICATION_TYPE_HEART_RATE;
        } else if (pos[0] < 208) {
            type = Complications.COMPLICATION_TYPE_STEPS;
        } else {
            type = Complications.COMPLICATION_TYPE_BATTERY;
        }
        try {
            Complications.exitTo(new Complications.Id(type));
        } catch (e) {
            return false;   // Ansicht auf dieser Uhr nicht vorhanden
        }
        return true;
    }
}
