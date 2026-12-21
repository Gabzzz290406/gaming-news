"""Dragon lunaire : notre propre dragon de nuit (corps bleu nuit étoilé, cornes en croissant de lune,
crinière d'énergie blanche qui crépite, anneaux dorés qui tournent, aura) avec animation de vol.

Même style que le module Lagon (peau mouchetée). Ambiance demandée par gabin (dragon de nuit plein
d'énergie), avec un design à nous : on ne copie pas de modèle existant.
Se lance dans un Blender ouvert (après module_lagon.py) ou en arrière-plan :
    blender -b --python module_lagon.py --python dragon_lunaire.py -- <dossier_sortie> [video]
Tout est rangé dans la collection « Dragon_Lunaire », refaite à chaque lancement.
"""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector

random.seed(7)
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = (ARGS[0] if ARGS else None) or globals().get("DRAGON_OUT")
VIDEO = ("video" in ARGS) or globals().get("DRAGON_VIDEO", False)
scene = bpy.context.scene
COLL = "Dragon_Lunaire"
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
    pw.inputs[1].default_value = 4.0
    L.new(lw.outputs["Facing"], pw.inputs[0])
    mul = N.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = 0.06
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


SKIN = skin("L_Ecailles", srgb(52, 68, 158), srgb(220, 232, 255), dots=7, size=0.16, belly=srgb(95, 120, 200))
BELLY = skin("L_Ventre", srgb(90, 110, 190), srgb(200, 215, 255), dots=9, coat=0.2)
WING = membrane("L_Aile", srgb(80, 100, 205))
# Texture « studs » du kit (demande de gabin) : peau, ventre et ailes en petits
# carreaux. DRAGON_STUDS = False pour revenir aux écailles étoilées.
if globals().get("DRAGON_STUDS", True):
    _here = os.path.dirname(os.path.abspath(globals().get("__file__", "")))
    if not os.path.exists(os.path.join(_here, "kit_textures.py")):
        _here = r"C:\Users\gabin\Documents\gaming-news\jeu-roblox\blender"
    _kit = {"__file__": os.path.join(_here, "kit_textures.py"), "__name__": "kit_textures"}
    exec(open(_kit["__file__"], encoding="utf-8").read(), _kit)
    SKIN = _kit["studs_material"]("L_Ecailles_Studs", (78, 100, 212), tile=0.3, rough=0.45, variation=0.1)
    BELLY = _kit["studs_material"]("L_Ventre_Studs", (150, 168, 240), tile=0.3, rough=0.5)
    WING = _kit["studs_material"]("L_Aile_Studs", (95, 115, 215), tile=0.35, rough=0.5)
HORN = skin("L_Corne", srgb(255, 214, 120), srgb(255, 245, 200), dots=10, coat=0.7, emit=0.8)
EYE_GLOW = flat("L_Oeil", srgb(190, 235, 255), emit=3)
PUPIL = flat("D_Pupille", srgb(20, 20, 50))
BOLT = flat("L_Energie", srgb(215, 235, 255), emit=8)
CORE = flat("L_Energie_Coeur", srgb(255, 255, 255), emit=12)
CREST = flat("L_Criniere", srgb(200, 225, 255), emit=2.5)
GOLD = flat("L_Or", srgb(255, 200, 90), 0.25, emit=3)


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
    name = "LunePeau" if i == 0 else f"LunePeau.{i:03d}"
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
root = empty("DragonLunaire")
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
    # Cornes en croissant de lune : quatre morceaux qui s'incurvent vers l'arrière puis vers le haut.
    parent_h = empty("Corne", (side * 0.28, 0.25, 0.42), head, rot=(-1.0, side * 0.35, 0))
    radius = 0.13
    for k in range(4):
        piece = cone("Corne_Morceau", radius, radius * 0.72, 0.32, (0, 0, 0.16), HORN, parent_h, seg=10)
        parent_h = empty("Corne_Joint", (0, 0, 0.3), parent_h, rot=(0.42, 0, 0))
        radius *= 0.72
    cone("Corne_Pointe", radius, 0.0, 0.3, (0, 0, 0.15), HORN, parent_h, seg=10)
# Crinière d'énergie blanche : des flammèches lumineuses le long du cou et du dos, qui ondulent.
mane = []
for i in range(16):
    t = i / 15
    y = -2.0 + t * 3.2
    z = 0.95 - abs(t - 0.35) * 0.5
    for k in range(2):
        f = empty("Criniere", (random.uniform(-0.18, 0.18), y + random.uniform(-0.1, 0.1), z), body,
                  rot=(0.5 + random.uniform(-0.3, 0.3), random.uniform(-0.6, 0.6), 0))
        length = random.uniform(0.35, 0.75) * (1.2 - t * 0.5)
        flame = cone("Criniere_Flamme", 0.06, 0.0, length, (0, 0, length / 2), CREST, f, seg=6, subsurf=0)
        flame.visible_shadow = False
        mane.append(f)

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
tip = empty("Queue_Bout", (0, 0.25, 0), parent)
# Bout de queue : un petit croissant de lune doré.
moon = empty("Queue_Lune", (0, 0.2, 0), tip, rot=(0, 1.57, 0))
bm = bmesh.new()
outer = [(math.cos(-2.2 + k / 12 * 4.4) * 0.4, math.sin(-2.2 + k / 12 * 4.4) * 0.4) for k in range(13)]
inner = [(math.cos(-2.0 + k / 12 * 4.0) * 0.28 + 0.12, math.sin(-2.0 + k / 12 * 4.0) * 0.28) for k in range(13)]
vs_o = [bm.verts.new((x, y, 0)) for x, y in outer]
vs_i = [bm.verts.new((x, y, 0)) for x, y in inner]
for k in range(12):
    bm.faces.new((vs_o[k], vs_o[k + 1], vs_i[k + 1], vs_i[k]))
