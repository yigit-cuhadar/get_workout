"""Limbs that fold between the keys, which the keys themselves do not show.

  python3 folds.py [exercise id ...]     (default: every recipe)

A key gives a hand or foot a target; between keys the target slides along
the chord, so an arm or leg the keys keep straight folds in the middle. For
each recipe this measures, on both bodies' rigs where preview.sh has built
them, how much further a limb folds between the keys than at any key:

  fold = (least stretch at a key) - (least stretch over every frame)

A limb whose target stays in one place all clip is left out: a hand on the
floor or on a fixed bar folds the arm as the body moves, which is the
exercise, not a fault.

It prints the recipes above the threshold, worst first, and exits 1 if any
is over it. A long swing needs mid keys on the arc about the hip or the
shoulder; `arc.py` writes them.
"""

import os
import sys

import numpy as np

import forge
import recipe  # forge_motion's, put on the path by forge
from pose import Rig, keyed, pose_at

FPS = 15
MOST = 0.05  # a limb may fold this much more between the keys than at one
LIMBS = (("arm", "shoulder", "hand"), ("leg", "hip", "foot"))


def stretches(rig, pose):
    _, p = rig.solve(pose)
    return {
        f"{limb}_{side}": np.linalg.norm(p[f"{end}_{side}"] - p[f"{root}_{side}"]) / sum(rig.rest[side][limb])
        for side in ("L", "R")
        for limb, root, end in LIMBS
    }


def moves(keys, end, side):
    """Whether the hand or foot is asked for in more than one place."""
    spots = set()
    for _, pose in keys:
        spot = pose[f"{end}_{side}"]
        spots.add(tuple(spot.get("at", spot.get("pos"))) + (float(spot.get("floor", 0)),))
    return len(spots) > 1


def worst(rig, spec, mistake):
    """(fold, limb, least at a key, least of all, when) of the clip's worst limb."""
    travel = spec.get("travel")
    keys = keyed(rig, recipe.clip(spec, mistake), travel)
    at_keys = [stretches(rig, pose) for _, pose in keys]
    frames = [(f / FPS, stretches(rig, pose_at(keys, f / FPS, travel))) for f in range(round(keys[-1][0] * FPS) + 1)]
    folds = [(0.0, "none", 1.0, 1.0, 0.0)]
    ends = {f"{limb}_{side}": end for side in ("L", "R") for limb, _, end in LIMBS}
    for limb in at_keys[0]:
        if not moves(keys, ends[limb], limb.rsplit("_", 1)[1]):
            continue
        key = min(s[limb] for s in at_keys)
        when, least = min(((t, s[limb]) for t, s in frames), key=lambda pair: pair[1])
        folds.append((key - least, limb, key, least, when))
    return max(folds)


def main():
    rigs = {body: Rig(forge.rig(body)) for body in forge.BODIES if os.path.exists(forge.rig(body))}
    if not rigs:
        sys.exit("no rig built yet: run tool/animation/preview.sh on any exercise first")
    found = []
    for name in sys.argv[1:] or forge.recipe_ids():
        spec = recipe.load(forge.recipe_path(name))
        clips = [None] + [i for i, m in enumerate(spec["mistakes"]) if m.get("shown", True)]
        for body, rig in rigs.items():
            for mistake in clips:
                fold, limb, key, least, when = worst(rig, spec, mistake)
                if fold > MOST:
                    where = "correct form" if mistake is None else f"mistake {spec['mistakes'][mistake]['line']}"
                    found.append((fold, f"{name} ({body}, {where}): {limb} holds {key:.2f} at the keys but folds to {least:.2f} at {when:.2f}s"))
    for fold, line in sorted(found, reverse=True):
        print(f"{fold:.2f}  {line}")
    print(f"{len(found)} clips fold more than {MOST} between their keys")
    sys.exit(1 if found else 0)


main()
