CROSS ?= m68k-linux-gnu-
DISKS := $(patsubst src/%.s,docs/disks/%.bin,$(wildcard src/*.s))
.PHONY: all test serve
C64 := between company
all: $(DISKS) $(foreach name,$(C64),docs/disks/$(name).d64 docs/disks/$(name).sid) docs/disks/company.crt docs/disks/axiom.html

docs/disks/%.bin: src/%.s
	@mkdir -p build docs/disks
	$(CROSS)as -m68000 --register-prefix-optional -o build/$*.o $<
	$(CROSS)ld -Ttext=0 -e start --oformat=binary -o build/$*.bin build/$*.o
	@wc -c build/$*.bin
	@test $$(wc -c < build/$*.bin) -le 4096 || (echo 'Exceeds 4 KiB' && exit 1)
	install -m 644 build/$*.bin $@

WAT2WASM ?= wat2wasm
docs/disks/axiom.wasm: src/axiom.wat
	@mkdir -p build docs/disks
	$(WAT2WASM) $< -o build/axiom.wasm
	@test $$(wc -c < build/axiom.wasm) -le 4000 || (echo 'Exceeds 4,000 bytes' && exit 1)
	install -m 644 build/axiom.wasm $@

docs/disks/axiom.html: docs/disks/axiom.wasm tools/axiom.py
	python3 tools/axiom.py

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

docs/disks/%.d64: docs/disks/%.prg tools/disk.mjs
	node tools/disk.mjs $*

docs/disks/between.sid: src/soundtrack.asm src/score.inc
	$(TASS) -b -o $@ $<

build/company.lz: src/company.asm src/company-music.inc src/company-heart.inc tools/crunch.py
	@mkdir -p build docs/disks
	$(TASS) --case-sensitive --cbm-prg -B -o build/company.raw -l build/company.lbl $<
	python3 tools/crunch.py build/company.raw $@

docs/disks/company.prg: src/company-loader.asm build/company.lz
	@mkdir -p docs/disks
	$(TASS) --case-sensitive --cbm-prg -o build/company.prg $<
	@wc -c build/company.prg
	@test $$(wc -c < build/company.prg) -le 4000 || (echo 'Exceeds 4,000 bytes' && exit 1)
	install -m 644 build/company.prg $@

docs/disks/company.rom: src/company-loader.asm build/company.lz
	@mkdir -p docs/disks
	$(TASS) --case-sensitive -D cartridge=1 -b -o $@ $<

docs/disks/company.crt: src/company-cart.asm docs/disks/company.rom
	$(TASS) --case-sensitive -b -o $@ $<

docs/disks/company.sid: src/company-sid.asm src/company-music.inc
	@mkdir -p docs/disks
	$(TASS) --case-sensitive -B -b -o $@ $<
