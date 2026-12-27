# Klar: a mountain watch face for Garmin watches

Time, date, weather with temperature, heart rate, battery and steps in a mountain landscape that lives with your day:

- **Weather:** six scenes (clear, cloudy, overcast/rain, snow, fog, thunderstorm). Rain, snow and lightning move while the display is active.
- **Time of day:** morning, day, evening and night, following the sun at your location. Together that makes 24 images.
- **Moon:** on clear and cloudy nights in its real phase, calculated by the watch.
- **Cable car and left arc:** move with your steps towards the daily goal. **Right arc:** battery.
- **Touch and hold** weather, steps, battery or heart rate to open the matching Garmin view.
- **Always-on:** only the thin time on black.

The watch shows German texts if its language is German, otherwise English.

**Status:** Version 1.0.0 (Forerunner 265 only) was submitted to Garmin on 2026-12-27 and installed through the Connect IQ app. Version 1.1.0 adds the other watches. They are tested in the simulator, one watch per display size, not on real devices.

## Supported watches

42 round AMOLED models (`manifest.xml` has the exact list):

- **Forerunner:** 170, 170 Music, 265, 265s, 570, 965, 970
- **fēnix, epix, MARQ:** fēnix 8, 8 Pro, 9, 9 Pro and E (AMOLED), epix (Gen 2) and epix Pro, MARQ (Gen 2 and Gen 3)
- **Venu, vívoactive:** Venu 2, 2 Plus, 2S, 3, 3S, 4, vívoactive 6
- **Approach, Descent, D2:** Approach S70, S72, Descent Mk3, D2 Air X10, Mach 1, Mach 2, Mach 2 Pro

Not supported:

- **Forerunner 165 and 165 Music, vívoactive 5, Approach S50:** AMOLED watches without enhanced graphics support. The simulator crashes when it draws the scenes for the 165 Music, vívoactive 5 and S50.
- **Forerunner 70, Instinct 3 AMOLED, Descent G2:** also without that support, and like the Forerunner 165 they cannot compress the images, the app would be about ten times as large.
- **Watches without AMOLED** (for example Forerunner 255 and 955, fēnix 7, Solar models): 64 colours and smaller displays need their own artwork.
- **Rectangular watches** (Venu Sq 2, Venu X1) and the Instinct Crossover with its physical hands.

## Publish an update

1. Raise `version` in `manifest.xml` and `manifest-garmin.xml`.
2. Push a commit to `main` with `[build]` in the message. Without it no build starts. `[test]` starts the simulator test.
3. After a few minutes, download [klar-release.iq](https://github.com/Florrix/watchface-garmin/releases/latest/download/klar-release.iq) from the latest release.
4. Open the app in the [Garmin dashboard](https://apps-developer.garmin.com/en-US/developer/dashboard), choose "Update app", select the file and enter the same version number. Texts and images are in `store/`.
5. Install it, even before Garmin's approval: replace `apps-developer` with `apps` in the address of the app page, open that link on the phone and install it in the Connect IQ app. The phone must use the same Garmin account as the dashboard.

**Signing key:** the build reads it from the secret `DEVELOPER_KEY` (base64, Settings > Secrets and variables > Actions). It never belongs in this public repo. Keep a copy in a safe place: GitHub does not show it again, and Garmin only accepts updates signed with the same key.

A release also contains `klar-beta.iq` for a separate beta entry (Garmin requires another app ID, a beta never becomes the public app), `klar-garmin.iq` (see below) and `klar-fr265.prg` for USB. The build uses a community image (matco/connectiq-tester) with Garmin's SDK, not an official one.

## Build on a PC

1. Install VS Code with the extension **Monkey C**, Java (JDK 17 or newer) and Garmin's **SDK Manager**. Use it to load the SDK and your watch.
2. Run `Monkey C: Generate a Developer Key`, then `Monkey C: Build for Device`.
3. Copy the `.prg` over USB to `GARMIN/Apps` on the watch.

## Where the temperature comes from

- The watch wakes up every 5 minutes and requests a value from Open-Meteo through the phone if the last one is at least 14 minutes old. If a request fails, the next attempt follows 5 minutes later.
- If the value is older than 45 minutes, the newer one of Open-Meteo and Garmin weather wins.
- From one hour on it is shown with its age ("2 h ago"), from six hours on a dash appears.
- The location comes from Garmin weather, otherwise from the last GPS point, and is sent to Open-Meteo rounded to about 1 km.

**iPhone settings:** allow Garmin Connect location access "Always" and background refresh, don't swipe the app away, avoid low power mode.

## If something goes wrong

- **Crash (IQ symbol on the watch) or build error about `packingFormat`:** remove the attribute in `tools/make_scenes.py` and run it again. The app gets larger.
- **Temperature does not change:** open Garmin Connect once and sync.

## Variant without Open-Meteo

`monkey-garmin.jungle` builds the same watch face with Garmin weather only, without background requests and with its own app ID. The free Open-Meteo access is for non-commercial use only.

## Customise

Colours and positions are at the top of `source/KlarView.mc`. They refer to a 416 x 416 display and are scaled to the watch. Fonts and scenes exist once per display size in `resources-round-*`:

- `tools/sizes.py` lists the display sizes
- `tools/make_fonts.py` creates the fonts, `tools/make_scenes.py` the landscapes
- `tools/make_store.py` renders the store images

Another watch with one of these sizes only needs a line in both manifests.

Weather data: Open-Meteo.com (CC BY 4.0). Font: Saira (OFL). Icons: Material Design Icons (Apache 2.0).
