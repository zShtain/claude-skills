"""Print an HTML file to PDF with headless Chrome/Edge/Chromium.

    python render.py SOURCE.html OUT.pdf

Uses printlib.render: fresh browser profile (works while the user's browser
is open), no header/footer, and a loud failure if no fresh PDF appears.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import printlib  # noqa: E402

if len(sys.argv) != 3:
    raise SystemExit(__doc__)
p = printlib.render(sys.argv[1], sys.argv[2])
print(f"RENDERED {p} ({p.stat().st_size} bytes)")
