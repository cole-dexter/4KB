#!/bin/sh
# Run after make. VICE 3.9, 64tass and c1541. Set OPEN_ROMS to a directory
# of MEGA65 generic Open ROMs for BASIC / IEC and cartridge boot tests.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME=$work
# Build in isolation so a stale release fails comparison, even after make.
mkdir -p build "$work/src" "$work/tools"
cp Makefile "$work"
cp src/company*.asm src/company*.inc "$work/src"
cp tools/crunch.py tools/disk.mjs "$work/tools"
make -C "$work" docs/disks/company.d64 docs/disks/company.sid docs/disks/company.crt >/dev/null
for ext in prg d64 sid crt rom; do
  cmp "docs/disks/company.$ext" "$work/docs/disks/company.$ext"
done
c1541 docs/disks/company.d64 -read company "$work/extracted.prg"
cmp docs/disks/company.prg "$work/extracted.prg"
addr() {
  awk -v label="$1" '$1 == label { if (substr($3,1,1)=="$") print substr($3,2); else printf "%04x\n", $3 }' "$work/build/company.lbl"
}
# The disk program switches out the ROMs. Empty stand-ins are sufficient
# when entering through the monitor at the SYS address.
truncate -s 8192 "$work/rom"
truncate -s 4096 "$work/font"
run() {
  tv=$1
  name=$tv
  set -- -kernal "$work/rom" -basic "$work/rom" -chargen "$work/font"
  cat >"$work/start" <<MON
load "$work/extracted.prg" 0
g 080d
MON
  case "$name" in
    basic|cart-*)
      set -- -kernal "$OPEN_ROMS/kernal_generic.rom" -basic "$OPEN_ROMS/basic_generic.rom" \
        -chargen "$OPEN_ROMS/chargen_openroms.rom"
      if [ "$name" = basic ]; then
        tv=pal
        set -- "$@" -iecdevice8 +drive8truedrive -8 "$PWD/docs/disks/company.d64" \
          -keybuf 'load"company",8,1\nrun\n'
        echo x >"$work/start"
      else
        tv=${name#cart-}
        set -- "$@" -cartcrt "$PWD/docs/disks/company.crt"
        # Let reset find CBM80. Compare the ROM reader's output before
        # the first instruction at $4000 reconstructs the curves.
        cat >"$work/start" <<MON
trace exec 8009
break exec 4000
x
bsave "$work/expanded" 0 4000 $(printf '%04x' "$((0x4000+$(wc -c < "$work/build/company.raw")-3))")
x
MON
      fi
      ;;
  esac
  if [ -n "${VICE_DATA:-}" ]; then set -- "$@" -directory "$VICE_DATA"; fi

  # Trace both generated RTS instructions and the raster at completion.
  # At the final keyboard poll drive PB4 low to test the replay path.
  cat >"$work/run.mon" <<MON
trace exec $(addr lightReturn)
trace exec $(addr heartReturn)
break exec $(addr waitspace)
$(cat "$work/start")
m 02 0b
screenshot "$PWD/build/company-$name.png" 2
delete 3
break exec $(addr reboot)
> dc03 10
> dc01 ef
x
quit
MON
  log="build/company-$name.log"
  trace="$work/$name.trace"
  timeout 90 x64sc -console "$@" -drive8type 0 "-$tv" -warp -sounddev dummy \
    -soundwarpmode 1 -sidenginemodel 256 -initbreak reset -moncommands "$work/run.mon" \
    -monlogname "$trace" -monlog -limitcycles 128000000 >"$log" 2>&1 || {
      tail -20 "$log"
      exit 1
    }
  grep -aq '00 00 0d 00  0c' "$trace"
  grep -aq "Stop on  exec $(addr reboot)" "$trace"
  case "$name" in
    cart-*)
      grep -aq 'Trace  exec 8009' "$trace"
      tail -c +3 "$work/build/company.raw" | cmp - "$work/expanded"
      cmp "build/company-$tv.png" "build/company-$name.png"
      ;;
  esac
  python3 - "$trace" "$name" <<'PY'
from pathlib import Path
import re, sys
trace = Path(sys.argv[1]).read_bytes()
hits = re.findall(rb'#([12]) \(Trace  exec [0-9a-f]+\)\s+(\d+)/', trace)
n = sum(code == b'2' for code, _ in hits)
assert 330 <= n <= 360 and 4650 < len(hits) < 4740, (len(hits), n)
last = max(int(row) for _, row in hits)
assert last < 194, last  # last bitmap band starts at 50 + 8 + 17*8
print(sys.argv[2], len(hits), 'frames including', n, 'heart frames. Latest raster line', last)
PY
}
run pal
run ntsc
run ntscold
if [ -n "${OPEN_ROMS:-}" ]; then
  run basic
  run cart-pal
  run cart-ntsc
  run cart-ntscold
fi
