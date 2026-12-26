"""Package existing CC0 MakeHuman intermediates, real LODs and blink as one GLB.

No downloads. The default preserves body geometry and rig; an optional refinement
callback is reused by the DLC3 catalog builder without moving rig pivots.
Angle-weighted normals improve shading without adding geometry. Run from root:
python tools/pack_makehuman_glb.py C:/tmp 0 .godot/dlc3-conversion/makehuman_00.glb
"""
import argparse
import copy
import json
import struct
from pathlib import Path

import numpy as np


def pack(folder, style, output, transform=None):
    doc = json.loads((folder / f"{style}.gltf").read_text())
    data = bytearray((folder / doc["buffers"][0]["uri"]).read_bytes())

    def read(index, dtype, width):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        offset = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        return np.frombuffer(data, dtype=dtype, count=acc["count"] * width,
                             offset=offset).reshape(-1, width).copy()

    def add(array, kind, component=5126):
        while len(data) % 4:
            data.append(0)
        raw = array.tobytes()
        view = len(doc["bufferViews"])
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=len(raw)))
        data.extend(raw)
        index = len(doc["accessors"])
        acc = dict(bufferView=view, componentType=component, count=len(array), type=kind)
        if kind == "VEC3":
            acc.update(min=array.min(axis=0).tolist(), max=array.max(axis=0).tolist())
        doc["accessors"].append(acc)
        return index

    primitive = doc["meshes"][0]["primitives"][0]
    attrs = primitive["attributes"]
    positions = read(attrs["POSITION"], "<f4", 3)
    original_normals = read(attrs["NORMAL"], "<f4", 3)
    triangles = read(primitive["indices"], "<u4", 1).reshape(-1, 3)
    parts = read(attrs["TEXCOORD_1"], "<f4", 2)[:, :1]
    source_positions = positions.copy()
    if transform is not None:
        positions = transform(positions, parts[:, 0] * 8).astype("<f4")
        attrs["POSITION"] = add(positions, "VEC3")
    # Smooth UV seams within a fabric, keeping boundaries between parts intact.
    _, groups = np.unique(np.column_stack([positions, parts]), axis=0, return_inverse=True)
    normals = np.zeros((groups.max() + 1, 3), dtype=np.float64)
    p = positions[triangles].astype(np.float64)
    face = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-20)
    for corner in range(3):
        a = p[:, (corner + 1) % 3] - p[:, corner]
        b = p[:, (corner + 2) % 3] - p[:, corner]
        angle = np.arctan2(np.linalg.norm(np.cross(a, b), axis=1), (a * b).sum(axis=1))
        np.add.at(normals, groups[triangles[:, corner]], face * angle[:, None])
    normals = normals[groups]
    lengths = np.linalg.norm(normals, axis=1, keepdims=True)
    normals = np.where(lengths > 1e-12, normals / np.maximum(lengths, 1e-20), original_normals)
    attrs["NORMAL"] = add(normals.astype("<f4"), "VEC3")
    blink = np.fromfile(folder / f"{style}-blink.raw", dtype="<f4").reshape(-1, 3)
    if blink.shape != positions.shape or not np.isfinite(blink).all():
        raise ValueError("Blink stream does not match source vertices")
    if transform is not None:
        blink = (transform(source_positions + blink, parts[:, 0] * 8) - positions).astype("<f4")
    primitive["targets"] = [{"POSITION": add(blink, "VEC3")}]
    doc["meshes"][0]["extras"] = {"targetNames": ["blink"]}
    doc["meshes"][0]["weights"] = [0.0]
    mesh_node = next(n for n in doc["nodes"] if n.get("mesh") == 0)
    mesh_node["name"] = "MakeHuman_cerca"
    for name, budget in [("medio", 5200), ("lejos", 980)]:
        indices = np.fromfile(folder / f"{style}-{budget}.raw", dtype="<u4")
        if len(indices) % 3 or len(indices) == 0 or indices.max() >= len(positions):
            raise ValueError("Invalid simplified indices")
        lod = copy.deepcopy(primitive)
        del lod["targets"]
        lod["indices"] = add(indices, "SCALAR", 5125)
        index = len(doc["meshes"])
        doc["meshes"].append({"primitives": [lod]})
        node = dict(mesh_node, mesh=index, name="MakeHuman_" + name)
        doc["scenes"][0]["nodes"].append(len(doc["nodes"]))
        doc["nodes"].append(node)
    # Material/atlas is supplied by crowd.gd. Avoid duplicate texture payloads.
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            prim.pop("material", None)
    for key in ["materials", "images", "textures"]:
        doc.pop(key, None)
    doc["buffers"] = [{"byteLength": len(data)}]
    doc["asset"]["extras"] = {"source": "MakeHuman CC0; see ARTE_PEATONES.md", "style": style}
    raw_json = json.dumps(doc, separators=(",", ":")).encode()
    raw_json += b" " * (-len(raw_json) % 4)
    data.extend(b"\0" * (-len(data) % 4))
    total = 12 + 8 + len(raw_json) + 8 + len(data)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(struct.pack("<III", 0x46546C67, 2, total)
                       + struct.pack("<II", len(raw_json), 0x4E4F534A) + raw_json
                       + struct.pack("<II", len(data), 0x004E4942) + data)
    print(f"GLB {output}: {len(positions)} vertices, blink + 3 real LODs, unchanged bind pose")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("style", type=int, choices=range(20))
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    pack(args.folder, args.style, args.output)
