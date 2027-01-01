#!/usr/bin/env python3
"""Fails when AGENTS.md or the README is behind the version in the code, or AGENTS.md names a file that is not there."""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
agents = (root / "AGENTS.md").read_text(encoding="utf-8")
version = re.search(r'VERSION = "([^"]+)"', (root / "scripts/realstuntz.luau").read_text(encoding="utf-8")).group(1)
wrong = []
if f"**Version:** {version} " not in agents:
    wrong.append(f'AGENTS.md: "Where things stand" is not about {version}')
if not re.search(rf"^\| [^|]*\b{re.escape(version)}\b[^|]*\|", agents.split("## History")[-1], re.M):
    wrong.append(f"AGENTS.md: no line for {version} in History")
if version not in (root / "README.md").read_text(encoding="utf-8"):
    wrong.append(f"README.md does not name {version}")
for name in re.findall(r"`((?:scripts|tests|docs)/[\w./]+\.\w+)`", agents.split("## Every push")[0]):
    if not (root / name).exists():
        wrong.append(f"AGENTS.md names {name}, which is not there")
print("\n".join(wrong) or f"Docs match {version}.")
sys.exit(bool(wrong))
