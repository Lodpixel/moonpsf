"""Write a hand-drawn 5x7 decimal PSF2 font to stdout."""
import struct
import sys

rows = [
    [14, 17, 19, 21, 25, 17, 14],
    [4, 12, 4, 4, 4, 4, 14],
    [14, 17, 1, 2, 4, 8, 31],
    [30, 1, 1, 14, 1, 1, 30],
    [2, 6, 10, 18, 31, 2, 2],
    [31, 16, 16, 30, 1, 1, 30],
    [14, 16, 16, 30, 17, 17, 14],
    [31, 1, 2, 4, 8, 8, 8],
    [14, 17, 17, 14, 17, 17, 14],
    [14, 17, 17, 15, 1, 1, 14],
]
header = struct.pack('<8I', 0x864AB572, 0, 32, 1, 10, 7, 7, 5)
bitmap = bytes(row << 3 for digit in rows for row in digit)
table = b''.join(bytes([48 + i, 255]) for i in range(10))
sys.stdout.buffer.write(header + bitmap + table)
