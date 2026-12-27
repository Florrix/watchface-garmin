import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Touch and hold a value to open the matching Garmin view.
class KlarDelegate extends WatchUi.WatchFaceDelegate {

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Lang.Boolean {
        var pos = clickEvent.getCoordinates();
        // The areas below refer to the 416 x 416 layout in KlarView.mc
        var scale = 416.0 / System.getDeviceSettings().screenWidth;
        var x = pos[0] * scale;
        var y = pos[1] * scale;
        var type;
        if (y < 115) {
            type = Complications.COMPLICATION_TYPE_CURRENT_WEATHER;
        } else if (y < 295) {
            return false;
        } else if (y >= 345) {
            type = Complications.COMPLICATION_TYPE_HEART_RATE;
        } else if (x < 208) {
            type = Complications.COMPLICATION_TYPE_STEPS;
        } else {
            type = Complications.COMPLICATION_TYPE_BATTERY;
        }
        try {
            Complications.exitTo(new Complications.Id(type));
        } catch (e) {
            return false;   // this watch has no such view
        }
        return true;
    }
}
