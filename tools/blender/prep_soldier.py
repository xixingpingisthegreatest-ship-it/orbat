"""ORBAT — soldier asset prep (run in Blender, headless).

Merges a Mixamo-rigged soldier model with Mixamo FBX clips into one animated
GLB that the Godot sprite baker consumes:

    Blender --background --python tools/blender/prep_soldier.py -- [options]

Inputs (defaults point at the RTS_Game library):
  --model   rigged soldier GLB        (default russian_soldier.glb)
  --anims   folder of Mixamo FBX      (default Animations(Unfinished))
  --out     output GLB                (default assets/units/soldier/soldier.glb)

Output clips: idle, walk (procedural), fire, hit, death, reload.

Retargeting rule: FBX bones are named `mixamorig:Hips` while the imported GLB
bones carry numeric suffixes (`mixamorig:Hips_01`), so curves are remapped by
stripping the trailing `_NN` suffix.
"""
import bpy
import sys
import os
import re
import math
import argparse
from mathutils import Vector, Quaternion

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DEFAULT_MODEL = "/Users/182946/Downloads/RTS_Game/russian_soldier.glb"
DEFAULT_ANIMS = "/Users/182946/Downloads/RTS_Game/Animations(Unfinished)"
DEFAULT_OUT = os.path.join(REPO, "assets", "units", "soldier", "soldier.glb")

FPS = 30
WALK_FRAMES = 30  # one full cycle


def norm_bone(name: str) -> str:
    return re.sub(r"_\d+$", "", name)


def action_fcurves(action):
    """Blender 4.4+ slotted actions keep fcurves in channelbags."""
    try:
        fcs = list(action.fcurves)
        if fcs:
            return fcs
    except Exception:
        pass
    fcs = []
    for layer in action.layers:
        for strip in layer.strips:
            for cb in strip.channelbags:
                fcs.extend(list(cb.fcurves))
    return fcs


def import_fbx_clip(fbx_path, clip_name, bone_map, keep_frames=None):
    """Import a Mixamo FBX, remap its curves onto the soldier bones, rename."""
    before = set(bpy.data.objects)
    before_actions = set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=fbx_path)
    new_arms = [o for o in bpy.data.objects if o.type == "ARMATURE" and o not in before]
    if not new_arms:
        raise RuntimeError("no armature in " + fbx_path)
    fbx_arm = new_arms[0]
    act = fbx_arm.animation_data.action
    mapped = 0
    for fc in action_fcurves(act):
        m = re.match(r'pose\.bones\["([^"]+)"\]\.(\w+)$', fc.data_path)
        if not m:
            continue
        dst = bone_map.get(norm_bone(m.group(1)))
        if dst is None:
            continue
        fc.data_path = 'pose.bones["%s"].%s' % (dst, m.group(2))
        mapped += 1
        if keep_frames is not None:
            lo, hi = keep_frames
            pts = fc.keyframe_points
            for idx in range(len(pts) - 1, -1, -1):
                x = pts[idx].co.x
                if x < lo - 0.01 or x > hi + 0.01:
                    pts.remove(pts[idx])
            for idx in range(len(pts)):
                kp = pts[idx]
                kp.co.x -= lo
                kp.handle_left.x -= lo
                kp.handle_right.x -= lo
            fc.update()
    act.name = clip_name
    act.use_fake_user = True
    for o in new_arms:
        bpy.data.objects.remove(o, do_unlink=True)
    for leftover in set(bpy.data.actions) - before_actions:
        if leftover != act:
            left_objs = [o for o in bpy.data.objects if o.animation_data and o.animation_data.action == leftover]
            if not left_objs:
                bpy.data.actions.remove(leftover)
    print("  clip %-6s <- %-26s mapped %d curves" % (clip_name, os.path.basename(fbx_path), mapped))
    return act


def local_quat_for_armature_rotation(bone, axis, angle, pre=None):
    """Bone-local quaternion that applies an armature-space rotation about `axis`.

    `pre` optionally composes a second armature-space rotation first:
    R_total = Rot(axis, angle) @ pre.
    """
    rest_q = bone.matrix_local.to_quaternion()
    rot = Quaternion(axis, angle)
    if pre is not None:
        rot = rot @ pre
    return rest_q.inverted() @ rot @ rest_q


