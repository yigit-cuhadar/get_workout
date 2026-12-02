"""Mid poses that carry a hand or foot round the arc instead of across it.

  python3 arc.py <exercise id> <pose A> <pose B> <limb> <count> <names>
                 [mistake line]

`limb` is "foot" or "hand", `count` how many mid poses to make and `names`
their names, comma separated; with a mistake's line the poses are made from
that mistake's clip. Between two keys a hand or foot slides along the chord,
so a limb the keys keep straight folds in the middle (`folds.py` finds
those). Each mid pose this prints extends pose A, carries every field B
changes, blended, and puts the limb back on the arc about its hip or
shoulder, so the limb holds its length all the way.

It prints JSON: paste the poses after pose A (in the mistake's `poses` for
a mistake) and give each a key between A's and B's, in every clip that runs
from A to B or back.
"""

import json
import sys

import numpy as np

import forge
import recipe  # forge_motion's, put on the path by forge
from pose import Rig, keyed, normalized, pose_at

ROOT = {"foot": "hip", "hand": "shoulder"}


def blend(a, b, t):
    """B's value t of the way from A's, for numbers, vectors and targets."""
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return round(float(a) + (float(b) - float(a)) * t, 4)
    if isinstance(a, list) and isinstance(b, list) and len(a) == len(b):
        return [blend(x, y, t) for x, y in zip(a, b)]
    if isinstance(a, dict) and isinstance(b, dict):
        return {k: (blend(a[k], b[k], t) if k in a else b[k]) for k in b}
    return b


def main():
    name, a_name, b_name, limb, count, names = sys.argv[1:7]
    count, names = int(count), names.split(",")
    line = int(sys.argv[7]) if len(sys.argv) > 7 else None
    if len(names) != count:
        sys.exit(f"{count} mid poses need {count} names")
    rig = Rig(forge.rig("male"))
    spec = recipe.load(forge.recipe_path(name))
    mistake = next((i for i, m in enumerate(spec["mistakes"]) if m["line"] == line), None) if line is not None else None
    if line is not None and mistake is None:
        sys.exit(f"{name} has no mistake on line {line}")
    poses = recipe.poses_of(spec, mistake)

    def written(pose_name, key):
        """A pose's value for a field, falling back to the one it gives both sides."""
        pose = poses[pose_name]
        if key in pose:
            return pose[key]
        both = pose.get(key[:-2]) if key[-2:] in ("_L", "_R") else None
        if both is not None and key.endswith("_R"):
            sys.exit(f"pose {pose_name!r} gives {key[:-2]!r} for both sides; write {key!r} in it first")
        return both

    # The field that moves: the side's own where the recipe writes one.
    field = next(
        (f for f in (f"{limb}_L", f"{limb}_R", limb) if written(b_name, f) != written(a_name, f)),
        limb,
    )
    side = "R" if field.endswith("_R") else "L"
    root = ROOT[limb]
    ends = [rig.solve(normalized(poses[end])) for end in (a_name, b_name)]
    keys = keyed(rig, [(0.0, normalized(poses[a_name])), (1.0, normalized(poses[b_name]))])
    rel = normalized(poses[a_name])[f"{limb}_{side}"].get("rel")
    out = {}
    for mid_name, t in zip(names, [(k + 1) / (count + 1) for k in range(count)]):
        mid = {"extends": a_name}
        for key, value in poses[b_name].items():
            before = written(a_name, key)
            if before == value:
                continue
            mid[key] = blend(before, value, t) if before is not None else value
        R, world = rig.solve(pose_at(keys, t))
        hub = world[f"{root}_{side}"]
        far = sum(
            np.linalg.norm(w[f"{limb}_{side}"] - w[f"{root}_{side}"]) * share for (_, w), share in zip(ends, (1 - t, t))
        )
        here = world[f"{limb}_{side}"]
        point = hub + (here - hub) / np.linalg.norm(here - hub) * far
        if rel is not None:
            point = R[rel].T @ (point - world[rel])
        target = dict(mid.get(field) or written(a_name, field) or {})
        target.pop("at", None)
        target["pos"] = [round(float(v), 4) for v in point]
        mid[field] = target
        out[mid_name] = mid
    print(json.dumps(out, indent=2))


main()
