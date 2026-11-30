"""Writes the skinned body the app plays, and beside it `<body>.rig.json`,
the joints a solver needs (forge_motion solves every clip on the phone).

  python3 export.py <body.glb> <rig.npz> <skinned body.glb>

The body keeps its geometry and gains JOINTS_0 / WEIGHTS_0 and a skin, in the
body file's space: y up, the body faces +z.
"""

import json
import os
import struct
import sys

import numpy as np

import forge  # noqa: F401  puts forge_motion's tools on the path
from pose import Rig

source, rig_path, body_out = sys.argv[1:4]


def read_glb(path):
    data = open(path, "rb").read()
    length = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20 : 20 + length]), data[28 + length :]


def write_glb(path, gltf, binary):
    binary += b"\0" * (-len(binary) % 4)
    gltf["buffers"] = [{"byteLength": len(binary)}]
    text = json.dumps(gltf, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(binary)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        f.write(struct.pack("<II", len(binary), 0x004E4942) + binary)


def add_accessor(gltf, binary, array, component, kind, **extra):
    binary += b"\0" * (-len(binary) % 4)
    gltf["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": array.nbytes})
    binary += array.tobytes()
    gltf["accessors"].append(
        {"bufferView": len(gltf["bufferViews"]) - 1, "componentType": component, "type": kind, "count": len(array)}
        | extra
    )
    return len(gltf["accessors"]) - 1


def as_bytes(weights):
    """Weights as bytes that still sum to 255."""
    out = np.round(weights * 255).astype(np.int32)
    out[np.arange(len(out)), out.argmax(axis=1)] += 255 - out.sum(axis=1)
    return out.astype(np.uint8)


rig = Rig(rig_path)
gltf, binary = read_glb(source)
# The rig is in metres, z up, facing -y; the file in its own unit, y up, facing +z.
metres = rig.verts[:, 2].max() / max(a["max"][1] for a in gltf["accessors"] if "max" in a)
to_file = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)


heads = np.stack([rig.heads[b] for b in rig.bones]) @ to_file.T / metres


def stored(index, kind, width):
    accessor = gltf["accessors"][index]
    offset = gltf["bufferViews"][accessor["bufferView"]].get("byteOffset", 0) + accessor.get("byteOffset", 0)
    return np.frombuffer(binary, kind, accessor["count"] * width, offset).reshape(-1, width)


def empty():
    return {"asset": {"version": "2.0"}, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": []}


def skin(out, data, joints, inverse_bind=None):
    """Adds the joint nodes and the skin, and puts every node in the scene."""
    first = len(out["nodes"])
    out["nodes"] += joints
    out["skins"] = [{"joints": list(range(first, len(out["nodes"])))}]
    if inverse_bind is not None:
        out["skins"][0]["inverseBindMatrices"] = add_accessor(out, data, inverse_bind, 5126, "MAT4")
    out["scenes"][0]["nodes"] = list(range(len(out["nodes"])))


# The body is written afresh from the source's mesh nodes, so a source that was
# skinned before gives the same file. The rig's vertices are the file's, part by
# part in the same order.
out, data = empty(), bytearray()
part_start = np.concatenate([[0], np.cumsum(np.bincount(np.load(rig_path)["vert_part"]))])
for node in gltf["nodes"]:
    if "mesh" not in node:
        continue
    part = rig.part_names.index(node["name"])
    rows = slice(part_start[part], part_start[part + 1])
    (primitive,) = gltf["meshes"][node["mesh"]]["primitives"]
    positions = stored(primitive["attributes"]["POSITION"], np.float32, 3)
    assert np.abs(positions - rig.verts[rows] @ to_file.T / metres).max() < 1e-5, node["name"]
    attributes = {
        "POSITION": add_accessor(out, data, positions, 5126, "VEC3", min=positions.min(axis=0).tolist(), max=positions.max(axis=0).tolist()),
        "NORMAL": add_accessor(out, data, stored(primitive["attributes"]["NORMAL"], np.float32, 3), 5126, "VEC3"),
        "JOINTS_0": add_accessor(out, data, rig.skin_bones[rows].astype(np.uint8), 5121, "VEC4"),
        "WEIGHTS_0": add_accessor(out, data, as_bytes(rig.skin_weights[rows]), 5121, "VEC4", normalized=True),
    }
    kind = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32}[gltf["accessors"][primitive["indices"]]["componentType"]]
    indices = add_accessor(out, data, stored(primitive["indices"], kind, 1).astype(np.uint16).ravel(), 5123, "SCALAR")
    out["meshes"].append({"primitives": [{"attributes": attributes, "indices": indices}]})
    out["nodes"].append({"name": node["name"], "mesh": len(out["meshes"]) - 1, "skin": 0})
inverse_bind = np.tile(np.eye(4, dtype=np.float32), (len(heads), 1, 1))
inverse_bind[:, 3, :3] = -heads  # column-major: the translation is the last column
skin(out, data, [{"name": b, "translation": h.tolist()} for b, h in zip(rig.bones, heads)], inverse_bind)
write_glb(body_out, out, data)
with open(os.path.splitext(body_out)[0] + ".rig.json", "w") as f:
    json.dump(rig.joints(metres), f, separators=(",", ":"))
print(f"{body_out}: {os.path.getsize(body_out) // 1024} KB, {len(rig.bones)} joints")