def build_walk_action(arm, bone_map):
    """Procedural walk cycle generated on the Mixamo rig.

    Armature space after glTF import: +X = character left, +Y = up, +Z = forward.
    Rest pose is a T-pose. We drop the arms to the sides, bend the elbows, and
    swing thighs / knees / arms with a sine cycle, plus a small hip bob.
    """
    bd = arm.data.bones
    left_hip = bd[bone_map["mixamorig:LeftUpLeg"]].head_local
    right_hip = bd[bone_map["mixamorig:RightUpLeg"]].head_local
    side = (left_hip - right_hip).normalized()          # points to character left
    up = (bd[bone_map["mixamorig:Head"]].head_local - bd[bone_map["mixamorig:Hips"]].head_local).normalized()
    fwd = side.cross(up).normalized()
    # Sanity check against the foot direction (toes point forward): flip if needed.
    foot_dir = (bd[bone_map["mixamorig:LeftToeBase"]].head_local - bd[bone_map["mixamorig:LeftFoot"]].head_local)
    if foot_dir.dot(fwd) < 0.0:
        fwd = -fwd
    # Rest arm direction (T-pose): from shoulder toward hand.
    armL_dir = (bd[bone_map["mixamorig:LeftHand"]].head_local - bd[bone_map["mixamorig:LeftArm"]].head_local).normalized()
    armR_dir = (bd[bone_map["mixamorig:RightHand"]].head_local - bd[bone_map["mixamorig:RightArm"]].head_local).normalized()
    print("  walk axes: side=%s up=%s fwd=%s armL=%s armR=%s" % (
        tuple(round(v, 2) for v in side), tuple(round(v, 2) for v in up),
        tuple(round(v, 2) for v in fwd), tuple(round(v, 2) for v in armL_dir),
        tuple(round(v, 2) for v in armR_dir)))

    def q(bone_name, axis, angle, pre=None):
        b = bd[bone_map[bone_name]]
        return local_quat_for_armature_rotation(b, axis, angle, pre)

    # Arm-lowering rotations computed directly from rest arm directions so they
    # do not depend on axis conventions: map T-pose arm direction to "down and
    # slightly out".
    left_down = (-up + side * 0.16).normalized()
    right_down = (-up - side * 0.16).normalized()
    lower_L = armL_dir.rotation_difference(left_down)
    lower_R = armR_dir.rotation_difference(right_down)

    act = bpy.data.actions.new("walk")
    act.use_fake_user = True
    arm.animation_data.action = act

    lo = math.radians
    A_THIGH = lo(27)       # thigh swing amplitude
    B_KNEE = lo(48)        # knee bend amplitude
    C_ARM = lo(17)         # arm swing amplitude
    ARM_DOWN = lo(72)      # drop arms from T-pose
    ELBOW = lo(18)

    animated = [
        "mixamorig:LeftUpLeg", "mixamorig:RightUpLeg",
        "mixamorig:LeftLeg", "mixamorig:RightLeg",
        "mixamorig:LeftArm", "mixamorig:RightArm",
        "mixamorig:LeftForeArm", "mixamorig:RightForeArm",
        "mixamorig:Spine1", "mixamorig:Hips",
    ]
    # make sure the bones start from rest
    for name in animated:
        pb = arm.pose.bones[bone_map[name]]
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)

    for f in range(0, WALK_FRAMES + 1):
        ph = 2.0 * math.pi * (f % WALK_FRAMES) / WALK_FRAMES
        s = math.sin(ph)
        c = math.cos(ph)

        # Legs: forward swing = negative rotation about the side axis (points left).
        # Left leg leads on the first half-cycle.
        l_thigh = -A_THIGH * s
        r_thigh = A_THIGH * s
        # Knee bends while the leg swings forward (second half of its stride)
        l_knee = B_KNEE * max(0.0, -math.sin(ph + 0.5)) + lo(6)
        r_knee = B_KNEE * max(0.0, -math.sin(ph + math.pi + 0.5)) + lo(6)

        arm.pose.bones[bone_map["mixamorig:LeftUpLeg"]].rotation_quaternion = q("mixamorig:LeftUpLeg", side, l_thigh)
        arm.pose.bones[bone_map["mixamorig:RightUpLeg"]].rotation_quaternion = q("mixamorig:RightUpLeg", side, r_thigh)
        arm.pose.bones[bone_map["mixamorig:LeftLeg"]].rotation_quaternion = q("mixamorig:LeftLeg", side, l_knee)
        arm.pose.bones[bone_map["mixamorig:RightLeg"]].rotation_quaternion = q("mixamorig:RightLeg", side, r_knee)

        # Arms: lowered from T-pose, then swung opposite to the legs.
        arm.pose.bones[bone_map["mixamorig:LeftArm"]].rotation_quaternion = q("mixamorig:LeftArm", side, C_ARM * s, lower_L)
        arm.pose.bones[bone_map["mixamorig:RightArm"]].rotation_quaternion = q("mixamorig:RightArm", side, -C_ARM * s, lower_R)
        arm.pose.bones[bone_map["mixamorig:LeftForeArm"]].rotation_quaternion = q("mixamorig:LeftForeArm", side, -ELBOW)
        arm.pose.bones[bone_map["mixamorig:RightForeArm"]].rotation_quaternion = q("mixamorig:RightForeArm", side, -ELBOW)

        # Slight forward lean + hip bob (double frequency).
        arm.pose.bones[bone_map["mixamorig:Spine1"]].rotation_quaternion = q("mixamorig:Spine1", side, -lo(4))
        hips = arm.pose.bones[bone_map["mixamorig:Hips"]]
        bob = 0.018 * c  # +-1.8 cm, armature-space up
        rest_q = arm.data.bones[bone_map["mixamorig:Hips"]].matrix_local.to_quaternion()
        hips.location = rest_q.inverted() @ Vector((0.0, bob, 0.0))

        for name in animated:
            pb = arm.pose.bones[bone_map[name]]
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if name == "mixamorig:Hips":
                pb.keyframe_insert("location", frame=f)

    for fc in action_fcurves(act):
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    print("  clip walk   <- procedural cycle (%d frames)" % WALK_FRAMES)
    return act


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", default=DEFAULT_MODEL)
    ap.add_argument("--anims", default=DEFAULT_ANIMS)
    ap.add_argument("--out", default=DEFAULT_OUT)
    args = ap.parse_args(argv)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=args.model)
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    bone_map = {}
    for b in arm.data.bones:
        bone_map.setdefault(norm_bone(b.name), b.name)
    # Also accept exact names (in case the model already uses un-suffixed bones).
    for b in arm.data.bones:
        bone_map[b.name] = b.name
    print("Model:", os.path.basename(args.model), "| armature:", arm.name, "| bones:", len(arm.data.bones))

    arm.animation_data_create()
    before_actions = set(bpy.data.actions)

    clips = {}
    fire_action = import_fbx_clip(os.path.join(args.anims, "Firing Rifle (1).fbx"), "fire", bone_map)
    clips["fire"] = fire_action
    clips["idle"] = import_fbx_clip(os.path.join(args.anims, "Firing Rifle (1).fbx"), "idle", bone_map, keep_frames=(1, 7))
    clips["hit"] = import_fbx_clip(os.path.join(args.anims, "Hit Reaction.fbx"), "hit", bone_map)
    clips["death"] = import_fbx_clip(os.path.join(args.anims, "Prone Death.fbx"), "death", bone_map)
    clips["reload"] = import_fbx_clip(os.path.join(args.anims, "Reload.fbx"), "reload", bone_map)
    clips["walk"] = build_walk_action(arm, bone_map)

    # Remove everything imported besides the soldier (FBX leftovers etc.).
    keep_actions = set(clips.values())
    for a in set(bpy.data.actions) - keep_actions:
        bpy.data.actions.remove(a)
    # Delete any armature that is not the soldier armature.
    for o in list(bpy.data.objects):
        if o.type == "ARMATURE" and o is not arm:
            bpy.data.objects.remove(o, do_unlink=True)

    # Push each clip onto its own NLA track so the glTF exporter emits one
    # animation per clip, named after the track.
    arm.animation_data.action = None
    for tr in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(tr)
    for name in ("idle", "walk", "fire", "hit", "death", "reload"):
        act = clips[name]
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        strip = tr.strips.new(name, int(act.frame_range[0]), act)
        strip.name = name
        strip.action_frame_start = act.frame_range[0]
        strip.action_frame_end = act.frame_range[1]
        print("  track %-6s frames %s..%s" % (name, act.frame_range[0], act.frame_range[1]))

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=args.out,
        export_format="GLB",
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,
        export_frame_range=False,
        export_yup=True,
    )
    print("Exported:", args.out, "| size %.2f MB" % (os.path.getsize(args.out) / 1e6))


def _soldier_hierarchy(arm):
    out = {arm}
    stack = [arm]
    while stack:
        o = stack.pop()
        for c in o.children:
            out.add(c)
            stack.append(c)
    return out


if __name__ == "__main__":
    main()
