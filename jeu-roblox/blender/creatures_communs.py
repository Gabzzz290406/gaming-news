"""Les 4 créatures communes : Mousselin, Gloupi, Pétalou, Caillouc.

Modèles stylisés (formes douces, grands yeux), matériaux mouchetés, aura lumineuse,
étincelles et animation de déplacement en boucle autour de la place du module Lagon.
Se lance dans un Blender ouvert (après module_lagon.py) ou en arrière-plan :
    blender -b --python module_lagon.py --python creatures_communs.py -- <dossier_sortie> [video]
Tout est rangé dans la collection « Creatures_Communs », refaite à chaque lancement.
"""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Euler

random.seed(42)
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = (ARGS[0] if ARGS else None) or globals().get("CREA_OUT")
VIDEO = ("video" in ARGS) or globals().get("CREA_VIDEO", False)
scene = bpy.context.scene
COLL = "Creatures_Communs"
FPS = 24
LOOP = 96  # 4 secondes, la boucle se répète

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


def skin(name, base, spot, rough=0.55, dots=6.0, size=0.25, sss=0.0, emit=0.0, coat=0.3):
    """Peau douce mouchetée (points de la même famille de couleur), légèrement brillante."""
    m = new_mat(name)
    N, L = m.node_tree.nodes, m.node_tree.links
    out = N.new("ShaderNodeOutputMaterial")
    b = N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Roughness"].default_value = rough
    try:
        b.inputs["Coat Weight"].default_value = coat
        b.inputs["Coat Roughness"].default_value = 0.25
    except KeyError:
        pass
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss
        b.inputs["Subsurface Radius"].default_value = (0.4, 0.3, 0.2)
    if emit:
        b.inputs["Emission Color"].default_value = base
        b.inputs["Emission Strength"].default_value = emit
    L.new(b.outputs["BSDF"], out.inputs["Surface"])
    coord = N.new("ShaderNodeTexCoord")
    vor = N.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = dots
    L.new(coord.outputs["Object"], vor.inputs["Vector"])
    thr = N.new("ShaderNodeMath")
    thr.operation = "LESS_THAN"
    thr.inputs[1].default_value = size
    L.new(vor.outputs["Distance"], thr.inputs[0])
    keep = N.new("ShaderNodeMath")
    keep.operation = "GREATER_THAN"
    keep.inputs[1].default_value = 0.5
    L.new(vor.outputs["Color"], keep.inputs[0])
    both = N.new("ShaderNodeMath")
    both.operation = "MULTIPLY"
    L.new(thr.outputs[0], both.inputs[0])
    L.new(keep.outputs[0], both.inputs[1])
    # Dégradé doux : un peu plus clair sur le dessus.
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(coord.outputs["Object"], sep.inputs["Vector"])
    grad = N.new("ShaderNodeMapRange")
    grad.inputs["From Min"].default_value = -1
    grad.inputs["From Max"].default_value = 1.2
    L.new(sep.outputs["Z"], grad.inputs["Value"])
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = tuple(c * 0.75 for c in base[:3]) + (1,)
    ramp.color_ramp.elements[1].color = tuple(min(1, c * 1.2) for c in base[:3]) + (1,)
    L.new(grad.outputs["Result"], ramp.inputs["Fac"])
    mix = N.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    L.new(both.outputs[0], sock(mix, "Factor", "VALUE"))
    L.new(ramp.outputs["Color"], sock(mix, "A"))
    sock(mix, "B").default_value = spot
    L.new(mix_out(mix), b.inputs["Base Color"])
    return m


def glass(name, color):
    m = new_mat(name)
    N, L = m.node_tree.nodes, m.node_tree.links
    out = N.new("ShaderNodeOutputMaterial")
    b = N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = 0.05
    b.inputs["Transmission Weight"].default_value = 0.7
    b.inputs["IOR"].default_value = 1.33
    b.inputs["Emission Color"].default_value = color
    b.inputs["Emission Strength"].default_value = 0.6
    L.new(b.outputs["BSDF"], out.inputs["Surface"])
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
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


def aura_mat(name, color, strength=4.0):
    """Halo lumineux : brille sur les bords, transparent au centre."""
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
    mul.inputs[1].default_value = 0.35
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


