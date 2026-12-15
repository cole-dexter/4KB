CROSS ?= m68k-linux-gnu-
DISKS := $(patsubst src/%.s,docs/disks/%.bin,$(wildcard src/*.s))
.PHONY: all test serve
all: $(DISKS) docs/disks/between.d64 docs/disks/between.sid

docs/disks/%.bin: src/%.s
	@mkdir -p build docs/disks
	$(CROSS)as -m68000 --register-prefix-optional -o build/$*.o $<
	$(CROSS)ld -Ttext=0 -e start --oformat=binary -o build/$*.bin build/$*.o
	@wc -c build/$*.bin
	@test $$(wc -c < build/$*.bin) -le 4096 || (echo 'Exceeds 4 KiB' && exit 1)
	install -m 644 build/$*.bin $@

test: all
	node --test tests/*.test.mjs

serve:
	python3 -m http.server 3000 --directory docs

.PHONY: offline
offline: all
	node tools/offline.mjs

CLANG ?= clang-19
.PHONY: emulator
emulator:
	$(CLANG) --target=wasm32 -std=c11 -O3 -ffreestanding -nostdlib -mbulk-memory \
	  -Iemulator/include -fvisibility=hidden -Wl,--no-entry,--export-dynamic,--strip-all \
	  emulator/pal.c -o docs/pal.wasm

TASS ?= 64tass
docs/disks/between.prg: src/between.asm src/score.inc
	@mkdir -p build docs/disks
	$(TASS) --cbm-prg -B -o build/between.prg -l build/between.lbl $<
	@test $$(wc -c < build/between.prg) -le 4096 || (echo 'Exceeds 4 KiB' && exit 1)
	install -m 644 build/between.prg $@

docs/disks/between.d64: docs/disks/between.prg tools/disk.mjs
	node tools/disk.mjs

docs/disks/between.sid: src/soundtrack.asm src/score.inc
	$(TASS) -b -o $@ $<
