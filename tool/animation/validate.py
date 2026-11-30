"""Checks this app's recipes with forge_motion's validate.py: on both bodies'
rigs where preview.sh has built them, and against the catalogue's mistake
lines.

  python3 tool/animation/validate.py [exercise id ...]     (default: every recipe)
"""

import json
import os
import subprocess
import sys

import forge

ids = sys.argv[1:] or forge.recipe_ids()
catalogue = forge.catalogue()
lines = {e: len(catalogue[e]["l10n"]["en"].get("mistakes", [])) for e in ids if e in catalogue}
os.makedirs(forge.BUILD, exist_ok=True)
lines_path = os.path.join(forge.BUILD, "lines.json")
with open(lines_path, "w") as f:
    json.dump(lines, f)
rigs = [arg for body in forge.BODIES if os.path.exists(forge.rig(body)) for arg in ("--rig", forge.rig(body))]
command = [sys.executable, os.path.join(forge.TOOLS, "validate.py"), "--kits", forge.KITS, "--lines", lines_path, *rigs]
sys.exit(subprocess.call(command + [forge.recipe_path(e) for e in ids]))