def ring_mat(name, color, strength=3.0):
    """Cercle lumineux au sol : dégradé radial qui s'efface vers l'extérieur."""
    m = new_mat(name)
    N, L = m.node_tree.nodes, m.node_tree.links
    out = N.new("ShaderNodeOutputMaterial")
    coord = N.new("ShaderNodeTexCoord")
    grad = N.new("ShaderNodeTexGradient")
    grad.gradient_type = "SPHERICAL"
    L.new(coord.outputs["Object"], grad.inputs["Vector"])
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0, 0, 0, 1)
    ramp.color_ramp.elements[1].position = 0.6
    ramp.color_ramp.elements[1].color = (1, 1, 1, 1)
    L.new(grad.outputs["Fac"], ramp.inputs["Fac"])
    em = N.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = color
    em.inputs["Strength"].default_value = strength
    tr = N.new("ShaderNodeBsdfTransparent")
    mx = N.new("ShaderNodeMixShader")
    L.new(ramp.outputs["Color"], mx.inputs["Fac"])
    L.new(tr.outputs["BSDF"], mx.inputs[1])
    L.new(em.outputs["Emission"], mx.inputs[2])
    L.new(mx.outputs["Shader"], out.inputs["Surface"])
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    return m


EYE_W = flat("C_Oeil_Blanc", srgb(250, 250, 255), 0.2)
EYE_B = flat("C_Oeil_Noir", srgb(20, 18, 40), 0.1)
EYE_S = flat("C_Oeil_Reflet", srgb(255, 255, 255), 0.1, emit=3.0)
BLUSH = flat("C_Joues", srgb(255, 130, 160), 0.6)


# ---------------------------------------------------------------- formes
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


def sphere(name, radius, loc, material, parent=None, scale=(1, 1, 1), segments=24, subsurf=1):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=segments // 2, radius=radius)
    o = obj_from_bm(name, bm, material, parent, subsurf=subsurf)
    o.location = loc
    o.scale = scale
    return o


def ico(name, radius, loc, material, parent=None, level=2, jitter=0.0, subsurf=1):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=level, radius=radius)
    if jitter:
        for v in bm.verts:
            v.co *= 1 + random.uniform(-jitter, jitter)
    o = obj_from_bm(name, bm, material, parent, subsurf=subsurf)
    o.location = loc
    return o


def cone(name, r1, r2, depth, loc, material, parent=None, rot=(0, 0, 0), segments=16, subsurf=1):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=r1, radius2=r2, depth=depth)
    o = obj_from_bm(name, bm, material, parent, subsurf=subsurf)
    o.location = loc
    o.rotation_euler = rot
    return o


def empty(name, loc=(0, 0, 0), parent=None):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.5
    coll.objects.link(e)
    e.location = loc
    if parent:
        e.parent = parent
    return e


def leaf(name, length, width, loc, rot, material, parent):
    """Feuille / pétale : losange bombé."""
    bm = bmesh.new()
    pts = [(0, 0, 0), (width / 2, length * 0.45, 0.05), (0, length, 0), (-width / 2, length * 0.45, 0.05)]
    vs = [bm.verts.new(p) for p in pts]
    mid = bm.verts.new((0, length * 0.45, 0.05))
    for i in range(4):
        bm.faces.new((vs[i], vs[(i + 1) % 4], mid))
    o = obj_from_bm(name, bm, material, parent, subsurf=2)
    sol = o.modifiers.new("Epaisseur", "SOLIDIFY")
    sol.thickness = 0.04
    o.modifiers.move(1, 0)
    o.location = loc
    o.rotation_euler = rot
    return o


def eyes(parent, z, y, spread, size, look=(0, -1, 0)):
    """Deux grands yeux kawaii (blanc, pupille, reflet) sur la face avant (-Y)."""
    out = []
    for side in (-1, 1):
        e = sphere("Oeil", size, (side * spread, y, z), EYE_W, parent, scale=(1, 0.55, 1.15), segments=20)
        sphere("Pupille", size * 0.6, (0, -size * 0.78, -size * 0.08), EYE_B, e, scale=(1, 0.4, 1.12), segments=16)
        sphere("Reflet", size * 0.2, (size * 0.22, -size * 1.0, size * 0.3), EYE_S, e, scale=(1, 0.5, 1), segments=10,
               subsurf=0)
        out.append(e)
    for side in (-1, 1):
        sphere("Joue", size * 0.45, (side * spread * 1.6, y + size * 0.2, z - size * 1.05), BLUSH, parent,
               scale=(1, 0.3, 0.6), segments=12)
    return out


