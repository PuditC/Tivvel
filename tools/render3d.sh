#!/bin/bash
# Screenshot every state of one or more three.js pet pages and build a comparison sheet.
# usage: render3d.sh <round_dir> <page.html> [...]
# needs: Chrome (headless, swiftshader WebGL). Run outside the Claude sandbox.
set -u
ROUND="$1"; shift
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PROF="${TMPDIR:-/tmp}/chrome-prof-3d"; mkdir -p "$PROF" "$ROUND/shots"
STATES="idle thinking working input done"

shot() { # page state bg size out
  timeout 60 "$CHROME" --headless=new --hide-scrollbars --allow-file-access-from-files \
    --enable-unsafe-swiftshader --use-angle=swiftshader --user-data-dir="$PROF" \
    --force-device-scale-factor=1 --virtual-time-budget=2500 \
    --screenshot="$5" --window-size="$4,$4" \
    "file://$ROUND/$1$( [[ $1 == *\?* ]] && echo "&" || echo "?" )state=$2&bg=$3&size=$4" >/dev/null 2>&1
  [ -s "$5" ] || echo "FAILED: $1 $2 $3 $4"
}

SHEET="$ROUND/sheet3d.html"
echo '<!doctype html><meta charset="utf-8"><style>body{font:13px -apple-system,sans-serif;margin:12px;background:#fff}
.row{display:flex;gap:8px;align-items:center;margin:6px 0}.lab{width:110px;font-weight:600}
.c{display:flex;flex-direction:column;align-items:center;gap:4px;font-size:11px;color:#666}
.s{display:flex;align-items:center;justify-content:center;width:44px;height:44px;border-radius:6px}</style>' > "$SHEET"
for page in "$@"; do
  name=$(echo "$page" | sed -e "s/\.html//" -e "s/[?&=]/-/g")
  for bg in light dark; do
    row="<div class=row><div class=lab>$name · $bg</div>"
    for st in $STATES; do
      big="shots/$name-$st-$bg-240.png"; small="shots/$name-$st-$bg-40.png"
      shot "$page" "$st" "$bg" 240 "$ROUND/$big"
      shot "$page" "$st" "$bg" 40 "$ROUND/$small"
      col=$([ "$bg" = dark ] && echo '#1e1e1e' || echo '#f4f4f4')
      row="$row<div class=c><img src=$big width=150><div class=s style=background:$col><img src=$small width=40></div>$st</div>"
    done
    echo "$row</div>" >> "$SHEET"
  done
done
n=$(( $# * 2 ))
timeout 60 "$CHROME" --headless=new --hide-scrollbars --allow-file-access-from-files --user-data-dir="$PROF" \
  --force-device-scale-factor=1 --screenshot="$ROUND/sheet3d.png" --window-size=1000,$(( n * 225 + 30 )) \
  "file://$SHEET" 2>&1 | grep written
