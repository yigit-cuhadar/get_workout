"""Reads an exercise's animation recipe, `content/animations/<id>.json`.

  status   draft | review | approved | fix, with the owner's `note` on a fix
  view     [yaw, pitch] in degrees the camera starts from
  poses    name -> pose (fields in pose.py); `extends` names the pose it
           starts from. A standing foot is {"at": [x, y], "floor": height}.
           A hand's thumb is [roll, swing, open?]: open turns it away from
           the palm, to pinch a plate across its thickness.
  keys     [[seconds, pose name], ...]; the last pose equals the first
           (with travel, in the body's frame; values a kit cycles, modulo
           the cycle)
  gear     [{"kit": name, "at"?: [x, y, z], "turn"?: degrees, ...values}]
  travel?  [x, y] metres the body moves over the floor per loop (forward is
           -y), at least LEAST_TRAVEL long. Every foot not given in a bone,
           standing or lifted, is then given in the floor's frame, which
           moves back under the body at an even speed: at t of a loop of T
           seconds, a floor point q is drawn at q - travel * t / T. So a
           standing foot stays put on the floor, and the last key puts
           every foot travel further on than the first. The floor shows `floor_mark` lines across the travel,
           about FLOOR_MARKS apart, moving with it and cut to the disc
           (`floor_marks`); the disc and the shadow stay in the body's
           frame, and so do fixed gear points.
  mistakes [{"line": index into the catalogue's mistakes, "status", "ring":
           [bones], "poses": {name: changed fields, or a new pose}, "keys"?,
           "gear"?: in place of the recipe's for this clip}], or
           {"line", "shown": false, "why"} for one no pose can show

Gear is designed once: a recipe only names kits from `_kits.json` and says
where they stand. A kit is

  status   draft | approved
  values   name -> default, used in the pieces as "$name". At every frame a
           use's values are the kit's, then the use's own, then the pose's
           `values` for the names the kit declares: a pose value blends from
           key to key as the pose does (with its easing and rests), and the
           pieces are filled each frame.
  cycle?   name -> period (360): the loop's last key may end that value a
           whole number of periods from the first (0 -> 360 turns all the
           way round; blending never wraps)
  pieces   {"cyl": [point, point], "r": radius}, {"box": point, "size":
           [x, y, z]} or {"ball": point, "r": radius}, each with a `colour`
  movers   name -> {"follows": point, "axis": [..], "along": [..], "from"?:
           pose name}: how far the point has moved along `axis` since the
           first key, or since that pose (solved once, as at its first key),
           as a shift along `along` (a weight stack rising as the bar comes
           down)

A point is [x, y, z] from the kit's own origin on the floor,
{"grips": [along the bar, forward of it, above it]} between the two hands,
{"hand": "L" or "R", "at": [along the fingers, out of the palm, across the
palm]} from where that hand holds (a dumbbell's handle runs across the palm),
{"foot": "L" or "R", "at": [x, y, z]} from that ankle in the foot's own frame
(the toes point to -y, the sole faces -z),
{"bone": rig bone, "at": [x, y, z]} from that bone's head in its own frame
(the axes above as the body stands at rest, turned with the bone: on
thigh_L, [0, 0, -0.2] is 20 cm down the thigh from the hip),
{"at": [x, y, z], "with": mover}, {"between": [point, point], "t": how far
from the first to the second, past it above 1}, or {"turn": point, "about":
[point a, point b], "by": degrees}: the point turned about the line from a
to b, right-handed (counter-clockwise seen from b looking at a), or
{"aim": [from, to, up], "at": [x, y, z]}: the point at x, y, z in a frame at
`from` whose z points toward `to` and whose x is toward `up`, made square to
z (y is z cross x): a ring that lies along its strap, from the grip toward the
anchor, whatever the hand does.
"""

import json
import math
import os

import numpy as np

from pose import normalized, on_floor, rot_axis, rot_z, unit

HERE = os.path.dirname(os.path.abspath(__file__))
RECIPES = os.path.join(HERE, "..", "..", "content", "animations")
CATALOGUE = os.path.join(HERE, "..", "..", "content", "exercises")
STATUSES = ("draft", "review", "approved", "fix")
PLACING = ("kit", "at", "turn")
FLOOR_MARKS = 0.5  # metres between the floor's marks, about
LEAST_TRAVEL = 0.25  # metres per loop: less, and the marks cannot wrap evenly