def aura(parent, color, radius, height):
    a = sphere("Aura", radius, (0, 0, height), aura_mat(f"C_Aura_{parent.name}", color), parent,
               scale=(1, 1, 1.05), segments=32, subsurf=0)
    a.visible_shadow = False
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, segments=48, radius=radius * 1.3)
    ring = obj_from_bm("Aura_Sol", bm, ring_mat(f"C_Sol_{parent.name}", color), parent, smooth=False, subsurf=0)
    ring.location = (0, 0, 0.03)
    ring.visible_shadow = False
    light_data = bpy.data.lights.new(f"Lueur_{parent.name}", "POINT")
    light_data.color = color[:3]
    light_data.energy = 60
    light_data.shadow_soft_size = 0.8
    li = bpy.data.objects.new(f"Lueur_{parent.name}", light_data)
    coll.objects.link(li)
    li.parent = parent
    li.location = (0, 0, height)
    return a


def sparkles(parent, color, count, radius, height):
    """Petites étincelles qui montent et redescendent autour de la créature."""
    mat = flat(f"C_Etincelle_{parent.name}", color, emit=12.0)
    for i in range(count):
        a = i / count * 2 * math.pi + random.uniform(-0.3, 0.3)
        r = radius * random.uniform(0.9, 1.3)
        s = ico("Etincelle", random.uniform(0.035, 0.07), (math.cos(a) * r, math.sin(a) * r, height), mat, parent,
                level=1, subsurf=0)
        s.visible_shadow = False
        phase = random.randint(0, LOOP)
        amp = random.uniform(0.4, 0.9)
        for f in range(0, LOOP + 1, 12):
            t = (f + phase) / LOOP * 2 * math.pi
            s.location.z = height + math.sin(t * 2) * amp
            s.scale = [0.6 + 0.4 * abs(math.sin(t * 3))] * 3
            s.keyframe_insert("location", index=2, frame=f + 1)
            s.keyframe_insert("scale", frame=f + 1)


# ---------------------------------------------------------------- animation
def cyclic(obj):
    ad = obj.animation_data
    if not ad or not ad.action:
        return
    fcurves = []
    try:
        fcurves = list(ad.action.fcurves)
    except AttributeError:
        # Blender 5 : actions par couches / canaux.
        for layer in ad.action.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    fcurves += list(bag.fcurves)
    for fc in fcurves:
        if not any(m.type == "CYCLES" for m in fc.modifiers):
            fc.modifiers.new("CYCLES")


def walk_path(root, center, radius, laps=1, phase=0.0, height=0.0):
    """Fait tourner la créature sur un cercle, toujours tournée dans le sens de la marche."""
    for f in range(0, LOOP + 1, 4):
        t = phase + laps * f / LOOP * 2 * math.pi
        root.location = (center[0] + math.cos(t) * radius, center[1] + math.sin(t) * radius, center[2] + height)
        root.rotation_euler = (0, 0, t + math.pi)  # l'avant (-Y) regarde dans le sens de la marche
        root.keyframe_insert("location", frame=f + 1)
        root.keyframe_insert("rotation_euler", frame=f + 1)
    cyclic(root)


def key_cycle(obj, path, index, values, steps):
    """Cycle simple : liste de valeurs réparties sur `steps` images, répété."""
    n = len(values)
    for i in range(n + 1):
        setattr_vec(obj, path, index, values[i % n])
        obj.keyframe_insert(path, index=index, frame=1 + i * steps / n)
    cyclic(obj)


def setattr_vec(obj, path, index, value):
    vec = getattr(obj, path)
    vec[index] = value


# ---------------------------------------------------------------- créatures
PLAZA_Z = 0.35


