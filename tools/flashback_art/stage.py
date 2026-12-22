"""Poses coloured mannequins and renders them over a room picture, as the first reference for the image model.
usage: blender -b --factory-startup -P stage.py -- STAGE.json
STAGE.json: {"out", "plate", "size": [w,h], "camera": {"at", "look", "fov"}, "people": [{"color", "height", "at": [x,y], "yaw",
  "lean": [forward, side] degrees, "hips": 0..1 of standing height, "head": [yaw, pitch], "left"/"right": hand targets [side, forward, up] in the
  person's own metres, "feet": [[side, forward], [side, forward]], "hold": {"left": [x,y,z]} world targets}]}
Metres, z up. A person with yaw 0 looks along -y, which is towards a camera standing at negative y."""
import bpy, json, math, sys, subprocess, os
from mathutils import Vector, Matrix
S = json.load(open(sys.argv[sys.argv.index('--') + 1])); W, H = S["size"]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
COL = {"red": (.75, .05, .04), "blue": (.04, .12, .75), "green": (.03, .5, .08), "yellow": (.8, .55, .02), "purple": (.4, .05, .55), "orange": (.85, .25, .02)}
def mat(c):
    m = bpy.data.materials.new(c); m.use_nodes = True; b = m.node_tree.nodes.get("Principled BSDF") or m.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    b.inputs["Base Color"].default_value = (*COL[c], 1); b.inputs["Roughness"].default_value = .6; return m
def ball(p, r, m, scale=(1, 1, 1), rot=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, radius=r, location=p); o = bpy.context.object; o.scale = scale
    if rot: o.rotation_euler = rot
    bpy.ops.object.shade_smooth(); o.data.materials.append(m); return o
def limb(a, b, r1, r2, m):
    a, b = Vector(a), Vector(b); d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=28, radius1=r1, radius2=r2, depth=d.length, location=(a + b) / 2); o = bpy.context.object
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); bpy.ops.object.shade_smooth(); o.data.materials.append(m); ball(a, r1, m); ball(b, r2, m)
def ik(a, t, l1, l2, pole):
    a, t = Vector(a), Vector(t); d = t - a; L = min(d.length, (l1 + l2) * .999); d.normalize(); t = a + d * L
    x = (l1 * l1 - l2 * l2 + L * L) / (2 * L); h = math.sqrt(max(l1 * l1 - x * x, 0)); p = Vector(pole); p = (p - d * p.dot(d)); p.normalize()
    return a + d * x + p * h, t
def person(P):
    k = P["height"] / 1.75; m = mat(P["color"]); yaw = math.radians(P.get("yaw", 0)); R = Matrix.Rotation(yaw, 3, 'Z'); o = Vector((*P["at"], P.get("z", 0)))
    side, fwd, up = R @ Vector((-1, 0, 0)), R @ Vector((0, -1, 0)), Vector((0, 0, 1))   # side: the person's own right is negative
    w = lambda s, f, u: o + side * s * k + fwd * f * k + up * u * k
    lf, ls = (math.radians(v) for v in P.get("lean", [0, 0])); hip = .93 * P.get("hips", 1)
    axis = lambda L: (up * math.cos(lf) * math.cos(ls) + fwd * math.sin(lf) + side * math.sin(ls)).normalized() * L * k
    pel = w(0, P.get("hipfwd", 0), hip); chest = pel + axis(.33); neck = pel + axis(.53); hy, hp = (math.radians(v) for v in P.get("head", [0, 0]))
    face = (Matrix.Rotation(yaw + hy, 3, 'Z') @ Vector((0, -math.cos(hp), math.sin(hp)))).normalized(); head = neck + axis(.12) + face * .025 * k
    limb(pel, chest, .13 * k, .145 * k, m); limb(chest, neck - axis(.05), .15 * k, .1 * k, m); limb(neck - axis(.05), head, .05 * k, .05 * k, m)
    ball(head + up * .02 * k, .105 * k, m, (.85, .95, 1.18)); ball(head + face * .1 * k - up * .01 * k, .018 * k, m)   # a nose shows where they look
    for n, s in (("left", 1), ("right", -1)):
        sh = neck - axis(.07) + side * .185 * s * k
        t = Vector(P["hold"][n]) if n in P.get("hold", {}) else w(*P.get(n, [.27 * s, .06, .78]))
        el, hd = ik(sh, t, .29 * k, .27 * k, -up * .8 - fwd * .5 + side * s * .5); limb(sh, el, .052 * k, .042 * k, m); limb(el, hd, .04 * k, .03 * k, m); ball(hd, .05 * k, m, (.8, 1, 1.2))
        ft = P.get("feet", [[.11, 0], [-.11, 0]])[0 if s == 1 else 1]; an = w(ft[0], ft[1], .07 + (ft[2] if len(ft) > 2 else 0)); hj = pel + side * .095 * s * k
        kn, an = ik(hj, an, .43 * k, .43 * k, fwd + side * s * .15); limb(hj, kn, .085 * k, .058 * k, m); limb(kn, an, .055 * k, .038 * k, m); limb(an, an + fwd * .16 * k - up * .03 * k, .04 * k, .035 * k, m)
for P in S["people"]: person(P)
c = S["camera"]; bpy.ops.object.camera_add(location=c["at"]); cam = bpy.context.object; cam.rotation_euler = (Vector(c["look"]) - Vector(c["at"])).to_track_quat('-Z', 'Y').to_euler(); cam.data.angle = math.radians(c["fov"]); sc.camera = cam
for loc, e, s in (((2, -3, 4), 220, 2), ((-3, 2, 3), 160, 2)):
    bpy.ops.object.light_add(type='AREA', location=loc); l = bpy.context.object; l.data.energy = e; l.data.size = s; l.rotation_euler = (Vector((0, 0, 1)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground"); bg.inputs[0].default_value = (1, 1, 1, 1); bg.inputs[1].default_value = .5
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.render.threads_mode = 'FIXED'; sc.render.threads = 4
sc.render.resolution_x, sc.render.resolution_y = W, H; sc.render.film_transparent = True; sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'; sc.view_settings.view_transform = 'Standard'
out = os.path.abspath(S["out"]); sc.render.filepath = out.replace('.png', '_people.png'); bpy.ops.render.render(write_still=True)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", S["plate"], "-i", sc.render.filepath, "-filter_complex", f"[0]scale={W}:{H}[a];[a][1]overlay", "-frames:v", "1", out], check=True, stdin=subprocess.DEVNULL); print("STAGE", out)
