# Blender CLI pipeline: generates a base humanoid GLB (CC0 output)
# Usage: blender --background --python tools/generate_humanoid.py -- --out out.glb --seed 1
import bpy, sys, math, random, argparse, os

def parse():
    argv = sys.argv
    if '--' in argv:
        argv = argv[argv.index('--')+1:]
    else:
        argv = []
    p = argparse.ArgumentParser()
    p.add_argument('--out', required=True)
    p.add_argument('--seed', type=int, default=0)
    p.add_argument('--height', type=float, default=1.72)
    p.add_argument('--build', type=float, default=0.5)
    return p.parse_args(argv)

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def add_box(name, size, loc, scale=(1,1,1)):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o=bpy.context.active_object
    o.name=name
    o.scale=(size[0]*scale[0], size[1]*scale[1], size[2]*scale[2])
    bpy.ops.object.transform_apply(scale=True)
    return o

def join(parts, name):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    o=bpy.context.active_object
    o.name=name
    return o

def main():
    args=parse()
    random.seed(args.seed)
    clear()
    h=args.height
    build=args.build
    shoulder=0.18+0.06*build
    hip=0.14+0.04*build
    parts=[]
    # torso
    parts.append(add_box('torso',(0.14+0.05*build,0.08+0.03*build,0.26), (0,0,h*0.62)))
    # pelvis
    parts.append(add_box('pelvis',(hip,0.09+0.02*build,0.12),(0,0,h*0.46)))
    # head
    parts.append(add_box('head',(0.09,0.1,0.11),(0,-0.01,h*0.86)))
    # neck
    parts.append(add_box('neck',(0.05,0.05,0.05),(0,0,h*0.76)))
    for side in (-1,1):
        # upper arm
        parts.append(add_box('uarm',(0.045,0.045,0.14),(side*(shoulder+0.05),0,h*0.66)))
        # lower arm
        parts.append(add_box('larm',(0.038,0.038,0.13),(side*(shoulder+0.06),0,h*0.49)))
        # hand
        parts.append(add_box('hand',(0.04,0.025,0.06),(side*(shoulder+0.06),0.01,h*0.36)))
        # upper leg
        parts.append(add_box('uleg',(0.06+0.02*build,0.065,0.20),(side*hip*0.55,0,h*0.30)))
        # lower leg
        parts.append(add_box('lleg',(0.05,0.055,0.20),(side*hip*0.5,0,h*0.12)))
        # foot
        parts.append(add_box('foot',(0.05,0.11,0.04),(side*hip*0.5,0.03,0.02)))
    body=join(parts,'HumanBase')
    bpy.ops.object.select_all(action='DESELECT')
    body.select_set(True)
    bpy.context.view_layer.objects.active=body
    bpy.ops.object.modifier_add(type='SUBSURF')
    body.modifiers['Subdivision'].levels=1
    body.modifiers['Subdivision'].render_levels=2
    bpy.ops.object.modifier_apply(modifier='Subdivision')
    bpy.ops.object.shade_smooth()
    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=args.out, export_format='GLB')
    print('EXPORTED', args.out)

if __name__=='__main__':
    main()
