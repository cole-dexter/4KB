"""Optional differential test against Musashi via machine68k 0.5.3."""
import hashlib
import sys
from pathlib import Path
import struct
import subprocess
from machine68k import Machine, CPUType

disk = sys.argv[1] if len(sys.argv)>1 else 'ascension'
digests = subprocess.check_output(['node', 'tests/trace.mjs', disk], text=True).splitlines()
machine = Machine(CPUType.M68000, 128)
cpu = machine.cpu
base = 8192  # leave the exception vector table free
machine.mem.w_block(base, Path(f'docs/disks/{disk}.bin').read_bytes())


def hook(op, pc):
    n = (pc - 512) // 4
    if n == 0:
        return machine.create_execute_end("done")
    address = cpu.r_reg(8) - base if n in (4, 8) else 0
    events.update(struct.pack(">6H", n, cpu.r16_reg(0), cpu.r16_reg(1),
                              cpu.r16_reg(2), cpu.r16_reg(3), address))


for n in range(9):
    addr = 512 + n*4
    machine.mem.w32(128 + n*4, addr)
    machine.mem.w16(addr, 0xa000 | machine.traps.alloc(hook))
    machine.mem.w16(addr + 2, 0x4e73)  # RTE, preserving the interrupted CCR

for tick, expected in enumerate(digests):
    events = hashlib.sha256()
    cpu.w_sr(0x2700)
    for i in range(15):
        cpu.w_reg(i, 0)
    cpu.w_sp(65536)
    cpu.w_reg(7, tick)
    cpu.w_pc(base)
    result = machine.execute(5000000)
    assert result.result and events.hexdigest() == expected, f"frame {tick} differs"
print(f"{len(digests)} frames agree with Musashi")
