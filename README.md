# Klar: Watchface für den Forerunner 265 (Music)

Uhrzeit, Datum, Wetter mit Temperatur, Puls, Akku und Schritte in einer Berglandschaft, die mitlebt:

- **Wetter:** sechs Szenen (klar, wolkig, bedeckt/Regen, Schnee, Nebel, Gewitter). Regen, Schnee und Blitze bewegen sich, solange das Display aktiv ist.
- **Tageszeit:** Morgen, Tag, Abend und Nacht nach dem Sonnenstand an deinem Ort. Zusammen sind das 24 Bilder.
- **Mond:** in klaren und wolkigen Nächten in der echten Phase, von der Uhr berechnet.
- **Gondel und linker Bogen:** fahren mit deinen Schritten zum Tagesziel. **Rechter Bogen:** Akku.
- **Finger halten** auf Wetter, Schritte, Akku oder Puls öffnet die passende Garmin-Ansicht.
- **Always-on:** nur die dünne Uhrzeit auf Schwarz.

**Stand:** Version 1.0.0 liegt seit dem 27.12.2026 bei Garmin zur Prüfung und ist über die Connect-IQ-App installiert. Temperaturabruf und Always-on sind bisher nur im Simulator geprüft.

## Weg 1: nur mit dem Handy (GitHub baut)

1. Den Signierschlüssel als Secret `DEVELOPER_KEY` speichern (Settings > Secrets and variables > Actions). Er gehört nie in dieses öffentliche Repo. Eine Kopie sicher aufbewahren: GitHub zeigt ihn nicht wieder an, und Garmin nimmt Updates nur mit demselben Schlüssel an.
2. Einen Commit mit `[build]` in der Nachricht pushen. Ohne diesen Zusatz startet kein Build. `[test]` startet den Simulator-Test.
3. Unter `dist/` liegt danach `klar-release.iq`.
4. Hochladen unter https://apps-developer.garmin.com/en-US/developer/dashboard: beim ersten Mal als neue App, danach beim vorhandenen Eintrag über "Update app" mit höherer Versionsnummer. Bilder und Texte liegen in `store/`.
5. Installieren, auch vor Garmins Freigabe: in der Adresse der App `apps-developer` durch `apps` ersetzen, den Link am Handy öffnen und in der Connect-IQ-App installieren. Dort muss dasselbe Garmin-Konto angemeldet sein wie im Dashboard.

`klar-beta.iq` ist für einen getrennten Beta-Eintrag. Garmin verlangt dafür eine andere App-ID, eine Beta wird nie zur öffentlichen App.

Der Build nutzt Community-Images (blackshadev) mit dem Garmin-SDK, nicht offizielle von Garmin.

## Weg 2: mit dem PC

1. VS Code mit der Erweiterung **Monkey C**, Java (JDK 17 oder neuer) und Garmins **SDK Manager** installieren. Darin SDK und "Forerunner 265" laden.
2. `Monkey C: Generate a Developer Key`, dann `Monkey C: Build for Device` mit `fr265`.
3. Die `.prg` per USB nach `GARMIN/Apps` auf die Uhr kopieren.

## So kommt die Temperatur zustande

- Die Uhr wacht alle 5 Minuten auf und holt über das iPhone einen Wert von Open-Meteo, wenn der letzte mindestens 14 Minuten alt ist. Schlägt ein Abruf fehl, folgt der nächste Versuch 5 Minuten später.
- Ist der Wert älter als 45 Minuten, gewinnt der neuere von Open-Meteo und Garmin-Wetter.
- Ab einer Stunde wird er mit Alter angezeigt ("vor 2 h"), ab sechs Stunden erscheint ein Strich.
- Der Ort kommt aus dem Garmin-Wetter, ersatzweise vom letzten GPS-Punkt, und geht auf rund 1 km gerundet an Open-Meteo.

**iPhone-Einstellungen:** Garmin Connect mit Standort "Immer" und Hintergrundaktualisierung an, App nicht wegwischen, Stromsparmodus meiden.

## Falls etwas hakt

- **Absturz (IQ-Symbol auf der Uhr) oder Build-Fehler zu `packingFormat`:** das Attribut in `resources/drawables/drawables.xml` überall entfernen. Die App wird dadurch größer.
- **Temperatur bleibt stehen:** Garmin Connect einmal öffnen und synchronisieren.

## Variante ohne Open-Meteo

`monkey-garmin.jungle` baut dasselbe Watchface nur mit Garmin-Wetter, ohne Hintergrundabruf und mit eigener App-ID. Der kostenlose Open-Meteo-Zugang gilt nur für nicht kommerzielle Nutzung.

## Anpassen

Farben und Positionen stehen oben in `source/KlarView.mc`. `tools/make_scenes.py` zeichnet die Landschaften, `tools/make_fonts.py` die Schriften.

Wetterdaten: Open-Meteo.com (CC BY 4.0). Schrift: Saira (OFL). Icons: Material Design Icons (Apache 2.0).
