"""This app's side of forge_motion's authoring tools (forge_motion's `tool/`,
format and tools in its library documentation): where they are and where
this app keeps recipes, kits, bodies and the catalogue. Importing it puts
the tools on the path, so `import recipe` and `from pose import Rig` work.

  python3 tool/animation/forge.py     prints the tools' folder

The tools are the copy of forge_motion the app pins (or a local override),
read from .dart_tool/package_config.json: run `flutter pub get` first.
"""

import json
import os
import sys
from urllib.parse import urljoin, urlparse
from urllib.request import pathname2url, url2pathname

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
RECIPES = os.path.join(ROOT, "content", "animations")
KITS = os.path.join(RECIPES, "_kits.json")
CATALOGUE = os.path.join(ROOT, "content", "exercises")
BUILD = os.path.join(ROOT, "build", "animation")
LOOK = os.path.join(ROOT, "tool", "animation", "look.json")
BODIES = ("male", "female")


def tools():
    config = os.path.join(ROOT, ".dart_tool", "package_config.json")
    with open(config) as f:
        package = next(p for p in json.load(f)["packages"] if p["name"] == "forge_motion")
    root = urljoin("file:" + pathname2url(config), package["rootUri"].rstrip("/") + "/")
    return os.path.join(url2pathname(urlparse(root).path), "tool")


TOOLS = tools()
sys.path.insert(0, TOOLS)


def body(name):
    return os.path.join(ROOT, "assets", "models", f"body_{name}.glb")


def rig(name):
    return os.path.join(BUILD, f"rig_{name}.npz")


def recipe_path(exercise):
    return os.path.join(RECIPES, f"{exercise}.json")


def recipe_ids():
    return sorted(f[:-5] for f in os.listdir(RECIPES) if f.endswith(".json") and not f.startswith("_"))


def catalogue():
    """Every exercise of the catalogue by id."""
    out = {}
    for name in sorted(os.listdir(CATALOGUE)):
        with open(os.path.join(CATALOGUE, name)) as f:
            out |= {e["id"]: e for e in json.load(f)}
    return out


if __name__ == "__main__":
    print(TOOLS)
