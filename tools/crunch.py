"""Minimum-bit parse of a C64 load image for the decoder in company-loader.asm.

The encoder interleaves raw bytes with control bytes. A control bit of zero
introduces a literal. One introduces two positive integers and one raw byte:
length - 1, 1 + (distance - 1) // 256, and (distance - 1) % 256. Integers
are interlaced Elias gamma codes with a leading value of one implied. A
length code of 256 overflows the decoder's eight-bit register to end the file.
"""

from collections import defaultdict
from pathlib import Path
import sys


def parse(data):
    n = len(data)
    cost, choice = [0] * (n + 1), [None] * n
    pairs = defaultdict(list)
    for i in range(n - 1, -1, -1):
        pairs[data[i:i+2]].append(i)
    for i in range(n - 1, -1, -1):
        cost[i] = 9 + cost[i+1]
        choice[i] = (1, 0)
        if i == n - 1:
            continue
        positions = pairs[data[i:i+2]]
        positions.pop(0)
        # Nearest matches first. Only a longer match could save more bits.
        longest = 1
        limit = min(n - i, 255)
        for j in positions:
            offset = i - j - 1
            if longest == limit:
                break
            if data[i+longest] != data[j+longest]:
                continue
            length = 2
            while length < limit and data[i+length] == data[j+length]:
                length += 1
            for size in range(longest + 1, length + 1):
                bits = 9 + gamma_cost(size-1) + gamma_cost(1 + (offset >> 8))
                candidate = bits + cost[i+size]
                if candidate < cost[i]:
                    cost[i] = candidate
                    choice[i] = (size, offset)
            longest = max(length, longest)
    return choice


def gamma_cost(n):
    return n.bit_length() * 2 - 1


def pack(data):
    result = bytearray()
    position = used = 0

    def bit(b):
        nonlocal position, used
        if not used:
            position = len(result)
            result.append(0)
        result[position] |= b << (7-used)
        used = (used+1) % 8

    def gamma(n):
        for b in bin(n)[3:]:
            bit(1)
            bit(int(b))
        if n < 256:
            bit(0)

    choices = parse(data)
    i = 0
    while i < len(data):
        size, offset = choices[i]
        bit(int(size > 1))
        if size == 1:
            result.append(data[i])
        else:
            gamma(size-1)
            gamma(1 + (offset >> 8))
            result.append(offset & 255)
        i += size
    bit(1)
    gamma(256)
    return result


if __name__ == '__main__':
    source, target = map(Path, sys.argv[1:])
    program = source.read_bytes()
    assert program[:2] == b'\x00\x40' and len(program) <= 0x2002
    target.write_bytes(pack(program[2:]))
