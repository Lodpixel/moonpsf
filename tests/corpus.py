"""Compare local fonts to kbd without installing or redistributing them."""
import gzip
import struct
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

CLI = Path('_build/native/debug/build/cmd/moonpsf/moonpsf.exe')


def bitmap(data):
    if data.startswith(b'\x36\x04'):
        start, count, size = 4, 256 << (data[2] & 1), data[3]
        width, height = 8, size
    else:
        start, _, count, size, height, width = struct.unpack_from('<6I', data, 8)
    return width, height, count, data[start:start + count * size]


def table(path):
    return subprocess.check_output(['psfgettable', path])


def check(font):
    with TemporaryDirectory() as tmp:
        src = Path(tmp) / 'input.psf'
        original = gzip.decompress(font.read_bytes())
        src.write_bytes(original)
        for version in (['2', '1'] if original[0] == 0x36 else ['2']):
            dest = Path(tmp) / f'v{version}.psf'
            subprocess.run([CLI, 'convert', src, version, dest], check=True)
            if bitmap(original) != bitmap(dest.read_bytes()) or table(src) != table(dest):
                raise ValueError(f'bitmap or Unicode mismatch: {font} -> PSF{version}')
            src = dest


if __name__ == '__main__':
    root = Path(sys.argv[1] if len(sys.argv) > 1 else '/usr/share/kbd/consolefonts')
    fonts = sorted(root.glob('*.psf*.gz'))
    if not fonts:
        raise SystemExit('No compressed PSF fonts found')
    for font in fonts:
        try:
            check(font)
        except Exception:
            print('Failed:', font, file=sys.stderr)
            raise
    print(f'{len(fonts)} fonts passed')
