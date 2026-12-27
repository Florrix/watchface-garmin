#!/bin/bash
# Runs in the image matco/connectiq-tester. Usage: DEVICE=fr265 sim.sh [scenes] [weather] [aod]
DEVICE=${DEVICE:-fr265}
apt-get update -qq && apt-get install -y -qq --no-install-recommends imagemagick python3 >/dev/null 2>&1
cd /w || exit 1; mkdir -p shots; export DISPLAY=:1; ok=0
openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt -out /tmp/key.der
for m in "$@"; do
  rm -rf /tmp/t && cp -r /w /tmp/t && python3 test/patch.py /tmp/t $m || exit 1
  (cd /tmp/t && monkeyc -f monkey.jungle -d $DEVICE -o /tmp/$m.prg -y /tmp/key.der -l 0 2>&1 | grep -v WARNING)
  [ -s /tmp/$m.prg ] || { echo "::error::$m did not build for $DEVICE"; exit 1; }
done
Xvfb :1 -screen 0 1400x1400x24 & sleep 1
# The simulator window sits at the top left of an otherwise black screen
shot() { import -window root -trim +repage -quality 85 "$1"; }
for m in "$@"; do
  # Fresh simulator per test. Text output only arrives in the first test, so run weather first
  simulator >/tmp/sim.log 2>&1 & sleep 7
  echo "== $DEVICE $m"; stdbuf -oL monkeydo /tmp/$m.prg $DEVICE > shots/$m.log 2>&1 & pid=$!
  case $m in
    aod)     sleep 16; shot shots/$DEVICE-aod.jpg ;;
    weather) for i in $(seq 1 45); do grep -q "FOREGROUND \[" shots/weather.log && break; sleep 2; done
             sleep 62; shot shots/$DEVICE-weather.jpg; grep -q "FOREGROUND \[" shots/weather.log || ok=1 ;;
    scenes)  sleep 11; for i in $(seq -w 1 26); do shot shots/s$i.png; sleep 0.9; done
             montage shots/s[0-9]*.png -resize 300x -tile 6x -geometry +3+3 -quality 80 shots/$DEVICE-scenes.jpg
             cp shots/s08.png /tmp/one.png && convert /tmp/one.png -quality 90 shots/$DEVICE-single.jpg ;;
  esac
  pgrep -x simulator >/dev/null || { echo "::error::Simulator crashed: $DEVICE $m"; tail -20 /tmp/sim.log; ok=1; }
  kill $pid 2>/dev/null; pkill -f monkeydo; pkill -x simulator; sleep 3; cat shots/$m.log
  grep -qE "Error|Exception" shots/$m.log && ok=1
done
exit $ok
