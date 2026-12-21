"""Module « Lagon » v1 : place en dalles mouchetées, bassin turquoise, blocs et falaises herbues.

Inspiré de l'image de référence de gabin (couleurs vives, petits points sur les plaques).
Se lance DANS un Blender ouvert (via le pont MCP, ou Scripting > Run Script) :
    exec(open(r".../module_lagon.py").read())
ou en arrière-plan :
    blender -b --python module_lagon.py -- <dossier_sortie>
Tout est rangé dans la collection « Module_Lagon » (supprimée et refaite à chaque lancement).
Les objets d'origine de la scène ne sont pas supprimés.
"""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector

random.seed(214)
OUT = None
if "--" in sys.argv:
    OUT = sys.argv[sys.argv.index("--") + 1]
OUT = OUT or globals().get("MODULE_OUT")
scene = bpy.context.scene
COLL_NAME = "Module_Lagon"


def srgb(r, g, b):
    def c(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (c(r), c(g), c(b), 1.0)


# ---------------------------------------------------------------- collection
old = bpy.data.collections.get(COLL_NAME)
if old:
    for o in list(old.all_objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(old)
coll = bpy.data.collections.new(COLL_NAME)
scene.collection.children.link(coll)
for o in scene.objects:
    if o.name.startswith("Cube") and o.type == "MESH" and o.users_collection and coll not in o.users_collection:
        o.hide_set(True)
        o.hide_render = True


# ---------------------------------------------------------------- matériaux
def sock(node, name, kind="RGBA"):
    """Entrée d'un nœud Mix par nom ET type (le nœud a plusieurs entrées « A » / « B »)."""
    for i in node.inputs:
        if i.name == name and i.type == kind and i.enabled:
            return i
    return node.inputs[name]


def mix_out(node):
    for o in node.outputs:
        if o.type == "RGBA" and o.enabled:
            return o
    return node.outputs["Result"]


def speckled(name, base, dark, light, dots=3.2, dot_size=0.2, var=0.08, rough=0.8):
    """Matériau mat aux couleurs vives avec de petits points clairs et sombres (comme les dalles de la référence)."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes, nt.links
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough
    L.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    coord = N.new("ShaderNodeTexCoord")
    info = N.new("ShaderNodeObjectInfo")
    # Variation douce par objet : chaque dalle a une teinte un peu différente.
    var_ramp = N.new("ShaderNodeValToRGB")
    var_ramp.color_ramp.elements[0].color = tuple(min(1, c * (1 - var)) for c in base[:3]) + (1,)
    var_ramp.color_ramp.elements[1].color = tuple(min(1, c * (1 + var)) for c in base[:3]) + (1,)
    L.new(info.outputs["Random"], var_ramp.inputs["Fac"])
    # Taches larges et douces (pierre usée).
    noise = N.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 2.2
    noise.inputs["Detail"].default_value = 4
    L.new(coord.outputs["Object"], noise.inputs["Vector"])
    mix_noise = N.new("ShaderNodeMix")
    mix_noise.data_type = "RGBA"
    mix_noise.blend_type = "MULTIPLY"
    sock(mix_noise, "Factor", "VALUE").default_value = 0.25
    L.new(var_ramp.outputs["Color"], sock(mix_noise, "A"))
    soft = N.new("ShaderNodeValToRGB")
    soft.color_ramp.elements[0].color = (0.8, 0.8, 0.8, 1)
    soft.color_ramp.elements[1].color = (1.15, 1.15, 1.15, 1)
    L.new(noise.outputs["Fac"], soft.inputs["Fac"])
    L.new(soft.outputs["Color"], sock(mix_noise, "B"))
    color = mix_out(mix_noise)
    # Petits points : deux Voronoi seuillés (clairs puis sombres).
    for tint, scale, seed_off in ((light, dots, 0.0), (dark, dots * 0.75, 7.3), (light, dots * 2.2, 3.1)):
        vor = N.new("ShaderNodeTexVoronoi")
        vor.inputs["Scale"].default_value = scale
        vor.inputs["Randomness"].default_value = 1.0
        mapping = N.new("ShaderNodeMapping")
        mapping.inputs["Location"].default_value = (seed_off, seed_off * 0.5, 0)
        L.new(coord.outputs["Object"], mapping.inputs["Vector"])
        L.new(mapping.outputs["Vector"], vor.inputs["Vector"])
        thr = N.new("ShaderNodeMath")
        thr.operation = "LESS_THAN"
        thr.inputs[1].default_value = dot_size
        L.new(vor.outputs["Distance"], thr.inputs[0])
        # Ne garder qu'une partie des cellules (points épars).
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
        L.new(color, sock(mix, "A"))
        sock(mix, "B").default_value = tint
        color = mix_out(mix)
    L.new(color, bsdf.inputs["Base Color"])
    return m


def flat(name, rgb, rough=0.7, emission=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = rgb
    b.inputs["Roughness"].default_value = rough
    if emission:
        b.inputs["Emission Color"].default_value = rgb
        b.inputs["Emission Strength"].default_value = emission
    return m


def water_mat():
    m = bpy.data.materials.get("M_Eau") or bpy.data.materials.new("M_Eau")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes, nt.links
    out = N.new("ShaderNodeOutputMaterial")
    b = N.new("ShaderNodeBsdfPrincipled")
    b.inputs["Base Color"].default_value = srgb(30, 205, 235)
    b.inputs["Roughness"].default_value = 0.05
    b.inputs["Alpha"].default_value = 0.82
    b.inputs["Emission Color"].default_value = srgb(20, 170, 210)
    b.inputs["Emission Strength"].default_value = 0.15
    # Petites vaguelettes.
    wave = N.new("ShaderNodeTexWave")
    wave.inputs["Scale"].default_value = 1.5
    wave.inputs["Distortion"].default_value = 6
    bump = N.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.08
    L.new(wave.outputs["Fac"], bump.inputs["Height"])
    L.new(bump.outputs["Normal"], b.inputs["Normal"])
    L.new(b.outputs["BSDF"], out.inputs["Surface"])
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    return m


# Texture « studs » du kit (choix de gabin) : les matériaux mouchetés deviennent
# des carreaux studs de la même couleur. MODULE_STUDS = False pour revenir aux points.
if globals().get("MODULE_STUDS", True):
    _here = os.path.dirname(os.path.abspath(globals().get("__file__", "")))
    if not os.path.exists(os.path.join(_here, "kit_textures.py")):
        _here = r"C:\Users\gabin\Documents\gaming-news\jeu-roblox\blender"
    _kit_path = os.path.join(_here, "kit_textures.py")
    _kit = {"__file__": _kit_path, "__name__": "kit_textures"}
    exec(open(_kit_path, encoding="utf-8").read(), _kit)

    def speckled(name, base, dark, light, dots=3.2, dot_size=0.2, var=0.08, rough=0.8):  # noqa: F811
        return _kit["studs_material"](name + "_Studs", base, tile=1.0, rough=min(rough, 0.6), linear=True)


# Couleurs vives, proches de la référence.
SLAB_IN = speckled("M_Dalle_Sombre", srgb(84, 80, 150), srgb(50, 46, 104), srgb(136, 132, 206))
SLAB_OUT = speckled("M_Dalle_Claire", srgb(150, 144, 232), srgb(100, 94, 186), srgb(212, 208, 255))
GROUT = flat("M_Joint", srgb(36, 34, 66), 0.95)
CLIFF = speckled("M_Falaise", srgb(136, 120, 214), srgb(96, 82, 168), srgb(190, 180, 245), dots=1.6)
CLIFF_DARK = speckled("M_Falaise_Ombre", srgb(104, 92, 180), srgb(74, 64, 140), srgb(156, 146, 226), dots=1.6)
MOSS = speckled("M_Mousse", srgb(70, 196, 70), srgb(40, 140, 52), srgb(160, 236, 110), dots=2.5, var=0.12)
WATER = water_mat()
BED = flat("M_Fond", srgb(24, 110, 150), 0.9)
LILY = flat("M_Nenuphar", srgb(70, 170, 80))
FLOWER = flat("M_Fleur", srgb(255, 240, 250), 0.5, emission=0.3)
FERN = flat("M_Fougere", srgb(56, 150, 64))


# ---------------------------------------------------------------- formes
def link(obj):
    coll.objects.link(obj)
    return obj


def bevel(obj, width=0.08, segments=2):
    m = obj.modifiers.new("Bevel", "BEVEL")
    m.width = width
    m.segments = segments
    m.limit_method = "ANGLE"
    return obj


def box(name, size, loc, rot=(0, 0, 0), material=None, bev=0.1):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = link(bpy.data.objects.new(name, me))
    o.location = loc
    o.rotation_euler = rot
    if material:
        me.materials.append(material)
    if bev:
        bevel(o, bev)
    return o


def cylinder(name, radius, depth, loc, material, verts=32, bev=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=radius, radius2=radius, depth=depth)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = link(bpy.data.objects.new(name, me))
    o.location = loc
    me.materials.append(material)
    if bev:
        bevel(o, bev)
    return o


def sector(name, r0, r1, a0, a1, h, material, steps=5):
    """Dalle en morceau d'anneau. Dessus et dessous en bandes de quads (un seul polygone
    concave se triangule mal et laissait des trous au rendu)."""
    bm = bmesh.new()
    angles = [a0 + (a1 - a0) * i / steps for i in range(steps + 1)]
    ot = [bm.verts.new((r1 * math.cos(a), r1 * math.sin(a), h)) for a in angles]
    it = [bm.verts.new((r0 * math.cos(a), r0 * math.sin(a), h)) for a in angles]
    ob = [bm.verts.new((r1 * math.cos(a), r1 * math.sin(a), 0)) for a in angles]
    ib = [bm.verts.new((r0 * math.cos(a), r0 * math.sin(a), 0)) for a in angles]
    for i in range(steps):
        j = i + 1
        bm.faces.new((it[i], ot[i], ot[j], it[j]))  # dessus
        bm.faces.new((ib[j], ob[j], ob[i], ib[i]))  # dessous
        bm.faces.new((ot[i], ob[i], ob[j], ot[j]))  # côté extérieur
        bm.faces.new((it[j], ib[j], ib[i], it[i]))  # côté intérieur
    bm.faces.new((it[0], ib[0], ob[0], ot[0]))
    bm.faces.new((ot[-1], ob[-1], ib[-1], it[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = link(bpy.data.objects.new(name, me))
    me.materials.append(material)
    bevel(o, 0.07, 2)
    return o


# ---------------------------------------------------------------- place en dalles
# Anneaux : intérieur sombre (comme le cercle de la référence), extérieur clair.
rings = [(0, 2.6, 1), (2.8, 5.2, 8), (5.4, 7.6, 12), (7.8, 10.2, 16), (10.4, 13.0, 20), (13.2, 16.0, 24), (16.2, 19.2, 28)]
for ri, (r0, r1, count) in enumerate(rings):
    material = SLAB_IN if ri <= 3 else SLAB_OUT
    if count == 1:
        cylinder("Dalle_Centre", r1, 0.35, (0, 0, 0.18), material, verts=24, bev=0.06)
        continue
    offset = random.random()
    gap = 0.12
    for k in range(count):
        mid = (r0 + r1) / 2
        a0 = (k + offset) / count * 2 * math.pi + gap / mid
        a1 = (k + 1 + offset) / count * 2 * math.pi - gap / mid
        o = sector(f"Dalle_{ri}_{k}", r0, r1, a0, a1, 0.35 + random.uniform(-0.04, 0.05), material)
# Cercle gravé entre l'intérieur et l'extérieur.
cylinder("Joint", 19.5, 0.16, (0, 0, 0.0), GROUT, verts=64)
# Bordure en blocs autour de la place.
for k in range(36):
    a0 = k / 36 * 2 * math.pi + 0.006
    a1 = (k + 1) / 36 * 2 * math.pi - 0.006
    o = sector(f"Bordure_{k}", 19.4, 21.4, a0, a1, 0.55, SLAB_OUT, steps=3)
    o.location.z = -0.1

# ---------------------------------------------------------------- bassin
cylinder("Eau", 60, 0.1, (0, 0, -0.35), WATER, verts=96)
cylinder("Fond", 60, 0.2, (0, 0, -2.6), BED, verts=64)

# Blocs de pierre posés dans l'eau, certains moussus.
for i in range(18):
    a = random.uniform(0, 2 * math.pi)
    d = random.uniform(24, 36)
    s = random.uniform(1.2, 2.8)
    hz = random.uniform(1.4, 2.6)
    rot = (random.uniform(-0.15, 0.15), random.uniform(-0.15, 0.15), random.uniform(0, 3))
    loc = (d * math.cos(a), d * math.sin(a), -1.4 + hz / 2)
    box("Bloc", (s, s * random.uniform(0.8, 1.2), hz), loc, rot, random.choice([CLIFF, CLIFF_DARK]), 0.12)
    if random.random() < 0.6:
        top = Vector(loc) + Vector((0, 0, hz / 2 + 0.06))
        box("Bloc_Mousse", (s * 0.92, s * 0.85, 0.18), top, rot, MOSS, 0.06)

# Nénuphars avec fleurs blanches.
for i in range(40):
    a = random.uniform(0, 2 * math.pi)
    d = random.uniform(22, 40)
    p = (d * math.cos(a), d * math.sin(a), -0.28)
    r = random.uniform(0.35, 0.75)
    cylinder("Nenuphar", r, 0.04, p, LILY, verts=10)
    if random.random() < 0.35:
        cylinder("Fleur", r * 0.3, 0.18, (p[0], p[1], -0.16), FLOWER, verts=6)


# ---------------------------------------------------------------- falaises
def cliff_cluster(x, y, base_rot, height, width):
    """Bloc de falaise large et en terrasses, mousse épaisse qui déborde sur le dessus."""
    z = -2.0
    for level in range(random.randint(1, 3)):
        w = width * random.uniform(0.85, 1.1) * (1 - level * 0.2)
        h = height * random.uniform(0.4, 0.6)
        ox, oy = random.uniform(-1.5, 1.5), random.uniform(-1.5, 1.5)
        rot = (random.uniform(-0.04, 0.04), random.uniform(-0.04, 0.04), base_rot + random.uniform(-0.35, 0.35))
        loc = (x + ox, y + oy, z + h / 2)
        box("Falaise", (w, w * random.uniform(0.6, 0.9), h), loc, rot, random.choice([CLIFF, CLIFF, CLIFF_DARK]), 0.22)
        box("Falaise_Mousse", (w * 1.05, w * 0.95 * 0.75, 0.7), (loc[0], loc[1], z + h + 0.1), rot, MOSS, 0.25)
        # Touffes de mousse qui pendent sur les côtés.
        for _ in range(random.randint(0, 2)):
            side = random.uniform(-0.4, 0.4) * w
            box("Mousse_Touffe", (random.uniform(1, 2.2), 0.5, random.uniform(0.8, 1.6)),
                (loc[0] + side * math.cos(rot[2]), loc[1] + side * math.sin(rot[2]), z + h - 0.4), rot, MOSS, 0.15)
        z += h - 0.4


# Première rangée : terrasses basses au bord de l'eau ; seconde : grandes falaises au fond.
for i in range(30):
    a = i / 30 * 2 * math.pi + random.uniform(-0.04, 0.04)
    d = random.uniform(43, 47)
    cliff_cluster(math.cos(a) * d, math.sin(a) * d, a + math.pi / 2, random.uniform(5, 9), random.uniform(10, 15))
for i in range(22):
    a = i / 22 * 2 * math.pi + 0.07
    cliff_cluster(58 * math.cos(a), 58 * math.sin(a), a + math.pi / 2, random.uniform(16, 26), random.uniform(15, 20))

# Fougères (petits bouquets de lames) au bord de la place et sur les falaises.
for i in range(26):
    a = random.uniform(0, 2 * math.pi)
    d = random.uniform(20.8, 22)
    base = Vector((d * math.cos(a), d * math.sin(a), 0.3))
    for j in range(5):
        ang = j / 5 * 2 * math.pi
        box("Fougere", (0.25, 1.4, 0.08), base + Vector((math.cos(ang) * 0.5, math.sin(ang) * 0.5, 0.25)),
            (0.6, 0, ang + math.pi / 2), FERN, 0)

# ---------------------------------------------------------------- lumière, ciel, caméra
world = bpy.data.worlds.get("Ciel_Lagon") or bpy.data.worlds.new("Ciel_Lagon")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = srgb(150, 170, 235)
bg.inputs["Strength"].default_value = 1.0

sun_data = bpy.data.lights.new("Soleil_Lagon", "SUN")
sun_data.energy = 3.5
sun_data.color = srgb(255, 242, 232)[:3]
sun_data.angle = math.radians(6)
sun = link(bpy.data.objects.new("Soleil_Lagon", sun_data))
sun.rotation_euler = (math.radians(48), math.radians(8), math.radians(35))

cam_data = bpy.data.cameras.new("Cam_Lagon")
cam_data.lens = 24
cam = link(bpy.data.objects.new("Cam_Lagon", cam_data))
cam.location = (0, -17, 7.5)
cam.rotation_euler = (Vector((0, 20, 1)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = cam

for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = engine
        break
    except Exception:
        pass
try:
    scene.eevee.use_shadows = True
    scene.eevee.use_raytracing = True
except Exception:
    pass
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.render.resolution_x = 1280
scene.render.resolution_y = 720

# Vue 3D en mode « Material » pour voir les couleurs tout de suite.
if not bpy.app.background:
    for window in bpy.context.window_manager.windows:
        for area in window.screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.shading.type = "MATERIAL"

if OUT:
    os.makedirs(OUT, exist_ok=True)
    scene.render.filepath = os.path.join(OUT, "module_lagon_v1.png")
    bpy.ops.render.render(write_still=True)
    cam.location = (14, -36, 20)
    cam.rotation_euler = (Vector((0, 0, -2)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, "module_lagon_v1_haut.png")
    bpy.ops.render.render(write_still=True)
    cam.location = (0, -17, 7.5)
    cam.rotation_euler = (Vector((0, 20, 1)) - cam.location).to_track_quat("-Z", "Y").to_euler()
print("Module_Lagon OK", len(coll.objects), "objets")
