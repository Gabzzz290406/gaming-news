"""Dragon bleu des éclairs (demande de gabin) : vole en cercle au-dessus de la place, éclairs autour de lui.

Même style que le module Lagon et les créatures communes : peau mouchetée, couleurs vives, aura, halo.
Se lance dans un Blender ouvert (après module_lagon.py) ou en arrière-plan :
    blender -b --python module_lagon.py --python dragon_eclair.py -- <dossier_sortie> [video]
Tout est rangé dans la collection « Dragon_Eclair », refaite à chaque lancement.
"""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector

random.seed(7)
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = (ARGS[0] if ARGS else None) or globals().get("DRAGON_OUT")
VIDEO = ("video" in ARGS) or globals().get("DRAGON_VIDEO", False)
scene = bpy.context.scene
COLL = "Dragon_Eclair"
LOOP = 96
FLAP = 24  # un battement d'ailes par seconde

old = bpy.data.collections.get(COLL)
if old:
    for o in list(old.all_objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(old)
coll = bpy.data.collections.new(COLL)
scene.collection.children.link(coll)


def srgb(r, g, b, a=1.0):
    def c(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (c(r), c(g), c(b), a)


# ---------------------------------------------------------------- matériaux
def sock(node, name, kind="RGBA"):
    for i in node.inputs:
        if i.name == name and i.type == kind and i.enabled:
            return i
    return node.inputs[name]


def mix_out(node):
    for o in node.outputs:
        if o.type == "RGBA" and o.enabled:
            return o
    return node.outputs["Result"]


def new_mat(name):
    m = bpy.data.materials.get(name)
    if m:
        bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes.clear()
    return m


def skin(name, base, spot, rough=0.45, dots=5.0, size=0.25, emit=0.0, coat=0.4, belly=None):
    """Écailles mouchetées ; `belly` éclaircit le dessous (ventre)."""
    m = new_mat(name)
    N, L = m.node_tree.nodes, m.node_tree.links
    out = N.new("ShaderNodeOutputMaterial")
    b = N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Roughness"].default_value = rough
    try:
        b.inputs["Coat Weight"].default_value = coat
    except KeyError:
        pass
    if emit:
        b.inputs["Emission Color"].default_value = base
        b.inputs["Emission Strength"].default_value = emit
    L.new(b.outputs["BSDF"], out.inputs["Surface"])
    coord = N.new("ShaderNodeTexCoord")
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(coord.outputs["Object"], sep.inputs["Vector"])
    grad = N.new("ShaderNodeMapRange")
    grad.inputs["From Min"].default_value = -0.6
    grad.inputs["From Max"].default_value = 0.6
    L.new(sep.outputs["Z"], grad.inputs["Value"])
    ramp = N.new("ShaderNodeValToRGB")
    low = belly or tuple(c * 0.7 for c in base[:3]) + (1,)
    ramp.color_ramp.elements[0].color = low
    ramp.color_ramp.elements[1].color = tuple(min(1, c * 1.15) for c in base[:3]) + (1,)
    L.new(grad.outputs["Result"], ramp.inputs["Fac"])
    vor = N.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = dots
    L.new(coord.outputs["Object"], vor.inputs["Vector"])
    thr = N.new("ShaderNodeMath")
    thr.operation = "LESS_THAN"
    thr.inputs[1].default_value = size
    L.new(vor.outputs["Distance"], thr.inputs[0])
    keep = N.new("ShaderNodeMath")
    keep.operation = "GREATER_THAN"
    keep.inputs[1].default_value = 0.45
    L.new(vor.outputs["Color"], keep.inputs[0])
    both = N.new("ShaderNodeMath")
    both.operation = "MULTIPLY"
    L.new(thr.outputs[0], both.inputs[0])
    L.new(keep.outputs[0], both.inputs[1])
    mix = N.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    L.new(both.outputs[0], sock(mix, "Factor", "VALUE"))
    L.new(ramp.outputs["Color"], sock(mix, "A"))
    sock(mix, "B").default_value = spot
    L.new(mix_out(mix), b.inputs["Base Color"])
    return m


def flat(name, color, rough=0.4, emit=0.0):
    m = new_mat(name)
    N, L = m.node_tree.nodes, m.node_tree.links
    out = N.new("ShaderNodeOutputMaterial")
    b = N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = color
        b.inputs["Emission Strength"].default_value = emit
    L.new(b.outputs["BSDF"], out.inputs["Surface"])
    return m


def membrane(name, color):
    """Peau des ailes : un peu translucide, plus claire vers le bord."""
    m = new_mat(name)
    N, L = m.node_tree.nodes, m.node_tree.links
    out = N.new("ShaderNodeOutputMaterial")
    b = N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = 0.35
    b.inputs["Transmission Weight"].default_value = 0.15
    b.inputs["Emission Color"].default_value = color
    b.inputs["Emission Strength"].default_value = 0.8
    L.new(b.outputs["BSDF"], out.inputs["Surface"])
    return m


def aura_mat(name, color, strength=4.0):
    m = new_mat(name)
    N, L = m.node_tree.nodes, m.node_tree.links
    out = N.new("ShaderNodeOutputMaterial")
    em = N.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = color
    em.inputs["Strength"].default_value = strength
    tr = N.new("ShaderNodeBsdfTransparent")
    lw = N.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.3
    pw = N.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 2.6
    L.new(lw.outputs["Facing"], pw.inputs[0])
    mul = N.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 0.3
    L.new(pw.outputs[0], mul.inputs[0])
    mx = N.new("ShaderNodeMixShader")
    L.new(mul.outputs[0], mx.inputs["Fac"])
    L.new(tr.outputs["BSDF"], mx.inputs[1])
    L.new(em.outputs["Emission"], mx.inputs[2])
    L.new(mx.outputs["Shader"], out.inputs["Surface"])
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    return m


SKIN = skin("D_Ecailles", srgb(40, 110, 235), srgb(120, 200, 255), dots=6, belly=srgb(150, 215, 255))
BELLY = skin("D_Ventre", srgb(150, 215, 255), srgb(210, 240, 255), dots=8, coat=0.2)
WING = membrane("D_Aile", srgb(60, 150, 255))
HORN = skin("D_Corne", srgb(235, 245, 255), srgb(170, 220, 255), dots=10, coat=0.6)
EYE_GLOW = flat("D_Oeil", srgb(255, 245, 140), emit=6)
PUPIL = flat("D_Pupille", srgb(20, 20, 50))
BOLT = flat("D_Eclair", srgb(120, 210, 255), emit=12)
CORE = flat("D_Eclair_Coeur", srgb(240, 250, 255), emit=20)
CREST = skin("D_Crete", srgb(255, 230, 90), srgb(255, 255, 200), dots=8, emit=1.5)


# ---------------------------------------------------------------- outils
def obj_from_bm(name, bm, material, parent=None, smooth=True, subsurf=1):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    coll.objects.link(o)
    if material:
        me.materials.append(material)
    if parent:
        o.parent = parent
    if subsurf:
        s = o.modifiers.new("Subsurf", "SUBSURF")
        s.levels = subsurf
        s.render_levels = subsurf + 1
    return o


def sphere(name, r, loc, mat, parent=None, scale=(1, 1, 1), seg=24, subsurf=1):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=r)
    o = obj_from_bm(name, bm, mat, parent, subsurf=subsurf)
    o.location = loc
    o.scale = scale
    return o


def cone(name, r1, r2, depth, loc, mat, parent=None, rot=(0, 0, 0), seg=12, subsurf=1):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=depth)
    o = obj_from_bm(name, bm, mat, parent, subsurf=subsurf)
    o.location = loc
    o.rotation_euler = rot
    return o