def mousselin(base):
    """Boule de mousse : roule en rebondissant, petites feuilles sur la tête."""
    root = empty("Mousselin", base)
    body = empty("Mousselin_Corps", (0, 0, 0.75), root)
    moss = skin("C_Mousselin", srgb(96, 196, 72), srgb(170, 240, 120), rough=0.8, dots=9, size=0.3, coat=0.0)
    ico("Mousselin_Boule", 0.75, (0, 0, 0), moss, body, level=3, jitter=0.03)
    leafm = skin("C_Mousselin_Feuille", srgb(60, 160, 60), srgb(120, 220, 90), dots=4, coat=0.2)
    for i, a in enumerate((-0.5, 0.4, 1.4)):
        leaf("Feuille", 0.55, 0.32, (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.68), (0.5, 0, a), leafm, body)
    eyes(body, 0.12, -0.62, 0.24, 0.16)
    for side in (-1, 1):
        sphere("Pied", 0.17, (side * 0.32, -0.1, -0.68), moss, body, scale=(1, 1.3, 0.6), segments=12)
    aura(root, srgb(120, 255, 120), 1.25, 0.8)
    sparkles(root, srgb(190, 255, 160), 7, 1.1, 1.0)
    # Rebonds + écrasement à chaque contact.
    hop = [0.75, 1.05, 1.2, 1.05, 0.75, 0.68]
    squash = [1.0, 1.05, 1.08, 1.05, 1.0, 0.85]
    steps = LOOP // 8
    for k in range(8):
        for i, (z, sq) in enumerate(zip(hop, squash)):
            f = 1 + k * steps + i * steps / len(hop)
            body.location.z = z
            body.scale = (1 / math.sqrt(sq), 1 / math.sqrt(sq), sq)
            body.keyframe_insert("location", index=2, frame=f)
            body.keyframe_insert("scale", frame=f)
    for f in range(0, LOOP + 1, 12):
        body.rotation_euler.x = math.sin(f / LOOP * 16 * math.pi) * 0.12
        body.keyframe_insert("rotation_euler", index=0, frame=f + 1)
    cyclic(body)
    return root


def gloupi(base):
    """Goutte d'eau translucide : avance par grands sauts élastiques, antennes qui brillent."""
    root = empty("Gloupi", base)
    body = empty("Gloupi_Corps", (0, 0, 0.7), root)
    water = glass("C_Gloupi", srgb(70, 190, 255))
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=0.7)
    for v in bm.verts:
        if v.co.z > 0:  # pointe de goutte en haut
            k = v.co.z / 0.7
            v.co.x *= 1 - 0.75 * k ** 1.5
            v.co.y *= 1 - 0.75 * k ** 1.5
            v.co.z *= 1 + 0.55 * k
    obj_from_bm("Gloupi_Goutte", bm, water, body)
    core = flat("C_Gloupi_Coeur", srgb(200, 245, 255), emit=2.5)
    sphere("Gloupi_Coeur", 0.22, (0, 0.05, -0.1), core, body)
    eyes(body, 0.05, -0.6, 0.22, 0.15)
    tip = flat("C_Gloupi_Antenne", srgb(170, 240, 255), emit=8)
    for side in (-1, 1):
        cone("Antenne", 0.035, 0.02, 0.6, (side * 0.18, 0, 1.15), water, body, rot=(0, side * -0.45, 0), subsurf=0)
        sphere("Antenne_Bout", 0.09, (side * 0.32, 0, 1.43), tip, body, segments=12)
    aura(root, srgb(80, 220, 255), 1.2, 0.85)
    sparkles(root, srgb(180, 240, 255), 8, 1.05, 1.0)
    # 4 grands sauts par boucle : écrasé au sol, étiré en l'air.
    steps = LOOP // 4
    keys = [(0.62, 1.3, 0.7), (0.9, 0.85, 1.25), (1.9, 0.92, 1.12), (0.9, 0.9, 1.15), (0.62, 1.3, 0.7)]
    for k in range(4):
        for i, (z, sxy, sz) in enumerate(keys):
            f = 1 + k * steps + i * steps / (len(keys) - 1)
            body.location.z = z
            body.scale = (sxy, sxy, sz)
            body.keyframe_insert("location", index=2, frame=f)
            body.keyframe_insert("scale", frame=f)
    cyclic(body)
    return root


