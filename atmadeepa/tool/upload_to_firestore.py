"""Compatibility entry point for the validated, dry-run-by-default importer."""
from pathlib import Path
import subprocess
import sys

if __name__ == '__main__':
    script = Path(__file__).resolve().parents[2] / 'admin_portal' / 'scripts' / 'import_fixture.js'
    raise SystemExit(subprocess.call(['node', str(script), *sys.argv[1:]]))