def empty(name, loc=(0, 0, 0), parent=None, rot=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.4
    coll.objects.link(e)
    e.location = loc
    e.rotation_euler = rot
    if parent:
        e.parent = parent
    return e


def fcurves_of(obj):
    ad = obj.animation_data
    if not ad or not ad.action:
        return []
    try:
        return list(ad.action.fcurves)
    except AttributeError:
        out = []
        for layer in ad.action.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    out += list(bag.fcurves)
        return out


def cyclic(obj):
    for fc in fcurves_of(obj):
        if not any(m.type == "CYCLES" for m in fc.modifiers):
            fc.modifiers.new("CYCLES")


def key_wave(obj, path, index, amp, period, phase=0.0, base=0.0, step=3):
    for f in range(0, period + 1, step):
        vec = getattr(obj, path)
        vec[index] = base + amp * math.sin((f / period) * 2 * math.pi + phase)
        obj.keyframe_insert(path, index=index, frame=f + 1)
    cyclic(obj)


META_COUNT = [0]


def meta(r, loc, parent, scale=(1, 1, 1)):
    """Morceau de corps en metaball : tous les morceaux fusionnent en une seule peau lisse
    (corps, cou, tête et queue sans coutures), même quand ils bougent."""
    i = META_COUNT[0]
    META_COUNT[0] += 1
    name = "DragonPeau" if i == 0 else f"DragonPeau.{i:03d}"
    mb = bpy.data.metaballs.new(name)
    mb.resolution = 0.12
    mb.render_resolution = 0.06
    mb.threshold = 0.6
    el = mb.elements.new(type="ELLIPSOID")
    el.radius = r * 1.35
    el.size_x, el.size_y, el.size_z = scale
    o = bpy.data.objects.new(name, mb)
    coll.objects.link(o)
    o.parent = parent
    o.location = loc
    if i == 0:
        mb.materials.append(SKIN)
    return o


# ---------------------------------------------------------------- le dragon
# Repère : l'avant du dragon regarde vers -Y, le haut est +Z.
root = empty("Dragon")
body = empty("Dragon_Corps", (0, 0, 0), root)

# Corps : buste rond + ventre clair.
meta(1.0, (0, 0, 0), body, scale=(0.95, 1.45, 0.9))
sphere("Ventre", 0.9, (0, -0.15, -0.28), BELLY, body, scale=(0.75, 1.25, 0.65), seg=24)

# Cou + tête.
neck = empty("Cou", (0, -1.2, 0.45), body, rot=(0.6, 0, 0))
for i in range(8):
    meta(0.42 - i * 0.012, (0, -i * 0.17, i * 0.07), neck)
head = empty("Tete", (0, -1.25, 0.55), neck, rot=(-0.6, 0, 0))
meta(0.55, (0, 0, 0), head, scale=(1, 1.1, 0.9))
meta(0.4, (0, -0.55, -0.12), head, scale=(0.85, 1.2, 0.7))
for side in (-1, 1):
    sphere("Narine", 0.05, (side * 0.14, -0.98, -0.02), PUPIL, head, seg=8, subsurf=0)
    eye = sphere("Oeil", 0.16, (side * 0.32, -0.32, 0.18), EYE_GLOW, head, scale=(0.8, 1, 1.1), seg=14)
    sphere("Pupille", 0.11, (side * 0.06, -0.08, 0), PUPIL, eye, scale=(0.35, 0.6, 1.3), seg=10)
    # Cornes en arrière, légèrement courbées (deux cônes).
    h1 = cone("Corne", 0.12, 0.07, 0.5, (side * 0.3, 0.3, 0.45), HORN, head, rot=(-0.9, side * 0.3, 0))
    cone("Corne_Bout", 0.07, 0.0, 0.4, (0, 0, 0.4), HORN, h1, rot=(-0.4, 0, 0))
    # Petites oreilles-nageoires jaunes.
    cone("Oreille", 0.12, 0.0, 0.45, (side * 0.5, 0.1, 0.15), CREST, head, rot=(0, side * 1.3, 0.3 * side), seg=4)
# Crête dorée sur le dos.
for i in range(6):
    t = i / 5
    cone("Crete", 0.16 - t * 0.06, 0.0, 0.42 - t * 0.12, (0, -0.8 + t * 1.9, 0.82 - t * 0.25), CREST, body,
         rot=(0.35, 0, 0), seg=4)

# Pattes repliées en vol.
for side in (-1, 1):
    for fy, fz in ((-0.7, -0.6), (0.7, -0.55)):
        leg = sphere("Patte", 0.22, (side * 0.55, fy, fz), SKIN, body, scale=(0.9, 1.3, 0.9), seg=14)
        for k in (-1, 0, 1):
            cone("Griffe", 0.05, 0.0, 0.16, (k * 0.09, -0.24, -0.08), HORN, leg, rot=(1.7, 0, 0), seg=6, subsurf=0)

# Queue : segments chaînés qui ondulent, terminée par une pointe en éclair.
tail_root = empty("Queue", (0, 1.35, -0.05), body)
parent = tail_root
segments = []
for i in range(10):
    seg_e = empty(f"Queue_{i}", (0, 0.3 if i else 0, 0), parent)
    meta(0.4 * (1 - i * 0.075), (0, 0.15, 0), seg_e, scale=(1, 1.3, 0.9))
    segments.append(seg_e)
    parent = seg_e
tip = empty("Queue_Bout", (0, 0.4, 0), parent)
for k, (x, y) in enumerate(((0, 0), (0.18, 0.25), (-0.1, 0.45))):
    cone("Pointe_Eclair", 0.16 - k * 0.04, 0.0, 0.45, (x, y, 0), CREST, tip, rot=(-1.57, 0, k * 0.8 - 0.8), seg=4)

# Ailes : bras osseux + membrane en éventail (trois doigts).
wings = []
for side in (-1, 1):
    shoulder = empty("Epaule", (side * 0.75, -0.35, 0.55), body)
    shoulder.scale = (1.35, 1.35, 1.35)
    arm = cone("Aile_Os", 0.12, 0.07, 1.6, (side * 0.8, 0, 0.1), SKIN, shoulder, rot=(0, side * 1.45, 0), seg=10)
    bm = bmesh.new()
    pts = [(0, 0, 0), (side * 1.6, 0.05, 0.12), (side * 3.0, 0.45, 0.0), (side * 2.6, 1.2, -0.05),
           (side * 2.0, 1.0, -0.05), (side * 1.4, 1.5, -0.05), (side * 0.9, 1.05, -0.05), (side * 0.2, 1.2, -0.05)]
    vs = [bm.verts.new(p) for p in pts]
    f = bm.faces.new(vs if side > 0 else list(reversed(vs)))
    bmesh.ops.triangulate(bm, faces=[f])
    mem = obj_from_bm("Aile_Membrane", bm, WING, shoulder, smooth=True, subsurf=2)
    sol = mem.modifiers.new("Epaisseur", "SOLIDIFY")
    sol.thickness = 0.05
    mem.modifiers.move(1, 0)
    for d, (x, y) in enumerate(((3.0, 0.45), (2.0, 1.0), (0.9, 1.05))):
        length = math.hypot(x, y)
        ang = math.atan2(y, x)
        cone("Aile_Doigt", 0.08, 0.03, length, (side * x / 2, y / 2, 0.02), SKIN, shoulder,
             rot=(0, math.pi / 2 * side, -ang * side), seg=8)
    cone("Aile_Griffe", 0.07, 0.0, 0.25, (side * 1.65, 0.0, 0.2), HORN, shoulder, rot=(-0.3, 0, 0), seg=6)
    wings.append((side, shoulder))

# ---------------------------------------------------------------- éclairs
def bolt(name, start, end, parent, jag=0.35, pieces=7, radius=0.03):
    """Éclair en zigzag : une suite de petits cylindres lumineux, avec un cœur blanc."""
    e = empty(name, (0, 0, 0), parent)
    pts = [Vector(start)]
    a, b = Vector(start), Vector(end)
    for i in range(1, pieces):
        t = i / pieces
        p = a.lerp(b, t) + Vector((random.uniform(-jag, jag), random.uniform(-jag, jag), random.uniform(-jag, jag)))
        pts.append(p)
    pts.append(b)
    for p, q in zip(pts, pts[1:]):
        mid = (p + q) / 2
        d = q - p
        rot = d.to_track_quat("Z", "Y").to_euler()
        c = cone("Eclair_Trait", radius, radius, d.length, mid, BOLT, e, rot=tuple(rot), seg=6, subsurf=0)
        c.visible_shadow = False
        k = cone("Eclair_Coeur", radius * 0.4, radius * 0.4, d.length, mid, CORE, e, rot=tuple(rot), seg=5, subsurf=0)
        k.visible_shadow = False
    return e


bolts = []
for i in range(9):
    a = i / 9 * 2 * math.pi
    r1, r2 = random.uniform(1.6, 2.0), random.uniform(2.4, 3.2)
    z1, z2 = random.uniform(-0.6, 0.8), random.uniform(-1.2, 1.4)
    s = (math.cos(a) * r1, math.sin(a) * r1 * 1.2, z1)
    e = (math.cos(a + 0.5) * r2, math.sin(a + 0.5) * r2 * 1.2, z2)
    bolts.append(bolt(f"Eclair_{i}", s, e, body))
# Les éclairs clignotent : chacun apparaît quelques images puis disparaît.
for i, e in enumerate(bolts):
    children = list(e.children)
    on_frames = sorted(random.sample(range(1, LOOP, 3), 9))
    prev = None
    for f in range(1, LOOP + 1):
        visible = any(0 <= f - s < 3 for s in on_frames)
        if visible == prev:
            continue
        prev = visible
        for c in children:
            c.hide_render = not visible
            c.hide_viewport = not visible
            c.keyframe_insert("hide_render", frame=f)
            c.keyframe_insert("hide_viewport", frame=f)
    for c in children:
        for fc in fcurves_of(c):
            for kp in fc.keyframe_points:
                kp.interpolation = "CONSTANT"
            fc.modifiers.new("CYCLES")
    e.rotation_euler = (0, 0, 0)
    key_wave(e, "rotation_euler", 2, 0.6, LOOP, phase=i)

# Lumière bleue qui palpite (l'aura du dragon, ce sont ses éclairs).
light = bpy.data.lights.new("Lueur_Dragon", "POINT")
light.color = (0.4, 0.75, 1.0)
light.shadow_soft_size = 1.5
lo = bpy.data.objects.new("Lueur_Dragon", light)
coll.objects.link(lo)
lo.parent = body
for f in range(1, LOOP + 1, 2):
    light.energy = 400 + random.choice((0, 0, 0, 900))
    light.keyframe_insert("energy", frame=f)

# Étincelles autour.
spark = flat("D_Etincelle", srgb(200, 240, 255), emit=15)
for i in range(18):
    a = random.uniform(0, 2 * math.pi)
    r = random.uniform(1.8, 3.0)
    s = sphere("Etincelle", random.uniform(0.04, 0.08), (math.cos(a) * r, math.sin(a) * r, random.uniform(-1, 1.2)),
               spark, body, seg=8, subsurf=0)
    s.visible_shadow = False
    key_wave(s, "location", 2, 0.5, LOOP // 2, phase=random.uniform(0, 6), base=s.location.z, step=6)

# ---------------------------------------------------------------- animation de vol
# Battement d'ailes : vers le haut lentement, vers le bas avec force.
for side, shoulder in wings:
    keys = [(0, 0.75), (0.45, -0.85), (0.6, -0.7), (1.0, 0.75)]
    for c in range(LOOP // FLAP + 1):
        for t, ang in keys:
            shoulder.rotation_euler.y = -side * ang
            shoulder.rotation_euler.x = -0.15 if ang < 0 else 0.1
            f = 1 + c * FLAP + t * FLAP
            shoulder.keyframe_insert("rotation_euler", index=1, frame=f)
            shoulder.keyframe_insert("rotation_euler", index=0, frame=f)
    cyclic(shoulder)
# Le corps monte quand les ailes descendent.
key_wave(body, "location", 2, 0.25, FLAP, phase=math.pi, step=2)
key_wave(body, "rotation_euler", 0, 0.06, FLAP, phase=math.pi * 0.5, step=2)
# Queue qui ondule (vague qui se propage), cou et tête qui se balancent.
for i, seg_e in enumerate(segments):
    key_wave(seg_e, "rotation_euler", 2, 0.22, FLAP * 2, phase=-i * 0.7, step=3)
    key_wave(seg_e, "rotation_euler", 0, 0.08, FLAP, phase=-i * 0.6, base=0.05, step=3)
key_wave(neck, "rotation_euler", 2, 0.12, FLAP * 2, phase=0.3, step=3)
key_wave(neck, "rotation_euler", 0, 0.08, FLAP, phase=0.0, base=0.6, step=3)

# Trajet : grand cercle au-dessus de la place, penché dans le virage, en montant et descendant.
CENTER = Vector((0, 0, 7.5))
RADIUS = 13
for f in range(0, LOOP + 1, 3):
    t = f / LOOP * 2 * math.pi
    root.location = CENTER + Vector((math.cos(t) * RADIUS, math.sin(t) * RADIUS, math.sin(t * 2) * 1.2))
    root.rotation_euler = (0, -0.35, t + math.pi)  # avant (-Y) dans le sens du vol, penché vers le centre
    root.keyframe_insert("location", frame=f + 1)
    root.keyframe_insert("rotation_euler", frame=f + 1)
cyclic(root)
root.scale = (1.3, 1.3, 1.3)

# ---------------------------------------------------------------- rendu
scene.frame_start = 1
scene.frame_end = LOOP
scene.render.fps = 24


def setup_bloom():
    try:
        if hasattr(scene, "compositing_node_group"):
            tree = bpy.data.node_groups.get("Bloom_Creatures") or bpy.data.node_groups.new("Bloom_Creatures",
                                                                                        "CompositorNodeTree")
            tree.nodes.clear()
            if not tree.interface.items_tree:
                tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
            scene.compositing_node_group = tree
            rl = tree.nodes.new("CompositorNodeRLayers")
            gl = tree.nodes.new("CompositorNodeGlare")
            out = tree.nodes.new("NodeGroupOutput")
        else:
            scene.use_nodes = True
            tree = scene.node_tree
            tree.nodes.clear()
            rl = tree.nodes.new("CompositorNodeRLayers")
            gl = tree.nodes.new("CompositorNodeGlare")
            out = tree.nodes.new("CompositorNodeComposite")
        for name, val in (("Type", "Bloom"), ("Threshold", 0.9), ("Strength", 1.0), ("Size", 0.6), ("Quality", "High")):
            if name in gl.inputs:
                try:
                    gl.inputs[name].default_value = val
                except Exception:
                    pass
        tree.links.new(rl.outputs["Image"], gl.inputs["Image"])
        tree.links.new(gl.outputs["Image"], out.inputs[0])
        return "bloom ok"
    except Exception as exc:
        return f"bloom ignoré : {exc}"


print(setup_bloom())
if not bpy.app.background:
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.shading.type = "MATERIAL"

if OUT:
    os.makedirs(OUT, exist_ok=True)
    cam = scene.camera
    cam.data.lens = 40
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    for name, frame, off in (("dragon_face", 10, (7, -14, 4)), ("dragon_cote", 34, (-16, -3, 4)),
                             ("dragon_dessous", 58, (8, -13, -5))):
        scene.frame_set(frame)
        target = root.matrix_world.translation
        cam.location = target + root.matrix_world.to_3x3() @ Vector(off) / 1.3
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(OUT, f"{name}.png")
        bpy.ops.render.render(write_still=True)
    if VIDEO:
        # Caméra au sol qui suit le dragon des yeux.
        scene.render.resolution_x = 960
        scene.render.resolution_y = 540
        try:
            scene.eevee.taa_render_samples = 24
        except Exception:
            pass
        cam.data.lens = 28
        frames = os.path.join(OUT, "frames")
        os.makedirs(frames, exist_ok=True)
        for f in range(1, LOOP + 1):
            scene.frame_set(f)
            target = root.matrix_world.translation
            cam.location = (0, -21, 3.5)
            cam.rotation_euler = (target - Vector(cam.location)).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(frames, f"f_{f:04d}.png")
            bpy.ops.render.render(write_still=True)
            print("image", f, flush=True)
print("Dragon_Eclair OK", len(coll.objects), "objets")