def petalou(base):
    """Fleur qui marche : visage au centre, couronne de pétales roses, tige et deux pattes-feuilles."""
    root = empty("Petalou", base)
    hips = empty("Petalou_Hanches", (0, 0, 0.55), root)
    stem = skin("C_Petalou_Tige", srgb(80, 180, 80), srgb(140, 225, 110), dots=5, coat=0.1)
    cone("Tige", 0.16, 0.11, 0.75, (0, 0, 0.32), stem, hips, segments=12)
    sphere("Bassin", 0.22, (0, 0, 0.0), stem, hips, scale=(1.1, 0.9, 0.8), segments=16)
    head = empty("Petalou_Tete", (0, 0, 1.1), hips)
    face = skin("C_Petalou_Visage", srgb(255, 214, 90), srgb(255, 240, 170), dots=10, size=0.22, sss=0.1)
    sphere("Visage", 0.45, (0, 0, 0), face, head, scale=(1, 0.6, 1), segments=24)
    petal = skin("C_Petalou_Petale", srgb(255, 120, 175), srgb(255, 200, 225), dots=6, sss=0.2, coat=0.4)
    petals = []
    for i in range(8):
        a = i / 8 * 2 * math.pi
        p = leaf("Petale", 0.62, 0.48, (math.sin(a) * 0.3, 0.1, math.cos(a) * 0.3), (math.pi / 2 - 0.15, a, 0),
                 petal, head)
        petals.append(p)
    eyes(head, 0.06, -0.26, 0.15, 0.11)
    legs = []
    for side in (-1, 1):
        hip = empty("Hanche", (side * 0.18, 0, 0), hips)
        cone("Jambe", 0.08, 0.07, 0.5, (0, 0, -0.22), stem, hip, segments=10)
        sphere("Pied", 0.13, (0, -0.06, -0.46), stem, hip, scale=(1, 1.5, 0.6), segments=12)
        legs.append(hip)
    for side in (-1, 1):
        leaf("Bras", 0.45, 0.25, (side * 0.15, 0, 0.35), (0, side * 1.2, 0), stem, hips)
    aura(root, srgb(255, 140, 200), 1.25, 1.0)
    sparkles(root, srgb(255, 200, 235), 8, 1.1, 1.3)
    # Marche : jambes en balancier, petit rebond, tête qui se dandine.
    steps = LOOP // 6
    for k in range(6):
        for i, ph in enumerate((0, 0.25, 0.5, 0.75)):
            f = 1 + k * steps + ph * steps
            t = (k + ph) * math.pi
            for j, hip in enumerate(legs):
                hip.rotation_euler.x = math.sin(t + j * math.pi) * 0.55
                hip.keyframe_insert("rotation_euler", index=0, frame=f)
            hips.location.z = 0.55 + abs(math.sin(t)) * 0.08
            hips.keyframe_insert("location", index=2, frame=f)
            head.rotation_euler.y = math.sin(t) * 0.12
            head.keyframe_insert("rotation_euler", index=1, frame=f)
    for o in legs + [hips, head]:
        cyclic(o)
    return root


def caillouc(base):
    """Caillou têtu : bloc arrondi moucheté, sourcils froncés, quatre pattes, se dandine."""
    root = empty("Caillouc", base)
    body = empty("Caillouc_Corps", (0, 0, 0.72), root)
    rock = skin("C_Caillouc", srgb(150, 140, 170), srgb(90, 84, 110), rough=0.85, dots=7, size=0.28, coat=0.0)
    r = ico("Caillouc_Roc", 0.78, (0, 0, 0), rock, body, level=2, jitter=0.1, subsurf=1)
    r.scale = (1.1, 1.0, 0.85)
    mossm = skin("C_Caillouc_Mousse", srgb(90, 196, 80), srgb(170, 240, 120), dots=9, coat=0.0)
    ico("Mousse", 0.42, (0.1, 0.1, 0.52), mossm, body, level=2, jitter=0.15).scale = (1.3, 1.1, 0.45)
    eyes(body, 0.08, -0.68, 0.24, 0.14)
    brow = flat("C_Caillouc_Sourcil", srgb(60, 55, 80))
    for side in (-1, 1):
        cone("Sourcil", 0.06, 0.06, 0.32, (side * 0.24, -0.72, 0.3), brow, body, rot=(0, math.pi / 2, side * -0.35),
                 segments=8)
    feet = []
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        f = sphere("Patte", 0.16, (sx * 0.42, sy * 0.35, -0.62), rock, body, scale=(1, 1.2, 0.8), segments=12)
        feet.append(f)
    aura(root, srgb(255, 190, 110), 1.35, 0.8)
    sparkles(root, srgb(255, 225, 170), 7, 1.2, 1.0)
    steps = LOOP // 8
    for k in range(8):
        for i, ph in enumerate((0, 0.5)):
            f = 1 + k * steps + ph * steps
            side = 1 if (k % 2 == 0) == (i == 0) else -1
            body.rotation_euler.y = side * 0.14
            body.location.z = 0.72 + (0.07 if i == 1 else 0)
            body.keyframe_insert("rotation_euler", index=1, frame=f)
            body.keyframe_insert("location", index=2, frame=f)
            for j, ft in enumerate(feet):
                lift = 0.12 if ((j % 2 == 0) == (side > 0)) and i == 1 else 0
                ft.location.z = -0.62 + lift
                ft.keyframe_insert("location", index=2, frame=f)
    cyclic(body)
    for ft in feet:
        cyclic(ft)
    return root


