"""Dragon v2 « Nocturne » : gros dragon massif et détaillé, texture studs (demande de gabin).

Méthode : un squelette de points reliés, chaque point avec une épaisseur, habillé
par le modificateur « Skin » puis lissé (Subdivision). Ça donne une silhouette
nette et charnue, comme les monstres des jeux Roblox récents, au lieu des boules
collées de la v1. Le ventre, le masque du visage et le dessous de la gueule
reçoivent une couleur claire selon la position des faces.

Original : dragon bleu nuit au masque clair, cornes et croissant de lune dorés,
yeux cyan, épines dorées, bracelets d'or aux poignets, grandes ailes de chauve-souris.

    blender -b --python module_lagon.py --python dragon_v2.py -- <dossier> [video]
ou dans un Blender ouvert : exec(open(".../dragon_v2.py", encoding="utf-8").read(), {"__file__": ...})
Tout est rangé dans la collection « Dragon_V2 » (refaite à chaque lancement).
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

OUT = None
VIDEO = False
if "--" in sys.argv:
    args = sys.argv[sys.argv.index("--") + 1 :]
    OUT = args[0] if args else None
    VIDEO = "video" in args
OUT = OUT or globals().get("DRAGON_OUT")
scene = bpy.context.scene
COLL = "Dragon_V2"
GROUND = 0.38  # dessus des dalles du module Lagon

HERE = os.path.dirname(os.path.abspath(globals().get("__file__", "")))
if not os.path.exists(os.path.join(HERE, "kit_textures.py")):
    HERE = r"C:\Users\gabin\Documents\gaming-news\jeu-roblox\blender"
_kit = {"__file__": os.path.join(HERE, "kit_textures.py"), "__name__": "kit_textures"}
exec(open(_kit["__file__"], encoding="utf-8").read(), _kit)
studs = _kit["studs_material"]
srgb = _kit["srgb"]

# ---------------------------------------------------------------- collection
old = bpy.data.collections.get(COLL)
if old:
    for o in list(old.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(old)
coll = bpy.data.collections.new(COLL)
scene.collection.children.link(coll)


# ---------------------------------------------------------------- matériaux
def flat(name, color, rough=0.4, emit=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = srgb(*color)
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = srgb(*color)
        b.inputs["Emission Strength"].default_value = emit
    return m


BODY = studs("D2_Corps", (38, 46, 112), tile=0.28, rough=0.5, variation=0.08)
PALE = studs("D2_Masque", (228, 234, 250), tile=0.28, rough=0.5, variation=0.05)
GOLD = studs("D2_Or", (250, 196, 46), tile=0.22, rough=0.35, variation=0.05)
WINGM = studs("D2_Membrane", (92, 98, 196), tile=0.35, rough=0.55, variation=0.06)
EYE = flat("D2_Oeil", (90, 225, 255), emit=2.2)
PUPIL = flat("D2_Pupille", (10, 20, 40), 0.3)
MOUTH = flat("D2_Gueule", (110, 26, 60), 0.6)
TONGUE = flat("D2_Langue", (90, 200, 255), 0.3, emit=0.6)
TOOTH = flat("D2_Dent", (250, 250, 245), 0.3)
DARK = flat("D2_Sombre", (18, 20, 45), 0.6)


# ---------------------------------------------------------------- outils
def link(o, parent=None):
    coll.objects.link(o)
    if parent:
        o.parent = parent
    return o


def empty(name, loc, parent=None, rot=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    e.location = loc
    e.rotation_euler = rot
    e.empty_display_size = 0.3
    return link(e, parent)


def skin_object(name, points, edges, root=0, subsurf=2, parent=None):
    """points : [(x, y, z, rayon)], edges : [(i, j)] -> objet lisse et charnu."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([p[:3] for p in points], edges, [])
    o = link(bpy.data.objects.new(name, me), parent)
    mod = o.modifiers.new("Peau", "SKIN")
    if not me.skin_vertices:
        me.skin_vertices.new()
    mod.use_smooth_shade = True
    for i, p in enumerate(points):
        v = me.skin_vertices[0].data[i]
        r = p[3]
        v.radius = (r, r) if isinstance(r, (int, float)) else r
        v.use_root = i == root
    sub = o.modifiers.new("Lisse", "SUBSURF")
    sub.levels = subsurf
    sub.render_levels = subsurf
    return o


