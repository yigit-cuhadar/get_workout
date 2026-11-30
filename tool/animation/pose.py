"""Poses the rig from a few targets and skins the body.

Axes: z up, the body faces -y, its left is +x. Lengths in metres, angles in
degrees. A pose is a dict:

  pelvis      position of the pelvis joint
  pelvis_rot  (pitch, yaw, roll); pitch leans forward, yaw turns left
  lumbar, chest, neck, head   (pitch, yaw, roll) against the parent
  clavicle    (elevation, protraction) of both shoulders
  hand        {pos, fingers, palm, curl, hold?, thumb?}: the grip point, the
              directions the fingers and the palm face, and how far the
              fingers close; hold moves the grip point (see GRIP); thumb is
              [roll, swing, open?] in degrees, turning the thumb about its
              base: roll about the fingers' direction, toward the palm
              (default 1.2 x curl), then swing about the palm's normal,
              toward the little finger so the thumb opposes the fingers
              (default 0), then open about the axis across the palm, away
              from the palm (default 0), so the thumb stands clear in front
              of it. A pinch on a plate 3.5 cm thick: curl 20, thumb
              [0, 30, 90]: the fingers on the near face, the thumb on the
              far one
  elbow       where the elbow points
  foot        {pos, yaw, pitch, roll}: the ankle, the toe-out, the toes-down
              angle and how far the sole turns inward; a standing foot gives
              {at: (x, y), floor} in place of pos, and its pitch lifts the heel
              with the ball of the foot staying put. A standing foot may turn
              on the spot from one key to the next (a pivot); to stand
              somewhere else it is lifted in a key between (a step)
  knee        where the knee points (default: over the toes)
  values      {name: number} for the kits' values (see recipe.py)

`hand`, `elbow`, `foot`, `knee` and `clavicle` describe the left side and are
mirrored to the right; `hand_R` and the like override one side. A hand or
foot with `rel` names the bone its position, its directions and its elbow or
knee are given in.

Gear held by a hand is placed from its grip point in recipe.py, where a
point may also be aimed from one point toward another (`aim`).

A recipe with `travel` gives every foot that is not in a bone in the
floor's frame, which moves back under the body: see `on_floor`.
"""

import json

import numpy as np

