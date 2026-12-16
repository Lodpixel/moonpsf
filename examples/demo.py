"""Generate an original 8x7 sample with one glyph, mapped to A and A + ring."""
import struct
import sys

header = struct.pack('<8I', 0x864AB572, 0, 32, 1, 1, 7, 7, 8)
rows = bytes([0x18, 0x24, 0x42, 0x42, 0x7E, 0x42, 0x42])
sys.stdout.buffer.write(header + rows + b'A\xfeA\xcc\x8a\xff')