def bake(o):
    """Applique les modificateurs (pour colorier les faces selon leur position)."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    old_me = o.data
    o.data = me
    bpy.data.meshes.remove(old_me)
    for p in me.polygons:
        p.use_smooth = True
    return o


def mesh_obj(name, verts, faces, mat, parent=None, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.validate()
    o = link(bpy.data.objects.new(name, me), parent)
    o.data.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = smooth
    return o


def ellipsoid(name, loc, scale, mat, parent=None, rot=(0, 0, 0), seg=20):
    me = bpy.data.meshes.new(name)
    import bmesh

    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1.0)
    bm.to_mesh(me)
    bm.free()
    o = link(bpy.data.objects.new(name, me), parent)
    o.location = loc
    o.scale = scale
    o.rotation_euler = rot
    o.data.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    return o


def horn(name, base, direction, length, radius, bend, mat, parent=None, pieces=7):
    """Corne / griffe / épine courbe : tronc de cône qui s'affine et se courbe."""
    import bmesh

    d = Vector(direction).normalized()
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 1e-3:
        side = Vector((1, 0, 0))
    side.normalize()
    up = side.cross(d).normalized()
    bm = bmesh.new()
    rings = []
    seg = 10
    pos = Vector(base)
    cur = d.copy()
    step = length / pieces
    for k in range(pieces + 1):
        t = k / pieces
        r = radius * (1 - t) ** 0.9 + 0.004
        n_side = cur.cross(up).normalized()
        n_up = n_side.cross(cur).normalized()
        ring = [bm.verts.new(pos + (n_side * math.cos(a) + n_up * math.sin(a)) * r)
                for a in (i / seg * 2 * math.pi for i in range(seg))]
        rings.append(ring)
        cur = (Matrix.Rotation(bend / pieces, 3, n_side) @ cur).normalized()
        pos = pos + cur * step
    for a, b in zip(rings, rings[1:]):
        for i in range(seg):
            bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    tip = bm.verts.new(pos)
    for i in range(seg):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % seg], tip))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = link(bpy.data.objects.new(name, me), parent)
    o.data.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    return o


