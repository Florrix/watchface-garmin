"""Turns a copy of the project into a test version: scenes (a different scene every second),
weather (background request at once, fixed location), aod (always-on view)."""
import sys
root, mode = sys.argv[1:3]
def sub(p, *r):
    s = open(p).read()
    for a, b in r:
        assert s.count(a) == 1, (p, a); s = s.replace(a, b)
    open(p, "w").write(s)
if mode == "scenes":
    sub(root + "/source/KlarView.mc",
        ("        if (mMinute != clock.min) {\n", "        if (true) {\n"),
        ("            mWx = WeatherData.current();\n", '''            var g = (mTick / 4) % 6;
                mWx = [mTick - 12.4, "ACGIFK".substring(g, g + 1), (g == 5) ? 7300 : 0];
                var st = System.getSystemStats();
                System.println("TICK " + mTick + " icon=" + mWx[1] + " phase=" + (mTick % 4) + " mem=" + st.usedMemory + "/" + st.totalMemory);
    '''),
        ("var id = WeatherData.phase();", "var id = mTick % 4;\n        mTick += 1;"),
        ("    private var mMinute = -1;", "    private var mMinute = -1;\n    private var mTick = 0;"))

if mode == "weather":
    # own app ID: otherwise Garmin blocks the immediate request (at most every 5 minutes per app)
    import re
    m = root + "/manifest.xml"; x = open(m).read()
    open(m, "w").write(re.sub(r'application id="[^"]+"', 'application id="0f0e0d0c-1111-4222-8333-444455556666"', x))
    sub(root + "/source-openmeteo/KlarApp.mc",
        ("Background.registerForTemporalEvent(new Time.Duration(5 * 60));",
         'Application.Storage.setValue("loc", [52.52, 13.41]);\n        Background.registerForTemporalEvent(Time.now());'),
        ("    function onBackgroundData(data) as Void {\n", '    function onBackgroundData(data) as Void {\n        System.println("FOREGROUND " + data);\n'))
    # fixed location Berlin, log the time of day
    sub(root + "/source/WeatherData.mc",
        ("        rememberLocation(garmin);\n", ""),
        ("        if (now < rise - 2400", '        System.println("SUN now=" + now + " rise=" + rise + " set=" + set);\n        if (now < rise - 2400'),
        ("import Toybox.Position;\n", "import Toybox.Position;\nimport Toybox.System;\n"))
    sub(root + "/source-openmeteo/WeatherService.mc",
        ("        var result = null;\n", '        var result = null;\n        System.println("RESPONSE " + code + " " + data);\n'))
if mode == "aod":
    sub(root + "/source/KlarView.mc", ("if (mSleeping && settings.requiresBurnInProtection)", "if (settings.requiresBurnInProtection)"))