crescent = obj_from_bm("Lune", bm, GOLD, moon, subsurf=1)
crescent.modifiers.new("Epaisseur", "SOLIDIFY").thickness = 0.1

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
for i in range(5):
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

# La crinière ondule et crépite (chaque flammèche grandit et rapetisse à son rythme).
for i, f in enumerate(mane):
    key_wave(f, "rotation_euler", 0, 0.25, FLAP, phase=i * 0.5, base=f.rotation_euler.x, step=3)
    key_wave(f, "scale", 2, 0.25, FLAP // 2, phase=random.uniform(0, 6), base=1.0, step=3)

# Anneaux dorés qui tournent autour du dragon, chacun dans un plan différent.
def torus(name, major, minor, parent, mat):
    bm = bmesh.new()
    seg_u, seg_v = 64, 8
    grid = []
    for u in range(seg_u):
        a = u / seg_u * 2 * math.pi
        ring = []
        for v in range(seg_v):
            b = v / seg_v * 2 * math.pi
            r = major + minor * math.cos(b)
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), minor * math.sin(b))))
        grid.append(ring)
    for u in range(seg_u):
        for v in range(seg_v):
            bm.faces.new((grid[u][v], grid[(u + 1) % seg_u][v], grid[(u + 1) % seg_u][(v + 1) % seg_v],
                          grid[u][(v + 1) % seg_v]))
    o = obj_from_bm(name, bm, mat, parent, subsurf=0)
    o.visible_shadow = False
    return o


rings = []
for i, (tilt, radius, speed) in enumerate(((0.35, 2.7, 1), (-0.9, 3.0, -1))):
    pivot = empty("Anneau_Pivot", (0, 0, 0.2), body, rot=(tilt, 0.3 * i, 0))
    spin = empty("Anneau", (0, 0, 0), pivot)
    torus("Anneau_Or", radius, 0.024, spin, GOLD)
    for k in range(3):  # petites perles lumineuses sur l'anneau
        a = k / 3 * 2 * math.pi
        sphere("Anneau_Perle", 0.05, (math.cos(a) * radius, math.sin(a) * radius, 0), CORE, spin, seg=10, subsurf=0)
    for f in range(0, LOOP + 1, 8):
        spin.rotation_euler.z = speed * f / LOOP * 2 * math.pi
        spin.keyframe_insert("rotation_euler", index=2, frame=f + 1)
    for fc in fcurves_of(spin):
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    rings.append(spin)

# Aura douce : halo bleu-blanc autour du corps.
aura = sphere("Aura", 2.2, (0, 0, 0.1), aura_mat("L_Aura", srgb(150, 190, 255), strength=1.5), body,
              scale=(1.0, 1.5, 0.85), seg=32, subsurf=0)
aura.visible_shadow = False

# Lumière de lune qui respire.
light = bpy.data.lights.new("Lueur_Dragon", "POINT")
light.color = (0.75, 0.85, 1.0)
light.shadow_soft_size = 1.5
lo = bpy.data.objects.new("Lueur_Dragon", light)
coll.objects.link(lo)
lo.parent = body
for f in range(1, LOOP + 1, 4):
    light.energy = 500 + 250 * math.sin(f / LOOP * 4 * math.pi) + random.choice((0, 0, 0, 400))
    light.keyframe_insert("energy", frame=f)

# Étincelles autour.
spark = flat("L_Etoile", srgb(255, 240, 200), emit=15)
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
    # Ambiance de nuit pour faire ressortir le dragon lunaire.
    if scene.world and scene.world.node_tree:
        bg = scene.world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs["Color"].default_value = srgb(40, 50, 110)
            bg.inputs["Strength"].default_value = 0.6
    for o in scene.objects:
        if o.type == "LIGHT" and o.data.type == "SUN":
            o.data.energy = 1.2
            o.data.color = (0.7, 0.78, 1.0)
    cam = scene.camera
    cam.data.lens = 40
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    for name, frame, off in (("lunaire_face", 10, (6, -13, 3)), ("lunaire_cote", 34, (-15, -4, 3)),
                             ("lunaire_trois_quarts", 58, (10, -10, 5))):
        scene.frame_set(frame)
        target = root.matrix_world.translation
        cam.location = target + root.matrix_world.to_3x3() @ Vector(off) * 1.0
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
print("Dragon_Lunaire OK", len(coll.objects), "objets")
