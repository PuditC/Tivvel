#!/bin/bash
# Gate for the outfit system in pet/pet.html + pet/outfits/calendar.js. Exit 0 only if everything holds.
# Needs Chrome (headless, swiftshader), node, ffmpeg. Run outside the Claude sandbox.
P="$(cd "$(dirname "$0")/.." && pwd)"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PROF="${TMPDIR:-/tmp}/chrome-prof-gate"; OUT="${TMPDIR:-/tmp}/gate-outfits"; mkdir -p "$PROF" "$OUT"
fail=0
bad() { echo "FAIL: $*"; fail=1; }
ok() { echo "ok:   $*"; }

[ -f "$P/pet.html" ] || { echo "FAIL: $P/pet.html missing"; exit 1; }
[ -f "$P/outfits/calendar.js" ] || { echo "FAIL: $P/outfits/calendar.js missing"; exit 1; }

# 1. calendar picks the right outfit (dates are local time)
node --input-type=module -e "
import { pickOutfit } from 'file://$P/outfits/calendar.js';
const cases = [
  ['2026-12-24T10:00', 'christmas'], ['2026-12-20T08:00', 'christmas'], ['2026-12-27T14:00', 'day'],
  ['2026-12-31T20:00', 'newyear'], ['2027-01-02T09:00', 'newyear'], ['2027-01-03T09:00', 'morning'],
  ['2027-02-05T12:00', 'chinesenewyear'], ['2027-02-08T12:00', 'chinesenewyear'], ['2027-02-09T12:00', 'day'],
  ['2028-01-26T12:00', 'chinesenewyear'], ['2027-04-13T12:00', 'songkran'], ['2027-04-17T12:00', 'day'],
  ['2027-10-31T21:00', 'halloween'], ['2027-11-14T19:00', 'loykrathong'], ['2027-11-15T19:00', 'night'],
  ['2026-12-03T05:00', 'morning'], ['2026-12-03T10:59', 'morning'], ['2026-12-03T11:00', 'day'],
  ['2026-12-03T16:59', 'day'], ['2027-02-14T12:00', 'valentine'], ['2027-02-15T12:00', 'day'], ['2029-02-14T12:00', 'chinesenewyear'], ['2026-12-03T17:00', 'night'], ['2026-12-03T03:00', 'night'],
];
let bad = 0;
for (const [iso, want] of cases) {
  const got = pickOutfit(new Date(iso));
  if (got !== want) { console.log('FAIL: calendar ' + iso + ' -> ' + got + ' (want ' + want + ')'); bad = 1; }
}
if (!bad) console.log('ok:   calendar ' + cases.length + ' cases');
process.exit(bad);
" || fail=1

dom() { # url -> prints DOM; console errors go to $OUT/console.log
  timeout 60 "$CHROME" --headless=new --allow-file-access-from-files --enable-unsafe-swiftshader \
    --use-angle=swiftshader --user-data-dir="$PROF" --virtual-time-budget=2500 \
    --enable-logging=stderr --v=0 --dump-dom "file://$P/pet.html?$1" 2>>"$OUT/console.log"
}
attr() { grep -o "data-$1=\"[^\"]*\"" | head -1 | sed 's/.*="\(.*\)"/\1/'; }

: > "$OUT/console.log"
# 2. explicit outfit loads in every state (update()'s state is checked from screenshots in step 4)
for st in idle thinking working input done; do
  d=$(dom "outfit=_test&state=$st")
  [ "$(echo "$d" | attr outfit)" = "_test" ] || bad "outfit=_test state=$st: data-outfit=$(echo "$d" | attr outfit)"
done
ok "explicit outfit checked in 5 states"

# 3. auto mode requests the calendar's outfit; a missing module must not break the page
for c in "2026-12-24T10:00 christmas" "2026-12-03T08:00 morning" "2026-12-03T14:00 day" "2026-12-03T23:00 night"; do
  set -- $c
  d=$(dom "outfit=auto&now=$1")
  [ "$(echo "$d" | attr outfit-requested)" = "$2" ] || bad "auto now=$1: requested=$(echo "$d" | attr outfit-requested) want $2"
done
d=$(dom "outfit=missing_xyz")
[ "$(echo "$d" | attr outfit)" = "none" ] || bad "missing outfit: data-outfit=$(echo "$d" | attr outfit) want none"
d=$(dom "outfit=none")
[ "$(echo "$d" | attr outfit)" = "none" ] || bad "outfit=none: data-outfit=$(echo "$d" | attr outfit)"
if grep -q "Uncaught" "$OUT/console.log"; then bad "uncaught errors:"; grep "Uncaught" "$OUT/console.log" | head -5; fi
ok "auto / missing / none checked"

# 4. the test outfit's pieces are actually drawn at the anchors (pixel count of pure colours)
count() { # png r g b -> number of pixels close to that colour
  ffmpeg -loglevel error -y -i "$1" -f rawvideo -pix_fmt rgb24 "$OUT/px.rgb" &&
  python3 -I -c "
import sys
b=open(sys.argv[1],'rb').read(); r,g,bl=map(int,sys.argv[2:5])
print(sum(1 for i in range(0,len(b),3) if abs(b[i]-r)<30 and abs(b[i+1]-g)<30 and abs(b[i+2]-bl)<30))" "$OUT/px.rgb" "$2" "$3" "$4"
}
# hat colour per state comes from _test.js update(t, state), so this also proves update() gets the right state
for c in "idle 255 0 255" "thinking 255 0 0" "working 128 0 0" "input 0 0 255" "done 255 255 0"; do
  set -- $c; st=$1
  png="$OUT/test-$st.png"
  timeout 60 "$CHROME" --headless=new --hide-scrollbars --allow-file-access-from-files --enable-unsafe-swiftshader \
    --use-angle=swiftshader --user-data-dir="$PROF" --force-device-scale-factor=1 --virtual-time-budget=2500 \
    --screenshot="$png" --window-size=240,240 "file://$P/pet.html?outfit=_test&state=$st&size=240" >/dev/null 2>&1
  m=$(count "$png" "$2" "$3" "$4"); c=$(count "$png" 0 255 255); g=$(count "$png" 0 255 0)
  [ "$m" -gt 40 ] && [ "$c" -gt 20 ] && [ "$g" -gt 40 ] && ok "anchors + update(state) in $st (head=$m hand=$c neck=$g px)" \
    || bad "in $st: head(state colour)=$m hand=$c neck=$g px"
done
d=$(dom "state=done"); [ "$(echo "$d" | attr outfit)" != "" ] || bad "default (auto) page has no data-outfit"

[ $fail = 0 ] && echo "GATE PASS" || echo "GATE FAIL"
exit $fail
