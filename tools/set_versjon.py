#!/usr/bin/env python3
"""Skriv versjonsnummeret inn i export_presets.cfg.

    python3 tools/set_versjon.py v1.1

Utgivinga på GitHub gjer dette sjølv ut frå taggen.
"""
import re
import sys
from pathlib import Path

PRESETS = Path(__file__).resolve().parent.parent / "export_presets.cfg"

match = re.fullmatch(r"v?(\d+\.\d+(?:\.\d+)?)", sys.argv[1] if len(sys.argv) == 2 else "")
if not match:
    sys.exit("Bruk: set_versjon.py v1.1 (eller v1.1.2)")
version = match[1]
# Windows krev alltid fire tal.
windows = ".".join((version.split(".") + ["0", "0"])[:4])

text = PRESETS.read_text(encoding="utf-8")
for key, value in {"short_version": version, "version": version,
                   "file_version": windows, "product_version": windows}.items():
    text, count = re.subn(rf'^application/{key}=".*"$', f'application/{key}="{value}"', text, flags=re.M)
    if count != 1:
        sys.exit(f"Fann ikkje application/{key} i {PRESETS.name}")
PRESETS.write_text(text, encoding="utf-8")
print(f"Versjon {version} (Windows {windows})")