SIDES = (("L", 1.0), ("R", -1.0))
# How far the grip point sits from the wrist: along the fingers, into the palm.
# A hand's `hold` replaces it, for a bar that rests on the fingers.
GRIP = (0.064, 0.036)


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def rot_x(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_y(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_z(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def euler(angles):
    pitch, yaw, roll = angles
    return rot_z(yaw) @ rot_x(pitch) @ rot_y(roll)


def rot_axis(axis, rad):
    x, y, z = unit(axis)
    k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    return np.eye(3) + np.sin(rad) * k + (1 - np.cos(rad)) * (k @ k)


def halfway(a, b):
    """The rotation half way from a to b."""
    turn = a.T @ b
    angle = np.arccos(np.clip((np.trace(turn) - 1) / 2, -1, 1))
    if angle < 1e-6:
        return a
    axis = np.array([turn[2, 1] - turn[1, 2], turn[0, 2] - turn[2, 0], turn[1, 0] - turn[0, 1]])
    if np.linalg.norm(axis) < 1e-6:
        # Half a turn: the axis is the largest column of turn + 1.
        columns = (turn + np.eye(3)).T
        axis = columns[np.argmax(np.linalg.norm(columns, axis=1))]
    return a @ rot_axis(axis, angle / 2)


def frame(axis, normal):
    """Orthonormal frame along `axis` whose third column is nearest `normal`."""
    a = unit(axis)
    n = unit(normal - (normal @ a) * a)
    return np.stack([a, np.cross(n, a), n], axis=1)


def twist_about(rotation, axis, reference):
    """Angle by which `rotation` turns `reference` around `axis`."""
    a = unit(axis)
    before = reference - (reference @ a) * a
    after = rotation @ reference
    after = after - (after @ a) * a
    return np.arctan2(np.cross(before, after) @ a, before @ after)


def solve_limb(root, target, upper, lower, pole):
    """Two-bone IK: the middle joint, the reached end and the bend normal."""
    to_target = target - root
    distance = np.linalg.norm(to_target)
    reach = np.clip(distance, abs(upper - lower) + 1e-4, (upper + lower) * 0.999)
    a = to_target / distance
    side = unit(pole - (pole @ a) * a)
    cos = (upper**2 + reach**2 - lower**2) / (2 * upper * reach)
    mid = root + upper * (cos * a + np.sqrt(1 - cos**2) * side)
    return mid, root + reach * a, np.cross(a, side)


def mirrored(value):
    if isinstance(value, dict):
        return {k: v * (-1, 1) if k == "at" else v if k == "thumb" else mirrored(v) for k, v in value.items()}
    if isinstance(value, np.ndarray) and value.shape == (3,):
        return value * (-1, 1, 1)
    return value


def lerp(a, b, t):
    if isinstance(a, dict):
        return {k: lerp(a[k], b[k], t) for k in a}
    if isinstance(a, str) or a is None:
        return a
    return a + (b - a) * t


def normalized(pose):
    """Arrays everywhere and both sides spelled out, so poses interpolate."""
    def arrays(value):
        if isinstance(value, dict):
            return {k: arrays(v) for k, v in value.items()}
        if isinstance(value, str) or value is None:
            return value
        return np.asarray(value, float)

    pose = arrays(pose)
    out = {
        "pelvis": pose["pelvis"],
        "pelvis_rot": pose.get("pelvis_rot", np.zeros(3)),
        "values": pose.get("values", {}),
    }
    for joint in ("lumbar", "chest", "neck", "head"):
        angles = pose.get(joint, np.zeros(3))
        out[joint] = angles if angles.ndim else np.array([angles, 0.0, 0.0])
    for side, _ in SIDES:
        for key, default in (
            ("clavicle", np.zeros(2)),
            ("hand", None),
            ("elbow", np.array([0.3, 1.0, -0.3])),
            ("foot", None),
            ("knee", None),
        ):
            value = pose.get(f"{key}_{side}")
            if value is None:
                value = pose.get(key, default)
                if side == "R" and key != "clavicle":
                    value = mirrored(value)
            out[f"{key}_{side}"] = value
        foot = out[f"foot_{side}"]
        out[f"foot_{side}"] = {"yaw": np.float64(10), "pitch": np.float64(0), "roll": np.float64(0), "floor": np.float64(0), "rel": None} | foot
        out[f"hand_{side}"] = hand = {"curl": np.float64(0), "rel": None, "hold": np.array(GRIP), "thumb": None} | out[f"hand_{side}"]
        if hand["thumb"] is not None and len(hand["thumb"]) == 2:
            hand["thumb"] = np.append(hand["thumb"], 0.0)
    return out


class Rig:
    def __init__(self, path):
        """From rig.py's .npz, or from a joints-only .json (see `joints`),
        which can be solved but not skinned."""
        if path.endswith(".json"):
            with open(path) as f:
                data = json.load(f)
            data = {k: np.array(v) for k, v in data.items() if k != "metres"}
        else:
            data = np.load(path)
            self.verts = data["verts"].astype(float)
            self.tris = data["tris"]
            self.tri_part = data["tri_part"]
            self.part_names = [str(n) for n in data["part_names"]]
            self.skin_bones = data["skin_bones"]
            self.skin_weights = data["skin_weights"].astype(float)
        self.bones = [str(n) for n in data["bone_names"]]
        self.index = {name: i for i, name in enumerate(self.bones)}
        self.heads = dict(zip(self.bones, data["bone_heads"].astype(float)))
        self.tails = dict(zip(self.bones, data["bone_tails"].astype(float)))
        palms = dict(zip("LR", data["palms"].astype(float)))
        self.ankle = self.heads["foot_L"][2]
        self.rest = {}
        for side, sign in SIDES:
            shoulder, elbow = self.heads[f"upper_arm_{side}"], self.heads[f"forearm_{side}"]
            wrist, fingers = self.heads[f"hand_{side}"], self.tails[f"fingertips_{side}"]
            hip, knee, ankle = (self.heads[f"{b}_{side}"] for b in ("thigh", "shin", "foot"))
            arm_normal = np.cross(unit(wrist - shoulder), (0, 1, 0))
            leg_normal = np.cross(unit(ankle - hip), (0, -1, 0))
            self.rest[side] = {
                "upper_arm": frame(elbow - shoulder, arm_normal),
                "forearm": frame(wrist - elbow, arm_normal),
                "hand": frame(fingers - wrist, np.cross(fingers - wrist, palms[side])),
                "thigh": frame(knee - hip, leg_normal),
                "shin": frame(ankle - knee, leg_normal),
                "arm": (np.linalg.norm(elbow - shoulder), np.linalg.norm(wrist - elbow)),
                "leg": (np.linalg.norm(knee - hip), np.linalg.norm(ankle - knee)),
            }

    def joints(self, metres):
        """What a solver needs of the rig, as JSON: the bones with their heads
        and tails, the palms' directions, and metres per unit of the body file."""
        return {
            "bone_names": self.bones,
            "bone_heads": [self.heads[b].round(5).tolist() for b in self.bones],
            "bone_tails": [self.tails[b].round(5).tolist() for b in self.bones],
            "palms": [self.rest[side]["hand"][:, 1].round(5).tolist() for side, _ in SIDES],
            "metres": metres,
        }

    def solve(self, pose):
        """World rotation and position of every bone for a normalized pose.

        `missed` then holds how far each hand and foot ended from its target,
        and `targets` where each foot was asked to be.
        """
        h = self.heads
        R, p = {}, {}
        self.missed, self.reach, self.targets = {}, {}, {}

        def place(bone, parent, rotation):
            R[bone] = rotation
            p[bone] = p[parent] + R[parent] @ (h[bone] - h[parent])

        R["pelvis"], p["pelvis"] = euler(pose["pelvis_rot"]), pose["pelvis"]
        for bone, parent in (("lumbar", "pelvis"), ("chest", "lumbar"), ("neck", "chest"), ("head", "neck")):
            place(bone, parent, R[parent] @ euler(pose[bone]))

        def world(spec, key):
            value = spec[key]
            if spec["rel"] is None:
                return value
            rel = spec["rel"]
            return R[rel] @ value + (p[rel] if key == "pos" else 0)

        for side, sign in SIDES:
            rest = self.rest[side]
            elevation, protraction = pose[f"clavicle_{side}"]
            place(f"clavicle_{side}", "chest", R["chest"] @ rot_z(-sign * protraction) @ rot_y(-sign * elevation))

            hand = pose[f"hand_{side}"]
            fingers, palm = unit(world(hand, "fingers")), world(hand, "palm")
            hand_frame = frame(fingers, np.cross(fingers, palm))
            R[f"hand_{side}"] = hand_frame @ rest["hand"].T
            curl = rot_axis(hand_frame[:, 2], np.radians(hand["curl"]))
            R[f"fingers_{side}"] = curl @ R[f"hand_{side}"]
            R[f"fingertips_{side}"] = curl @ curl @ R[f"hand_{side}"]
            p[f"hold_{side}"] = np.array([*hand["hold"], 0.0])
            grip = hand_frame @ p[f"hold_{side}"]
            shoulder = p[f"clavicle_{side}"] + R[f"clavicle_{side}"] @ (h[f"upper_arm_{side}"] - h[f"clavicle_{side}"])
            elbow_pole = pose[f"elbow_{side}"]
            if hand["rel"] is not None:
                elbow_pole = R[hand["rel"]] @ elbow_pole
            target = world(hand, "pos") - grip
            if hand.get("reach") is not None:
                target = shoulder + unit(target - shoulder) * hand["reach"]
            self.reach[side] = np.linalg.norm(target - shoulder)
            elbow, wrist, normal = solve_limb(shoulder, target, *rest["arm"], elbow_pole)
            self.missed[f"hand_{side}"] = np.linalg.norm(target - wrist)
            R[f"upper_arm_{side}"] = frame(elbow - shoulder, normal) @ rest["upper_arm"].T
            swing = frame(wrist - elbow, normal) @ rest["forearm"].T
            twist = twist_about(R[f"hand_{side}"] @ swing.T, wrist - elbow, swing @ rest["forearm"][:, 1])
            R[f"forearm_{side}"] = rot_axis(wrist - elbow, twist / 3) @ swing
            R[f"wrist_{side}"] = rot_axis(wrist - elbow, twist * 2 / 3) @ swing
            p[f"upper_arm_{side}"], p[f"forearm_{side}"] = shoulder, elbow
            p[f"wrist_{side}"], p[f"hand_{side}"] = (elbow + wrist) / 2, wrist
            # The thumb closes round the fingers' direction, toward the palm,
            # swings about the palm's normal to oppose the fingers and opens
            # about the axis across the palm, away from it.
            if hand["thumb"] is None:
                R[f"thumb_{side}"] = rot_axis(fingers, sign * np.radians(hand["curl"]) * 1.2) @ R[f"hand_{side}"]
            else:
                roll, swing, opened = hand["thumb"]
                R[f"thumb_{side}"] = rot_axis(fingers, sign * np.radians(roll)) @ R[f"hand_{side}"]
                R[f"thumb_{side}"] = rot_axis(hand_frame[:, 1], -sign * np.radians(swing)) @ R[f"thumb_{side}"]
                if opened:
                    R[f"thumb_{side}"] = rot_axis(hand_frame[:, 2], np.radians(opened)) @ R[f"thumb_{side}"]
            for bone, parent in (("fingers", "hand"), ("fingertips", "fingers"), ("thumb", "hand")):
                p[f"{bone}_{side}"] = p[f"{parent}_{side}"] + R[f"{parent}_{side}"] @ (h[f"{bone}_{side}"] - h[f"{parent}_{side}"])

            foot = pose[f"foot_{side}"]
            R[f"foot_{side}"] = rot_z(sign * (foot["yaw"] - 10)) @ rot_x(foot["pitch"]) @ rot_y(sign * foot["roll"])
            if foot["rel"] is not None:
                R[f"foot_{side}"] = R[foot["rel"]] @ R[f"foot_{side}"]
            knee_pole = pose[f"knee_{side}"]
            if knee_pole is None:
                knee_pole = R[f"foot_{side}"] @ rot_z(sign * 10) @ (0, -1, 0)
            elif foot["rel"] is not None:
                knee_pole = R[foot["rel"]] @ knee_pole
            hip = p["pelvis"] + R["pelvis"] @ (h[f"thigh_{side}"] - h["pelvis"])
            if "at" in foot:
                flat = rot_z(sign * (foot["yaw"] - 10))
                ball = self.tails[f"foot_{side}"] - h[f"foot_{side}"]
                target = np.array([*foot["at"], foot["floor"] + self.ankle]) + flat @ ball - R[f"foot_{side}"] @ ball
            else:
                target = world(foot, "pos")
            knee, ankle, normal = solve_limb(hip, target, *rest["leg"], knee_pole)
            self.missed[f"foot_{side}"] = np.linalg.norm(target - ankle)
            self.targets[f"foot_{side}"] = target
            R[f"thigh_{side}"] = frame(knee - hip, normal) @ rest["thigh"].T
            R[f"shin_{side}"] = frame(ankle - knee, normal) @ rest["shin"].T
            p[f"thigh_{side}"], p[f"shin_{side}"], p[f"foot_{side}"] = hip, knee, ankle

            for helper, above, below in (
                ("shoulder", f"clavicle_{side}", "upper_arm"),
                ("elbow", f"upper_arm_{side}", "forearm"),
                ("hip", "pelvis", "thigh"),
                ("knee", f"thigh_{side}", "shin"),
            ):
                R[f"{helper}_{side}"] = halfway(R[above], R[f"{below}_{side}"])
                p[f"{helper}_{side}"] = p[f"{below}_{side}"]
        return R, p

    def grip(self, R, p, side):
        """Where the hand holds: the point the pose's `hand.pos` asked for."""
        return p[f"hand_{side}"] + R[f"hand_{side}"] @ self.rest[side]["hand"] @ p[f"hold_{side}"]

    def skin(self, R, p):
        rotations = np.stack([R[b] for b in self.bones])
        offsets = np.stack([p[b] - R[b] @ self.heads[b] for b in self.bones])
        out = np.zeros_like(self.verts)
        for k in range(self.skin_bones.shape[1]):
            bone = self.skin_bones[:, k]
            moved = np.einsum("nij,nj->ni", rotations[bone], self.verts) + offsets[bone]
            out += self.skin_weights[:, k, None] * moved
        return out


def ease(t):
    return t * t * (3 - 2 * t)


def pose_at(keys, time, travel=None):
    """The pose at `time` seconds from [(time, normalized pose), ...], moved
    `travel` metres per loop over the floor (see `on_floor`).

    The motion eases in and out only where it rests: at the first and last
    key, at a key that holds (the same pose as its neighbour) and where it
    turns back (the poses before and after are the same). It passes through
    every other key at speed, so a mid pose shapes the path without a stop.
    The same pose is the same object; `keyed` makes the keys.

    The pose's `values` come out as (values of the key before, of the key
    after, how far between): each kit fills in its own before blending.
    """
    last, clock = len(keys) - 1, time

    def rests(k):
        if k in (0, last):
            return True
        before, here, after = keys[k - 1][1], keys[k][1], keys[k + 1][1]
        return here is before or here is after or before is after

    k = 0
    while k < last - 1 and time > keys[k + 1][0]:
        k += 1
    a, b = k, k + 1
    while not rests(a):
        a -= 1
    while not rests(b):
        b += 1
    t0, t1 = keys[a][0], keys[b][0]
    time = t0 + (t1 - t0) * ease(min(max((time - t0) / (t1 - t0), 0.0), 1.0))
    k = a
    while k < b - 1 and time > keys[k + 1][0]:
        k += 1
    (t0, a), (t1, b) = keys[k], keys[k + 1]
    for side, _ in SIDES:
        # A foot that stands in one key and is lifted, or stands elsewhere, in
        # the next travels as a lifted foot from where its ankle was.
        foot = f"foot_{side}"
        here, there = a[foot], b[foot]
        if ("at" in here) != ("at" in there) or ("at" in here and not np.array_equal(here["at"], there["at"])):
            if here["rel"] is not None or there["rel"] is not None:
                raise ValueError(f"{foot} cannot step to or from a foot given in a bone")
            a, b = ({**pose, foot: lifted(pose[foot])} for pose in (a, b))
    for side, _ in SIDES:
        # A thumb given in one key only turns from the other's default.
        hand = f"hand_{side}"
        if (a[hand]["thumb"] is None) != (b[hand]["thumb"] is None):
            a, b = ({**pose, hand: {**pose[hand], "thumb": thumb(pose[hand])}} for pose in (a, b))
    between = (time - t0) / (t1 - t0)
    pose = lerp({k: v for k, v in a.items() if k != "values"}, b, between)
    pose["values"] = (a["values"], b["values"], between)
    for side, _ in SIDES:
        # A hand that stays where it is (on the floor, on a fixed bar) keeps
        # its place; one that moves keeps the arm's stretch between the keys,
        # so a straight arm swings as a straight arm instead of along a chord.
        if np.array_equal(a[f"hand_{side}"]["pos"], b[f"hand_{side}"]["pos"]):
            pose[f"hand_{side}"]["reach"] = None
    return on_floor(pose, np.asarray(travel, float) * clock / keys[-1][0]) if travel else pose


def thumb(hand):
    """A hand's [roll, swing, open], its default when the pose gives none."""
    return np.array([hand["curl"] * 1.2, 0.0, 0.0]) if hand["thumb"] is None else hand["thumb"]


def on_floor(pose, moved):
    """A pose of a recipe with travel, `moved` [x, y] metres into its loop:
    the floor has moved back under the body by that much, so every foot not
    given in a bone, standing or lifted, is drawn that much further back."""
    pose = dict(pose)
    for side, _ in SIDES:
        foot = pose[f"foot_{side}"]
        if "at" in foot:
            pose[f"foot_{side}"] = foot | {"at": foot["at"] - moved}
        elif foot["rel"] is None:
            pose[f"foot_{side}"] = foot | {"pos": foot["pos"] - (*moved, 0)}
    return pose


def lifted(foot):
    """A foot as a lifted one at the ankle its key was solved to."""
    return {k: v for k, v in foot.items() if k != "at"} | {"pos": foot["ankle"]}


def keyed(rig, clip, travel=None):
    """[(time, normalized pose)] of a clip for `pose_at`: the same pose is one
    object, and every pose knows how far each arm is stretched in it and
    where each ankle is. A pose is solved at its first key, with the floor
    moved under it by then (see `on_floor`), and its ankles are kept in the
    floor's frame, the frame its feet are given in."""
    poses = {}
    for t, raw in clip:
        if id(raw) not in poses:
            poses[id(raw)] = pose = normalized(raw)
            moved = np.asarray(travel or (0, 0), float) * t / clip[-1][0]
            _, p = rig.solve(on_floor(pose, moved))
            for side, _ in SIDES:
                pose[f"hand_{side}"]["reach"] = np.float64(rig.reach[side])
                pose[f"foot_{side}"]["ankle"] = p[f"foot_{side}"] + (*moved, 0)
    return [(t, poses[id(raw)]) for t, raw in clip]