C = (0, 0, PLAZA_Z)
m = mousselin(C)
walk_path(m, C, 6.0, laps=1, phase=0.0)
g = gloupi(C)
walk_path(g, C, 9.0, laps=1, phase=math.pi * 0.5)
p = petalou(C)
walk_path(p, C, 12.0, laps=1, phase=math.pi)
c = caillouc(C)
walk_path(c, C, 4.0, laps=1, phase=math.pi * 1.5)

# ---------------------------------------------------------------- rendu
scene.frame_start = 1
scene.frame_end = LOOP
scene.render.fps = FPS


def setup_bloom():
    """Halo autour des parties lumineuses (compositeur, nœud Glare en mode Bloom)."""
    try:
        tree = None
        if hasattr(scene, "compositing_node_group"):
            tree = bpy.data.node_groups.get("Bloom_Creatures") or bpy.data.node_groups.new("Bloom_Creatures",
                                                                                        "CompositorNodeTree")
            tree.nodes.clear()
            scene.compositing_node_group = tree
            rl = tree.nodes.new("CompositorNodeRLayers")
            gl = tree.nodes.new("CompositorNodeGlare")
            out = tree.nodes.new("NodeGroupOutput")
            tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        else:
            scene.use_nodes = True
            tree = scene.node_tree
            tree.nodes.clear()
            rl = tree.nodes.new("CompositorNodeRLayers")
            gl = tree.nodes.new("CompositorNodeGlare")
            out = tree.nodes.new("CompositorNodeComposite")
        for attr, val in (("glare_type", "BLOOM"), ("quality", "HIGH")):
            try:
                setattr(gl, attr, val)
            except Exception:
                pass
        for name, val in (("Type", "Bloom"), ("Threshold", 0.9), ("Strength", 0.9), ("Size", 0.6), ("Quality", "High")):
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


bloom = setup_bloom()
print(bloom)

if not bpy.app.background:
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.shading.type = "MATERIAL"

if OUT:
    os.makedirs(OUT, exist_ok=True)
    cam = scene.camera
    shots = {
        "Mousselin": (m, (1.6, -5.2, 1.6)),
        "Gloupi": (g, (1.6, -5.4, 1.8)),
        "Petalou": (p, (1.6, -6.0, 1.6)),
        "Caillouc": (c, (1.8, -5.4, 1.8)),
    }
    saved = (cam.location.copy(), cam.rotation_euler.copy(), cam.data.lens)
    cam.data.lens = 45
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    for name, (root, offset) in shots.items():
        scene.frame_set(20)
        target = root.matrix_world.translation + Vector((0, 0, 0.8))
        # Caméra devant la créature (son avant est -Y local).
        cam.location = target + root.matrix_world.to_3x3() @ Vector((offset[0], offset[1], offset[2]))
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(OUT, f"crea_{name}.png")
        bpy.ops.render.render(write_still=True)
    # Vue de groupe.
    scene.frame_set(30)
    cam.data.lens = 30
    cam.location = (0, -19, 6.5)
    cam.rotation_euler = (Vector((0, 0, 0.8)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, "crea_groupe.png")
    bpy.ops.render.render(write_still=True)
    if VIDEO:
        scene.render.resolution_x = 960
        scene.render.resolution_y = 540
        if hasattr(scene.render.image_settings, "media_type"):
            scene.render.image_settings.media_type = "VIDEO"  # Blender 5
        scene.render.image_settings.file_format = "FFMPEG"
        scene.render.ffmpeg.format = "MPEG4"
        scene.render.ffmpeg.codec = "H264"
        scene.render.ffmpeg.constant_rate_factor = "HIGH"
        scene.render.filepath = os.path.join(OUT, "crea_video.mp4")
        bpy.ops.render.render(animation=True)
        if hasattr(scene.render.image_settings, "media_type"):
            scene.render.image_settings.media_type = "IMAGE"
        scene.render.image_settings.file_format = "PNG"
    cam.location, cam.rotation_euler, cam.data.lens = saved
print("Creatures_Communs OK", len(coll.objects), "objets")
