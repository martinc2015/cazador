"""Refine cached CC0 MakeHuman sources; reuse the GLB packer, converter and IK.
No network, Blender primitive replacements, or changes to other modes' assets.
"""
import argparse
import ast
import json
import subprocess
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation

from pack_makehuman_glb import pack

ROOT = Path(__file__).resolve().parents[1]
FRAMES = 64


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def refine(profile):
    # Preserve body landmarks and limb lengths; all attachments follow head warp.
    second = profile >= 20
    seed = profile * 1.618
    def warp(points, parts):
        p = points.astype(np.float64).copy()
        x, y, z = points.T
        head = smooth(1.46, 1.57, y)
        jaw = head * (1-smooth(1.59, 1.65, y))
        width = (.025 if not second else .085) * np.sin(seed+.8)
        p[:, 0] *= 1 + head*width + jaw*(.018 if not second else .065)*np.cos(seed)
        p[:, 2] += head*(.0015 if not second else .006)*np.cos(seed+1.2)
        # Cheek/nose form stays subtle and affects the whole attached face.
        front = smooth(.045,.095,z)
        cheeks = np.exp(-((np.abs(x)-.043)/.024)**2-((y-1.612)/.031)**2)
        p[:, 2] += .0018*cheeks*front
        nose = np.exp(-(x/.018)**2-((y-1.625)/.023)**2)*front
        p[:, 2] += nose*(.001 + (.0035*np.sin(seed) if second else .0008*np.sin(seed)))
        trunk = smooth(.70,.94,y)*(1-smooth(1.06,1.24,y))
        shoulder = smooth(1.18,1.36,y)*(1-smooth(1.43,1.52,y))
        p[:, 0] *= 1 + trunk*(.012 if not second else .045)*np.cos(seed+.7) + shoulder*(.014 if not second else .05)*np.sin(seed)
        # Hand silhouette/palm volume without changing wrist or fingertip lengths.
        hand = smooth(.19,.235,np.abs(x))*smooth(.55,.70,y)*(1-smooth(.89,1.02,y))*(parts==0)
        p[:, 2] += hand*.0015*np.sin(seed+.5)
        p[:, 0] += np.sign(x)*hand*.002*(1+(.5*np.sin(seed) if second else 0))
        # Rooted hair volume and loose tips; original topology/UV remain intact.
        hair = (parts==3)*smooth(1.53,1.69,y)
        volume = .015 + (.065*(.5+.5*np.cos(seed)) if second else .008)
        p[:, 0] *= 1+hair*volume
        p[:, 2] += (z-.025)*hair*volume
        tips = (parts==3)*(1-smooth(1.42,1.60,y))
        p[:, 0] += tips*(.0025 if not second else .009)*np.sin(y*22+seed)
        # Sub-millimetre garment folds; neckline/waist landmarks do not move.
        cloth = (parts==1)*smooth(.02,.15,np.abs(x))*(1-smooth(1.41,1.50,y))
        p[:, 2] += cloth*.0007*np.sin(y*75+x*29+seed)*np.sign(z-.03)
        return p
    return warp


def source_arrays(folder, base):
    doc = json.loads((folder/f"{base}.gltf").read_text())
    data = (folder/doc["buffers"][0]["uri"]).read_bytes()
    def read(index, dtype, width):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        return np.frombuffer(data,dtype=dtype,count=acc["count"]*width,
                             offset=view.get("byteOffset",0)+acc.get("byteOffset",0)).reshape(-1,width).copy()
    attrs = doc["meshes"][0]["primitives"][0]["attributes"]
    skin = doc["skins"][0]
    inverse = read(skin["inverseBindMatrices"],"<f4",16).reshape(-1,4,4)
    pivots = -inverse[:,3,:3]
    return (pivots,read(attrs["POSITION"],"<f4",3),read(attrs["TEXCOORD_1"],"<f4",2)[:,0]*8,
            read(attrs["JOINTS_0"],"<u2",4),read(attrs["WEIGHTS_0"],"<f4",4))


def gait_functions():
    # Compile only the existing pure IK functions. Importing humans.py would
    # initialise atlas/source generation, which this continuation does not need.
    text = (ROOT/"scripts/humans.py").read_text(encoding="utf-8-sig")
    tree = ast.parse(text)
    selected = []
    for node in tree.body:
        if isinstance(node,ast.FunctionDef) and node.name in ("leg_pose","walk","ground_walk"):
            source = ast.get_source_segment(text,node)
            if node.name == "walk":
                source = source.replace("range(32)","range(64)").replace("step / 32.0","step / 64.0")
                source = source.replace("lean = 5.0", "energy *= gait_energy\n    lean = 5.0")
            selected.extend(ast.parse(source).body)
    namespace = dict(np=np,Rotation=Rotation,parents=[-1,0,1,0,3,4,1,6,7,0,9,10,1,12,13],gait_energy=1.)
    exec(compile(ast.Module(body=selected,type_ignores=[]),"existing_makehuman_ik","exec"),namespace)
    return namespace


def build(folder, output, count, dependencies):
    output.mkdir(parents=True,exist_ok=True)
    gait = gait_functions()
    palettes, profiles = [], []
    for profile in range(count):
        base = profile % 20
        glb = output/f"{profile}.glb"
        warp = refine(profile)
        pack(folder,base,glb,transform=warp)
        subprocess.run(["node",str(ROOT/"tools/refine_dlc3_lods.mjs"),str(glb),str(dependencies)],check=True)
        pivots, pos, parts, joints, weights = source_arrays(folder,base)
        gait["gait_energy"] = .93 + .10*np.sin(profile*1.17)
        frames = gait["walk"](pivots,base)
        # A little more shoulder clearance prevents hands crossing the trousers.
        for frame, palette in enumerate(frames):
            phase = frame/FRAMES*2*np.pi
            for arm, side in [(6,1),(12,-1)]:
                pivot = palette[arm,:,:3]@pivots[arm]+palette[arm,:,3]
                rot = Rotation.from_euler("z",side*(3.8+.5*np.sin(phase)),degrees=True).as_matrix()
                for bone in range(arm,arm+3):
                    palette[bone,:,:3] = rot@palette[bone,:,:3]
                    palette[bone,:,3] = pivot+rot@(palette[bone,:,3]-pivot)
        shoe = parts==2
        shoes = np.column_stack([warp(pos,parts)[shoe],np.zeros((shoe.sum(),5)),joints[shoe],weights[shoe]])
        frames = gait["ground_walk"](frames,shoes)
        palettes.append(frames)
        profiles.append(dict(source=base,age_offset=0 if profile<20 else 3+profile%7,
                             silhouette="original_refined" if profile<20 else "alternate",
                             gait_energy=round(gait["gait_energy"],4)))
        print(f"CATALOG [{profile+1}/{count}] GLB + real LOD + {FRAMES} IK samples",flush=True)
    np.stack(palettes).astype("<f4").tofile(output/"walk.raw")
    (output/"catalog.json").write_text(json.dumps(dict(frames=FRAMES,profiles=profiles),indent=2),encoding="utf8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("output",type=Path)
    parser.add_argument("--count",type=int,choices=[20,40],default=20)
    parser.add_argument("--dependencies",type=Path,default=Path("C:/tmp"))
    args = parser.parse_args()
    build(args.source,args.output,args.count,args.dependencies)