def load(exercise):
    """An exercise's recipe, or a fixture's: `<dir>/recipes/<name>.json`."""
    with open(exercise if exercise.endswith(".json") else os.path.join(RECIPES, f"{exercise}.json")) as f:
        return json.load(f)


def kits(path=None):
    with open(path or os.path.join(RECIPES, "_kits.json")) as f:
        return json.load(f)


def kits_for(exercise):
    """The kits a recipe names: a fixture's are in `<dir>/kits.json`."""
    if exercise.endswith(".json"):
        return kits(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(exercise))), "kits.json"))
    return kits()


def catalogue():
    """Every exercise of the catalogue by id."""
    out = {}
    for name in sorted(os.listdir(CATALOGUE)):
        with open(os.path.join(CATALOGUE, name)) as f:
            out |= {e["id"]: e for e in json.load(f)}
    return out


def merged(base, change):
    out = dict(base)
    for key, value in change.items():
        both = isinstance(value, dict) and isinstance(out.get(key), dict)
        out[key] = merged(out[key], value) if both else value
    return out


def poses_of(recipe, mistake=None):
    """Every pose with what it extends folded in. A mistake changes fields of
    the recipe's poses and may add poses of its own."""
    changes = recipe["mistakes"][mistake].get("poses", {}) if mistake is not None else {}
    done = {}

    def pose(name):
        if name not in done:
            own = merged(recipe["poses"].get(name, {}), changes.get(name, {}))
            base = own.pop("extends", None)
            done[name] = merged(pose(base), own) if base else own
        return done[name]

    return {name: pose(name) for name in {**recipe["poses"], **changes}}


def clip(recipe, mistake=None):
    """[(seconds, pose)] of the correct form, or of mistake number `mistake`."""
    poses = poses_of(recipe, mistake)
    return [(t, poses[name]) for t, name in keys_of(recipe, mistake)]


def keys_of(recipe, mistake=None):
    """[[seconds, pose name]] of the correct form, or of mistake `mistake`."""
    return recipe["keys"] if mistake is None else recipe["mistakes"][mistake].get("keys", recipe["keys"])


def filled(value, values):
    if isinstance(value, dict):
        return {k: filled(v, values) for k, v in value.items()}
    if isinstance(value, list):
        return [filled(v, values) for v in value]
    return values[value[1:]] if isinstance(value, str) and value.startswith("$") else value


def use_values(kit, use):
    """A use's values before any pose sets them: the kit's, then the use's."""
    return kit.get("values", {}) | {k: v for k, v in use.items() if k not in PLACING}


def uses_of(recipe, mistake=None):
    """The gear of the correct form, or of mistake number `mistake`."""
    own = recipe["mistakes"][mistake].get("gear") if mistake is not None else None
    return recipe["gear"] if own is None else own


def floor_marks(recipe, time, duration, radius):
    """[(distance ahead of the disc's centre, half length)] of every floor
    mark at `time`, in metres, for a disc of `radius`. The marks lie across
    the travel |travel| / n apart (n = |travel| / FLOOR_MARKS rounded half
    up, at least 1), so they are back where they started after each loop,
    and move back as the floor does; each is cut to the disc's chord where
    it is, 0 long off the disc. The same marks, in the same order, at every
    time."""
    length = float(np.linalg.norm(recipe["travel"]))
    n = max(1, math.floor(length / FLOOR_MARKS + 0.5))
    spacing = length / n
    shift = spacing * ((n * time / duration) % 1)
    count = math.floor(radius / spacing) + 1
    out = []
    for k in range(-count, count + 1):
        distance = k * spacing - shift
        out.append((distance, math.sqrt(max(radius**2 - distance**2, 0.0))))
    return out


