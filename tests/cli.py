"""Exercise the native CLI on a generated font, including failure paths."""
import json
import subprocess
import sys
import xml.etree.ElementTree as ET
from pathlib import Path
from tempfile import TemporaryDirectory

CLI = '_build/native/debug/build/cmd/moonpsf/moonpsf.exe'


def run(*args, status=0):
    proc = subprocess.run([CLI, *args], capture_output=True, text=True)
    assert proc.returncode == status, (args, proc.stdout, proc.stderr)
    if status:
        assert not proc.stdout and proc.stderr.strip(), (args, proc)
    else:
        assert not proc.stderr, (args, proc.stderr)
    return proc.stdout.strip()


with TemporaryDirectory() as tmp:
    src, dest = Path(tmp) / 'demo.psf', Path(tmp) / 'copy.psf'
    data = subprocess.check_output([sys.executable, 'examples/demo.py'])
    src.write_bytes(subprocess.check_output([sys.executable, 'examples/digits.py']))
    assert run('atlas', src, '10') == Path('examples/digits.svg').read_text().strip()
    image = ET.fromstring(run('atlas', src, '4'))
    assert image.attrib['viewBox'] == '0 0 28 27'
    assert len(image.findall('.//{*}title')) == 10
    run('atlas', src, '0', status=2)
    run('--json', 'atlas', src, status=2)
    assert run('coverage', src).splitlines() == [
        'mapped=10/10 scalars=10 sequences=0', 'U+0030..U+0039']
    assert json.loads(run('--json', 'info', src)) == {
        'format': 'PSF2', 'glyphs': 10, 'width': 5, 'height': 7, 'unicode': True}
    assert json.loads(run('--json', 'lookup', src, '9')) == [9]
    assert json.loads(run('--json', 'missing', src, '1😀😀')) == [128512]
    assert json.loads(run('--json', 'coverage', src))['ranges'] == [{'first': 48, 'last': 57}]
    assert json.loads(run('--json', 'coverage', src, '1112°C')) == {
        'covered': 2, 'total': 4, 'percent': 50, 'missing': [176, 67]}
    assert run('coverage', src, '') == 'covered=0/0 (n/a)'
    assert json.loads(run('--json', 'coverage', src, '')) == {'total': 0, 'covered': 0, 'missing': []}
    modified = bytearray(src.read_bytes())
    modified[32] ^= 128
    modified[-2] = 65
    other = Path(tmp) / 'modified.psf'
    other.write_bytes(modified)
    diff = json.loads(run('--json', 'diff', src, other))
    assert diff['bitmap_changed'] == [0] and diff['mapping_changed'] == [9]
    assert 'bitmap_changed=[]' in run('diff', src, src)
    src.write_bytes(data)
    assert run('info', src) == 'PSF2 1 glyphs 8x7 unicode=true'
    assert run('lookup', src, 'A\u030a') == '0'
    assert run('missing', src, 'ABBA') == 'U+42'
    assert ET.fromstring(run('svg', src, '0')).attrib['viewBox'] == '0 0 8 7'
    assert run('svg', src, '00') == run('svg', src, '0')
    for invalid in ('1', '', '-1', '0.0', '1e-400', '2147483648', '0x0'):
        run('svg', src, invalid, status=2)
    assert run('lookup', src, 'Z') == ''
    assert run('missing', src, 'AAA') == ''
    run('info', dest, status=2)
    run(status=2)
    run('convert', src, '1', dest, status=2)
    assert not dest.exists()
    run('convert', src, '2', dest)
    assert dest.read_bytes() == data
    dest.write_bytes(b'keep')
    run('convert', src, '2', dest, status=2)
    assert dest.read_bytes() == b'keep'
    for end in range(len(data)):
        src.write_bytes(data[:end])
        run('info', src, status=2)
    print(f'CLI passed, including {len(data)} truncated prefixes')
