#!/bin/sh
# Optional independent integration check with VICE 3.9. No Commodore ROMs
# are needed. VICE's monitor loads the real PRG, then performs its SYS jump.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME=$work
tass=${TASS:-64tass}
mkdir -p build
"$tass" -B --cbm-prg -q -o "$work/test.prg" -l "$work/labels" src/between.asm
cmp docs/disks/between.prg "$work/test.prg"
c1541 docs/disks/between.d64 -read between "$work/extracted.prg"
cmp docs/disks/between.prg "$work/extracted.prg"
done_pc=$(awk '$1=="done" {print substr($3,2)}' "$work/labels")
test -n "$done_pc"
# These files only satisfy startup size checks. Entry code banks out
# both ROMs and sets the VIC to read a bitmap in RAM.
truncate -s 8192 "$work/rom"
truncate -s 4096 "$work/font"
cat >"$work/run.mon" <<MON
load "$work/extracted.prg" 0
break exec $done_pc
g 080d
m 02 0e
quit
MON
# VICE_DATA can point at an unpacked usr/share/vice tree.
set --
if [ -n "${VICE_DATA:-}" ]; then set -- -directory "$VICE_DATA"; fi
timeout 60 x64sc -console "$@" -kernal "$work/rom" -basic "$work/rom" -chargen "$work/font" \
  -drive8type 0 -pal -warp -sounddev dummy -soundwarpmode 1 -sidenginemodel 256 \
  -initbreak reset -moncommands "$work/run.mon" -monlogname "$work/trace" -monlog \
  -limitcycles 78000000 -exitscreenshot "$PWD/build/vice.png" >build/vice.log 2>&1 || {
    tail -40 build/vice.log
    exit 1
  }
grep -a '00 00 0a 09' "$work/trace"
echo "VICE reached the end of Between. Final frame in build/vice.png"
