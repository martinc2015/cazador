# Blender CLI: generate a rigged humanoid GLB compatible with Cazador pipeline.
# Usage: blender --background --python tools/generate_rigged_humanoid.py -- --out out.glb --seed 0 --style 0
import bpy, sys, math, random, argparse, os

def parse():
    argv = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument('--out', required=True)
    p.add_argument('--seed', type=int, default=0)
    p.add_argument('--style', type=int, default=0)
    p.add_argument('--sex', choices=['female','male'], default='male')
    p.add_argument('--height', type=float, default=1.72)
    return p.parse_args(argv)

BONES = ["pelvis","spine","head"] + [k+"_"+s for s in "lr" for k in ["thigh","calf","foot","upperarm","lowerarm","hand"]]
PARENTS = [-1,0,1,0,3,4,1,6,7,0,9,10,1,12,13]

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def add_cyl(name, r, depth, loc, rot=(0,0,0), verts=10):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    o=bpy.context.active_object; o.name=name
    return o

def add_sphere(name, r, loc, scale=(1,1,1), seg=12, ring=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, radius=r, location=loc)
    o=bpy.context.active_object; o.name=name; o.scale=scale
    bpy.ops.object.transform_apply(scale=True)
    return o

def join(parts, name):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    o=bpy.context.active_object; o.name=name
    return o

