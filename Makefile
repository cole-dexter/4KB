CROSS ?= m68k-linux-gnu-
DISKS := $(patsubst src/%.s,docs/disks/%.bin,$(wildcard src/*.s))
.PHONY: all test serve
all: $(DISKS)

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
