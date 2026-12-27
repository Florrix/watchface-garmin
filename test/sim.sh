#!/bin/bash
# Läuft im Image matco/connectiq-tester. Aufruf: sim.sh [szenen] [wetter] [aod]
apt-get update -qq && apt-get install -y -qq --no-install-recommends imagemagick python3 >/dev/null 2>&1
cd /w; mkdir -p shots; export DISPLAY=:1; ok=0
openssl genrsa 4096 2>/dev/null | openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt -out /tmp/key.der
for m in "$@"; do
 frischer Simulator je Test.*rm -rf /tmp/t && cp -r /w /tmp/t && python3 test/patch.py /tmp/t $m
 frischer Simulator je Test.*(cd /tmp/t && monkeyc -f monkey.jungle -d fr265 -o /tmp/$m.prg -y /tmp/key.der -l 0 2>&1 | grep -v WARNING)
done
Xvfb :1 -screen 0 1280x1100x24 & sleep 1
shot() { import -window root -crop 631x921+0+0 +repage -quality 85 "$1"; }
for m in "$@"; do
 frischer Simulator je Test.*# frischer Simulator je Test, sonst vermischen sich die Ausgaben
 frischer Simulator je Test.*simulator >/tmp/sim.log 2>&1 & sleep 7
 frischer Simulator je Test.*echo "== $m"; stdbuf -oL monkeydo /tmp/$m.prg fr265 > shots/$m.log 2>&1 & pid=$!
 frischer Simulator je Test.*case $m in
 frischer Simulator je Test.*  aod)    sleep 16; shot shots/simulator-aod.jpg ;;
 frischer Simulator je Test.*  wetter) for i in $(seq 1 45); do grep -q "VORDERGRUND \[" shots/wetter.log && break; sleep 2; done
 frischer Simulator je Test.*          sleep 62; shot shots/simulator-wetter.jpg; grep -q "VORDERGRUND \[" shots/wetter.log || ok=1 ;;
 frischer Simulator je Test.*  szenen) sleep 11; for i in $(seq -w 1 26); do shot shots/s$i.png; sleep 0.9; done
 frischer Simulator je Test.*          montage shots/s[0-9]*.png -resize 48% -tile 6x -geometry +3+3 -quality 80 shots/simulator-szenen.jpg ;;
 frischer Simulator je Test.*esac
 frischer Simulator je Test.*kill $pid 2>/dev/null; pkill -f monkeydo; pkill -x simulator; sleep 3; cat shots/$m.log
 frischer Simulator je Test.*grep -qE "Error|Exception" shots/$m.log && ok=1
done
exit $ok
