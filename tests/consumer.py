"""Run a separate MoonBit module against the local package ZIP, never publish."""
from pathlib import Path
from shutil import copytree, ignore_patterns
from subprocess import run
from tempfile import TemporaryDirectory
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
EXPECTED = '''size=5x7
covered=1/2
.###.
#...#
#...#
#####
#...#
#...#
#...#'''

with TemporaryDirectory() as tmp:
    workspace = Path(tmp)
    build = workspace / 'artifacts'
    run(['moon', 'package', '--target-dir', build], cwd=ROOT, check=True)
    archive, = (build / 'publish').glob('*.zip')
    with ZipFile(archive) as package:
        for required in ('moon.mod', 'moon.pkg', 'LICENSE', 'README.md', 'THIRD_PARTY.md'):
            package.getinfo(required)
        package.extractall(workspace / 'library')
    app = workspace / 'app'
    copytree(ROOT / 'examples/consumer', app, ignore=ignore_patterns('_build', '.mooncakes'))
    (workspace / 'moon.work').write_text('members = ["app", "library"]\n')
    result = run(['moon', 'run', '.', '--target', 'native'], cwd=app,
                 check=True, stdout=-1, text=True)
    if result.stdout.strip() != EXPECTED:
        raise SystemExit(f'Unexpected consumer output: {result.stdout!r}')
    print(result.stdout, end='')