def main():
    args=parse(); random.seed(args.seed)
    h=args.height; male=args.sex=='male'
    shoulder = (0.19 if male else 0.17)
    hipw = (0.14 if male else 0.16)
    clear()
    parts=[]
    # torso
    parts.append(add_cyl('torso', 0.13 if male else 0.11, h*0.28, (0,0,h*0.60), verts=12))
    parts.append(add_sphere('chest', 0.13 if male else 0.12, (0,-0.01,h*0.67), (1.1,0.9,0.8)))
    parts.append(add_sphere('pelvis', hipw, (0,0,h*0.45), (1.0,0.85,0.8)))
    parts.append(add_sphere('belly', 0.11 if male else 0.10, (0,-0.01,h*0.52), (1.0,0.9,0.8)))
    # neck/head
    parts.append(add_cyl('neck', 0.045, h*0.06, (0,0,h*0.77), verts=10))
    parts.append(add_sphere('head', 0.10, (0,-0.01,h*0.87), (0.85,1.0,1.05), seg=14, ring=10))
    parts.append(add_sphere('jaw', 0.07, (0,-0.03,h*0.82), (0.8,0.9,0.5), seg=10, ring=6))
    parts.append(add_sphere('nose', 0.018, (0,-0.10,h*0.86), (0.7,1.2,0.8), seg=8, ring=6))
    for side in (-1,1):
        # arms
        parts.append(add_cyl('uarm',0.045, h*0.18,(side*(shoulder+0.05),0,h*0.62), verts=10))
        parts.append(add_sphere('shoulder',0.055,(side*shoulder,0,h*0.71),(1,1,0.9)))
        parts.append(add_cyl('larm',0.038, h*0.17,(side*(shoulder+0.06),0,h*0.45), verts=10))
        parts.append(add_sphere('elbow',0.04,(side*(shoulder+0.06),0,h*0.53)))
        # hand (simple palm+thumb block)
        parts.append(add_sphere('hand',0.04,(side*(shoulder+0.06),0.01,h*0.33),(0.8,0.5,1.2), seg=10, ring=6))
        # legs
        parts.append(add_cyl('uleg',0.065 if male else 0.07, h*0.24,(side*hipw*0.5,0,h*0.30), verts=10))
        parts.append(add_cyl('lleg',0.05, h*0.24,(side*hipw*0.5,0,h*0.12), verts=10))
        parts.append(add_sphere('knee',0.052,(side*hipw*0.5,0,h*0.42)))
        parts.append(add_sphere('ankle',0.038,(side*hipw*0.5,0,h*0.05)))
        parts.append(add_sphere('foot',0.045,(side*hipw*0.5,-0.04,0.03),(0.8,1.8,0.6), seg=10, ring=6))
    # Diagnostic geometry only: its rig needs a new/retargeted walk palette.
    body=join(parts,'Human_cerca')
    # smooth
    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True); bpy.context.view_layer.objects.active=body
    bpy.ops.object.modifier_add(type='SUBSURF')
    body.modifiers['Subdivision'].levels=1
    bpy.ops.object.modifier_apply(modifier='Subdivision')
    bpy.ops.object.shade_smooth()
    # Armature
    bpy.ops.object.armature_add(enter_editmode=True, location=(0,0,0))
    arm=bpy.context.active_object; arm.name='Armature'
    # remove default bone
    for b in list(arm.data.edit_bones):
        arm.data.edit_bones.remove(b)
    # bone positions (approximate, meters)
    pos = {
        'pelvis':((0,0,h*0.48),(0,0,h*0.56)),
        'spine':((0,0,h*0.56),(0,0,h*0.74)),
        'head':((0,0,h*0.74),(0,0,h*0.92)),
        'thigh_l':((hipw*0.5,0,h*0.46),(hipw*0.5,0,h*0.24)),
        'calf_l':((hipw*0.5,0,h*0.24),(hipw*0.5,0,h*0.05)),
        'foot_l':((hipw*0.5,0,h*0.05),(hipw*0.5,-0.10,0.02)),
        'upperarm_l':((shoulder+0.02,0,h*0.72),(shoulder+0.18,0,h*0.52)),
        'lowerarm_l':((shoulder+0.18,0,h*0.52),(shoulder+0.22,0,h*0.34)),
        'hand_l':((shoulder+0.22,0,h*0.34),(shoulder+0.24,0,h*0.26)),
        'thigh_r':((-hipw*0.5,0,h*0.46),(-hipw*0.5,0,h*0.24)),
        'calf_r':((-hipw*0.5,0,h*0.24),(-hipw*0.5,0,h*0.05)),
        'foot_r':((-hipw*0.5,0,h*0.05),(-hipw*0.5,-0.10,0.02)),
        'upperarm_r':((-(shoulder+0.02),0,h*0.72),(-(shoulder+0.18),0,h*0.52)),
        'lowerarm_r':((-(shoulder+0.18),0,h*0.52),(-(shoulder+0.22),0,h*0.34)),
        'hand_r':((-(shoulder+0.22),0,h*0.34),(-(shoulder+0.24),0,h*0.26)),
    }
    bones={}
    for name in BONES:
        b=arm.data.edit_bones.new(name)
        head,tail=pos[name]
        b.head=head; b.tail=tail
        bones[name]=b
    for i,name in enumerate(BONES):
        p=PARENTS[i]
        if p>=0:
            bones[name].parent=bones[BONES[p]]
    bpy.ops.object.mode_set(mode='OBJECT')
    # parent with automatic weights
    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active=arm
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    # ensure UV
    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True); bpy.context.view_layer.objects.active=body
    if not body.data.uv_layers:
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.uv.smart_project()
        bpy.ops.object.mode_set(mode='OBJECT')
    # Edge-collapse LODs, never triangle dropping (which leaves holes).
    for suffix, ratio in [('medio', 0.17), ('lejos', 0.032)]:
        lod = body.copy()
        lod.data = body.data.copy()
        lod.name = 'Human_' + suffix
        bpy.context.collection.objects.link(lod)
        bpy.context.view_layer.objects.active = lod
        decimate = lod.modifiers.new('LOD', 'DECIMATE')
        decimate.ratio = ratio
        bpy.ops.object.modifier_apply(modifier=decimate.name)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=args.out, export_format='GLB', export_skins=True, export_yup=True)
    print('EXPORTED', args.out)

if __name__=='__main__':
    main()