def torus(name, loc, major, minor, mat, parent=None, rot=(0, 0, 0), scale=(1, 1, 1)):
    import bmesh

    bm = bmesh.new()
    seg_a, seg_b = 32, 10
    rings = []
    for i in range(seg_a):
        a = i / seg_a * 2 * math.pi
        ring = []
        for j in range(seg_b):
            b = j / seg_b * 2 * math.pi
            r = major + minor * math.cos(b)
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), minor * math.sin(b))))
        rings.append(ring)
    for i in range(seg_a):
        for j in range(seg_b):
            a, b = rings[i], rings[(i + 1) % seg_a]
            bm.faces.new((a[j], b[j], b[(j + 1) % seg_b], a[(j + 1) % seg_b]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = link(bpy.data.objects.new(name, me), parent)
    o.location = loc
    o.rotation_euler = rot
    o.scale = scale
    o.data.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    return o


# ---------------------------------------------------------------- corps
root = empty("DragonV2", (0, 0, GROUND))
body_e = empty("Corps", (0, 0, 0), root)

# Squelette : queue -> dos -> poitrine -> cou -> tête -> museau, + mâchoire et pattes.
P = [
    (0, 7.4, 0.55, 0.10),  # 0 bout de queue
    (0, 6.3, 0.62, 0.26),  # 1
    (0, 5.1, 0.85, 0.45),  # 2
    (0, 3.9, 1.25, 0.70),  # 3
    (0, 2.6, 1.95, 1.05),  # 4 hanches
    (0, 1.3, 2.45, 1.25),  # 5 ventre
    (0, 0.1, 2.95, 1.30),  # 6 poitrine
    (0, -0.55, 3.75, 0.92),  # 7 base du cou
    (0, -0.85, 4.55, 0.68),  # 8 cou
    (0, -1.0, 5.25, 0.60),  # 9 haut du cou
    (0, -1.25, 5.70, (0.68, 0.62)),  # 10 crâne
    (0, -1.95, 5.80, (0.58, 0.50)),  # 11 front / yeux
    (0, -2.65, 5.62, (0.44, 0.36)),  # 12 museau
    (0, -3.15, 5.52, (0.34, 0.30)),  # 13 bout du nez
    (0, -1.45, 5.25, (0.50, 0.42)),  # 14 mâchoire arrière
    (0, -2.15, 4.92, (0.38, 0.28)),  # 15 mâchoire
    (0, -2.80, 4.70, (0.28, 0.20)),  # 16 menton
]
E = [(i, i + 1) for i in range(13)] + [(10, 14), (14, 15), (15, 16)]
for side in (-1, 1):
    b = len(P)
    # Patte avant : épaule, coude, poignet, main.
    P += [
        (side * 0.95, -0.15, 2.85, 0.70),
        (side * 1.45, -0.45, 1.75, 0.52),
        (side * 1.45, -0.70, 0.55, 0.40),
        (side * 1.45, -1.15, 0.28, (0.46, 0.30)),
    ]
    E += [(6, b), (b, b + 1), (b + 1, b + 2), (b + 2, b + 3)]
    b = len(P)
    # Patte arrière : hanche, genou, cheville, pied.
    P += [
        (side * 1.05, 2.4, 1.85, 0.85),
        (side * 1.55, 1.55, 1.05, 0.62),
        (side * 1.45, 2.25, 0.42, 0.34),
        (side * 1.45, 1.70, 0.26, (0.48, 0.30)),
    ]
    E += [(4, b), (b, b + 1), (b + 1, b + 2), (b + 2, b + 3)]

body = skin_object("Corps_Peau", P, E, root=6, parent=body_e)
bake(body)
body.data.materials.append(BODY)
body.data.materials.append(PALE)
# Faces claires : ventre et poitrail, masque du museau, dessous de la mâchoire.
for p in body.data.polygons:
    c, n = p.center, p.normal
    belly = n.z < -0.25 and abs(c.x) < 0.7 and 0.9 < c.z < 3.2 and -0.6 < c.y < 3.6
    chest = n.y < -0.45 and abs(c.x) < 0.75 and 1.2 < c.z < 4.6 and c.y < 0.6
    muzzle = c.y < -2.35 and c.z < 5.55
    jaw = c.y < -1.3 and c.z < 5.05 and n.z < 0.2
    if belly or chest or muzzle or jaw:
        p.material_index = 1

# Intérieur de la gueule, langue, dents.
ellipsoid("Gueule", (0, -2.2, 5.2), (0.34, 0.75, 0.2), MOUTH, body_e, rot=(0.3, 0, 0))
ellipsoid("Langue", (0, -2.35, 5.1), (0.17, 0.4, 0.06), TONGUE, body_e, rot=(0.35, 0, 0))
for side in (-1, 1):
    for k, (y, z) in enumerate(((-2.45, 5.27), (-2.75, 5.22), (-3.0, 5.2))):
        horn("Dent", (side * (0.2 - k * 0.03), y, z + 0.04), (0, -0.1, -1), 0.22 - k * 0.03, 0.06, 0.2, TOOTH, body_e, 4)
    for k, (y, z) in enumerate(((-2.25, 4.98), (-2.55, 4.86))):
        horn("Croc", (side * 0.17, y, z - 0.03), (0, 0.15, 1), 0.2, 0.055, -0.2, TOOTH, body_e, 4)

# Yeux en amande lumineux + pupille fendue + sourcils sombres (regard fâché).
for side in (-1, 1):
    ellipsoid("Oeil", (side * 0.5, -2.15, 5.88), (0.08, 0.2, 0.11), EYE, body_e, rot=(0.15, side * -0.5, side * 0.35))
    ellipsoid("Pupille", (side * 0.56, -2.17, 5.86), (0.03, 0.06, 0.09), PUPIL, body_e, rot=(0.15, side * -0.5, side * 0.35))
    # Sourcil épais penché vers le museau : regard fâché.
    ellipsoid("Sourcil", (side * 0.43, -2.15, 6.04), (0.09, 0.28, 0.06), DARK, body_e, rot=(-0.35, side * 0.35, side * 0.4))
    ellipsoid("Narine", (side * 0.14, -3.38, 5.7), (0.06, 0.05, 0.04), DARK, body_e)

# Cornes dorées qui partent en arrière + petites cornes de joue.
for side in (-1, 1):
    horn("Corne", (side * 0.38, -1.2, 6.1), (side * 0.35, 1, 0.55), 1.9, 0.22, -0.9, GOLD, body_e)
    horn("Corne_Joue", (side * 0.5, -1.3, 5.3), (side * 1, 0.8, -0.1), 0.7, 0.12, 0.4, GOLD, body_e, 5)
# Croissant de lune doré sur le front (couronne de Nocturne).
import bmesh  # noqa: E402

bm = bmesh.new()
outer = [(math.cos(-2.4 + k / 16 * 4.8) * 0.5, math.sin(-2.4 + k / 16 * 4.8) * 0.5) for k in range(17)]
inner = [(math.cos(-2.1 + k / 16 * 4.2) * 0.3 + 0.0, math.sin(-2.1 + k / 16 * 4.2) * 0.3 + 0.14) for k in range(17)]
vo = [bm.verts.new((x, 0, z)) for x, z in outer]
vi = [bm.verts.new((x, 0, z)) for x, z in inner]
for k in range(16):
    bm.faces.new((vo[k], vo[k + 1], vi[k + 1], vi[k]))
me = bpy.data.meshes.new("Croissant")
bm.to_mesh(me)
bm.free()
crescent = link(bpy.data.objects.new("Croissant", me), body_e)
crescent.data.materials.append(GOLD)
crescent.location = (0, -1.75, 6.32)
crescent.rotation_euler = (-0.25, 0, math.pi)
crescent.modifiers.new("Epaisseur", "SOLIDIFY").thickness = 0.12
crescent.modifiers.new("Lisse", "SUBSURF").levels = 1

# Épines dorées le long du dos et de la queue.
spine = [P[i] for i in (9, 8, 7, 6, 5, 4, 3, 2, 1)]
for k, (x, y, z, r) in enumerate(spine):
    rr = r if isinstance(r, (int, float)) else r[0]
    size = 0.75 - k * 0.06
    for f in (0.0, 0.5):
        if k == len(spine) - 1 and f:
            continue
        nx = spine[min(k + 1, len(spine) - 1)]
        py = y + (nx[1] - y) * f
        pz = z + (nx[2] - z) * f
        prr = rr + ((nx[3] if isinstance(nx[3], (int, float)) else nx[3][0]) - rr) * f
        sp = horn("Epine", (0, py, pz + prr * 0.85), (0, 0.55, 1), size * (0.8 if f else 1), 0.2, -0.5, GOLD, body_e, 5)
        sp.scale = (0.45, 1, 1)
# Pointe de queue en fer de lance doré.
horn("Queue_Pointe", (0, 7.35, 0.56), (0, 1, 0.15), 0.9, 0.3, 0.2, GOLD, body_e, 5)

# Griffes et bracelets d'or.
for side in (-1, 1):
    for fy, fz, back in ((-1.15, 0.28, False), (1.70, 0.26, True)):
        for k in (-1, 0, 1):
            horn("Griffe", (side * 1.45 + k * 0.22, fy - (0.32 if not back else 0.3), fz - 0.05),
                 (k * 0.15, -1, -0.25), 0.32, 0.1, 0.5, TOOTH, body_e, 5)
    torus("Bracelet", (side * 1.45, -0.62, 0.85), 0.43, 0.11, GOLD, body_e, rot=(0.15, 0, 0), scale=(1, 1, 1.4))
    torus("Bracelet_Arriere", (side * 1.47, 2.2, 0.72), 0.37, 0.09, GOLD, body_e, rot=(-0.3, 0, 0))

# ---------------------------------------------------------------- ailes
wings = []
for side in (-1, 1):
    sh = empty("Epaule_Aile", (side * 0.75, 0.6, 3.55), body_e)
    pts = [
        (0, 0, 0, 0.26),  # 0 attache
        (side * 1.5, 0.3, 1.4, 0.19),  # 1 coude
        (side * 3.0, 0.1, 2.5, 0.14),  # 2 poignet
        (side * 5.6, 0.7, 3.0, 0.05),  # 3 doigt 1
        (side * 5.2, 1.9, 1.3, 0.05),  # 4 doigt 2
        (side * 4.0, 2.6, 0.0, 0.05),  # 5 doigt 3
        (side * 2.4, 0.2, 3.2, 0.07),  # 6 griffe du pouce
    ]
    bones = skin_object("Aile_Os", pts, [(0, 1), (1, 2), (2, 3), (2, 4), (2, 5), (2, 6)], root=0, subsurf=1, parent=sh)
    bones.data.materials.append(BODY)
    horn("Aile_Griffe", Vector(pts[6][:3]), (side * 0.2, -0.3, 1), 0.4, 0.1, 0.6, GOLD, sh, 4)
    # Membrane : bord festonné entre les doigts, jusqu'au flanc.
    W = [
        (0, 0, 0),
        (side * 1.5, 0.3, 1.4),
        (side * 3.0, 0.1, 2.5),
        (side * 5.6, 0.7, 3.0),
        (side * 4.9, 1.25, 2.0),
        (side * 5.2, 1.9, 1.3),
        (side * 4.3, 2.15, 0.65),
        (side * 4.0, 2.6, 0.0),
        (side * 2.6, 2.4, -0.35),
        (side * 0.2, 2.3, -0.6),
    ]
    faces = [(2, 3, 4), (2, 4, 5), (2, 5, 6), (2, 6, 7), (1, 2, 7), (1, 7, 8), (0, 1, 8), (0, 8, 9)]
    if side < 0:
        faces = [tuple(reversed(f)) for f in faces]
    mem = mesh_obj("Aile_Membrane", W, faces, WINGM, sh)
    sol = mem.modifiers.new("Epaisseur", "SOLIDIFY")
    sol.thickness = 0.07
    sub = mem.modifiers.new("Lisse", "SUBSURF")
    sub.levels = 2
    sub.render_levels = 2
    wings.append((side, sh))

# ---------------------------------------------------------------- animation (repos menaçant)
LOOP = 96
for f in range(1, LOOP + 1, 4):
    t = (f - 1) / LOOP * 2 * math.pi
    body_e.location = (0, 0, 0.06 * math.sin(t * 2))
    body_e.keyframe_insert("location", frame=f)
    for side, sh in wings:
        sh.rotation_euler = (0.1 * math.sin(t * 2), side * (0.15 * math.sin(t * 2 + 0.6)), 0)
        sh.keyframe_insert("rotation_euler", frame=f)

# Petite lueur cyan autour des yeux.
light = bpy.data.lights.new("D2_Lueur", "POINT")
light.color = (0.55, 0.9, 1.0)
light.energy = 120
light.shadow_soft_size = 0.5
lo = link(bpy.data.objects.new("D2_Lueur", light), body_e)
lo.location = (0, -2.6, 6.1)

for o in coll.objects:
    if o.parent is None and o is not root:
        o.parent = root
print("Dragon_V2 OK", len(coll.objects), "objets")

# ---------------------------------------------------------------- rendus
if OUT:
    os.makedirs(OUT, exist_ok=True)
    scene.view_settings.view_transform = "Standard"
    cam = scene.camera
    if cam is None:
        cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
        scene.collection.objects.link(cam)
        scene.camera = cam
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.frame_set(1)
    for name, loc, target, lens in (
        ("dragon_v2_joueur", (2.5, -11.5, 1.9), (0, -0.8, 3.6), 26),
        ("dragon_v2_trois_quarts", (-9, -9, 4.5), (0, 0.5, 3.2), 30),
        ("dragon_v2_profil", (13, -1.0, 3.5), (0, 0.6, 3.0), 30),
        ("dragon_v2_tete", (2.2, -6.5, 6.4), (0, -2.2, 5.6), 40),
    ):
        cam.data.lens = lens
        cam.location = Vector(loc) + Vector((0, 0, GROUND))
        cam.rotation_euler = (Vector(target) + Vector((0, 0, GROUND)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(OUT, name + ".png")
        bpy.ops.render.render(write_still=True)