def gear_of(recipe, mistake=None, kit_set=None):
    """gear(rig, now, first) -> [(shape, 4x4 matrix, colour)] for the kits a
    clip uses; `now` and `first` are the solved (R, p) of this frame and of
    the first key, and the pose's `values` (a key's, or pose_at's blend)."""
    placed, kit_set = [], kit_set or kits()
    poses, keys = poses_of(recipe, mistake), keys_of(recipe, mistake)
    for use in uses_of(recipe, mistake):
        kit = kit_set[use["kit"]]
        values = use_values(kit, use)
        turn, at = rot_z(use.get("turn", 0)), np.array(use.get("at", (0, 0, 0)), float)
        placed.append((kit, values, turn, at))
    anchors = {}

    def anchor(rig, name):
        """A pose a mover measures from, solved as at its first key."""
        if (id(rig), name) not in anchors:
            pose = normalized(poses[name])
            if "travel" in recipe:
                t = next(t for t, key in keys if key == name)
                pose = on_floor(pose, np.asarray(recipe["travel"], float) * t / keys[-1][0])
            anchors[id(rig), name] = (*rig.solve(pose), pose["values"])
        return anchors[id(rig), name]

    def own(values, given):
        """A use's values for a pose's: a dict, or pose_at's blend."""
        before, after, t = given if isinstance(given, tuple) else (given, given, 0)
        out = dict(values)
        for name in values:
            if name in before or name in after:
                a, b = before.get(name, values[name]), after.get(name, values[name])
                out[name] = a + (b - a) * t
        return out

    def gear(rig, now, first):
        out = []
        for kit, values, turn, at in placed:
            values = own(values, now[2])
            pieces, movers = filled(kit["pieces"], values), filled(kit.get("movers", {}), values)

            def point(spec, solved=now):
                if isinstance(spec, list):
                    return turn @ spec + at
                if "grips" in spec:
                    left, right = rig.grip(*solved[:2], "L"), rig.grip(*solved[:2], "R")
                    along = unit(left - right)
                    up = unit((0, 0, 1) - along[2] * along)
                    return (left + right) / 2 + np.stack([along, np.cross(up, along), up], axis=1) @ spec["grips"]
                if "hand" in spec:
                    return rig.grip(*solved[:2], spec["hand"]) + solved[0][f"hand_{spec['hand']}"] @ rig.rest[spec["hand"]]["hand"] @ spec["at"]
                if "foot" in spec:
                    return solved[1][f"foot_{spec['foot']}"] + solved[0][f"foot_{spec['foot']}"] @ spec["at"]
                if "bone" in spec:
                    return solved[1][spec["bone"]] + solved[0][spec["bone"]] @ spec["at"]
                if "between" in spec:
                    a, b = (point(end, solved) for end in spec["between"])
                    return a + (b - a) * spec["t"]
                if "turn" in spec:
                    a, b = (point(end, solved) for end in spec["about"])
                    return a + rot_axis(b - a, np.radians(spec["by"])) @ (point(spec["turn"], solved) - a)
                if "aim" in spec:
                    a, b, up = (point(end, solved) for end in spec["aim"])
                    z = unit(b - a)
                    x = unit(up - a - ((up - a) @ z) * z)
                    return a + np.stack([x, np.cross(z, x), z], axis=1) @ spec["at"]
                mover = movers[spec["with"]]
                since = anchor(rig, mover["from"]) if "from" in mover else first
                moved = point(mover["follows"]) - point(mover["follows"], since)
                return turn @ (np.array(spec["at"], float) + np.array(mover["along"], float) * (moved @ (turn @ mover["axis"]))) + at

            for piece in pieces:
                m = np.eye(4)
                if "cyl" in piece:
                    a, b = (point(end) for end in piece["cyl"])
                    axis = unit(b - a)
                    side = unit(np.cross(axis, (0, 0, 1) if abs(axis[2]) < 0.9 else (1, 0, 0)))
                    m[:3, 0], m[:3, 1] = side * piece["r"], np.cross(axis, side) * piece["r"]
                    m[:3, 2], m[:3, 3] = b - a, (a + b) / 2
                elif "ball" in piece:
                    m[:3, :3], m[:3, 3] = np.eye(3) * piece["r"], point(piece["ball"])
                else:
                    m[:3, :3], m[:3, 3] = turn @ np.diag(piece["size"]), point(piece["box"])
                kind = next(k for k in ("cyl", "ball", "box") if k in piece)
                out.append((kind, m, piece.get("colour", "gear")))
        return out

    return gear
