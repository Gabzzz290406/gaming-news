"""Décor d'essai du style « low-poly pastel » : dalles en cercles, falaises herbues, eau turquoise.
Lancer : blender -b --python style_test.py -- <dossier_sortie>"""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.dirname(__file__)
os.makedirs(out, exist_ok=True)
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def srgb(r, g, b):
    def c(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return (c(r), c(g), c(b))


def mat(name, rgb, rough=0.85, alpha=1.0, grain=0.0):
    """Matériau mat ; grain > 0 ajoute de légères taches (pierre usée)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    b = nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
    if grain > 0:
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 1.6
        noise.inputs["Detail"].default_value = 3
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = (*[v * (1 - grain) for v in rgb], 1)
        ramp.color_ramp.elements[1].color = (*[min(1, v * (1 + grain)) for v in rgb], 1)
        links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
        links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = (*rgb, 1)
    return m


STONES = [mat(f"Stone{i}", srgb(*c), grain=0.12) for i, c in enumerate([
    (150, 150, 196), (140, 140, 188), (158, 156, 204), (132, 134, 180), (146, 146, 192)])]
GROUT = mat("Grout", srgb(52, 50, 88))
CLIFF = [mat(f"Cliff{i}", srgb(*c), grain=0.1) for i, c in enumerate([(122, 118, 168), (112, 108, 158), (132, 126, 176)])]
GRASS = [mat(f"Grass{i}", srgb(*c)) for i, c in enumerate([(96, 170, 92), (110, 182, 98), (86, 158, 86)])]
WATER = mat("Water", srgb(90, 215, 225), rough=0.08, alpha=0.85)


def bevel(obj, width=0.05):
    m = obj.modifiers.new("Bevel", "BEVEL")
    m.width = width
    m.segments = 1
    m.limit_method = "ANGLE"


def sector(name, r0, r1, a0, a1, h, steps=4):
    """Dalle en forme de morceau d'anneau, épaisseur h."""
    bm = bmesh.new()
    pts = []
    for i in range(steps + 1):
        a = a0 + (a1 - a0) * i / steps
        pts.append((r1 * math.cos(a), r1 * math.sin(a)))
    for i in range(steps, -1, -1):
        a = a0 + (a1 - a0) * i / steps
        pts.append((r0 * math.cos(a), r0 * math.sin(a)))
    top = [bm.verts.new((x, y, h)) for x, y in pts]
    bottom = [bm.verts.new((x, y, 0)) for x, y in pts]
    bm.faces.new(top)
    bm.faces.new(list(reversed(bottom)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((top[i], top[j], bottom[j], bottom[i]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    return obj


def box(name, size, loc, rot_z=0.0, material=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=(0, 0, rot_z))
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if material:
        o.data.materials.append(material)
    return o


# Dalles en cercles concentriques.
rings = [(0, 3.1, 1), (3.4, 6.3, 10), (6.6, 9.7, 16), (10.0, 13.3, 22), (13.6, 17.1, 28), (17.4, 21.1, 34)]
for ri, (r0, r1, count) in enumerate(rings):
    if count == 1:
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=r1, depth=0.4, location=(0, 0, 0.2))
        o = bpy.context.active_object
        o.data.materials.append(random.choice(STONES))
        bevel(o, 0.08)
        continue
    offset = random.random()
    for k in range(count):
        gap = 0.16 / ((r0 + r1) / 2)
        a0 = (k + offset) / count * 2 * math.pi + gap
        a1 = (k + 1 + offset) / count * 2 * math.pi - gap
        h = 0.4 + random.uniform(-0.05, 0.06)
        o = sector(f"Slab_{ri}_{k}", r0, r1, a0, a1, h)
        o.data.materials.append(random.choice(STONES))
        o.rotation_euler = (random.uniform(-0.012, 0.012), random.uniform(-0.012, 0.012), 0)
        bevel(o, 0.09)
bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=21.4, depth=0.3, location=(0, 0, 0.05))
bpy.context.active_object.data.materials.append(GROUT)

# Eau turquoise autour de la place.
bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, -0.6))
bpy.context.active_object.data.materials.append(WATER)
bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, -2.5))
bpy.context.active_object.data.materials.append(mat("Bed", srgb(60, 120, 150)))

# Pierres qui dépassent de l'eau.
for i in range(14):
    a = random.uniform(0, 2 * math.pi)
    d = random.uniform(24, 34)
    s = random.uniform(0.8, 2.2)
    hz = random.uniform(0.6, 1.4)
    rot = random.uniform(0, 3)
    o = box("Stepping", (s, s * random.uniform(0.8, 1.3), hz), (d * math.cos(a), d * math.sin(a), -0.3), rot,
            random.choice(CLIFF))
    bevel(o, 0.08)
    if random.random() < 0.5:
        box("Moss", (s * 0.9, s * 0.8, 0.15), (d * math.cos(a), d * math.sin(a), hz / 2 - 0.25), rot,
            random.choice(GRASS))

# Falaises en blocs empilés avec de l'herbe dessus : la map est fermée.
def cliff_cluster(x, y, base_rot, height):
    for level in range(random.randint(2, 3)):
        w = random.uniform(4.5, 8.5) * (1 - level * 0.18)
        h = height * random.uniform(0.35, 0.55)
        z = sum([0]) + level * height * 0.42
        ox, oy = random.uniform(-1.5, 1.5), random.uniform(-1.5, 1.5)
        rot = base_rot + random.uniform(-0.5, 0.5)
        o = box("Cliff", (w, w * random.uniform(0.75, 1.2), h), (x + ox, y + oy, z + h / 2 - 1), rot,
                random.choice(CLIFF))
        o.rotation_euler.x = random.uniform(-0.06, 0.06)
        o.rotation_euler.y = random.uniform(-0.06, 0.06)
        bevel(o, 0.14)
        g = box("CliffGrass", (w * 1.05, w * 1.0, 0.45), (x + ox, y + oy, z + h - 0.95), rot, random.choice(GRASS))
        g.rotation_euler.x, g.rotation_euler.y = o.rotation_euler.x, o.rotation_euler.y
        bevel(g, 0.12)


for i in range(40):
    a = i / 40 * 2 * math.pi + random.uniform(-0.04, 0.04)
    d = random.uniform(40, 45)
    cliff_cluster(d * math.cos(a), d * math.sin(a), a, random.uniform(12, 22))
for i in range(26):
    a = i / 26 * 2 * math.pi
    cliff_cluster(52 * math.cos(a), 52 * math.sin(a), a, random.uniform(24, 34))
# Petits rochers au pied des falaises.
for i in range(30):
    a = random.uniform(0, 2 * math.pi)
    d = random.uniform(36, 39)
    s_ = random.uniform(1.2, 2.6)
    o = box("Rock", (s_, s_ * 0.9, s_ * 0.8), (d * math.cos(a), d * math.sin(a), -0.2), random.uniform(0, 3),
            random.choice(CLIFF))
    bevel(o, 0.1)
# Nénuphars.
LILY = mat("Lily", srgb(110, 190, 100))
for i in range(30):
    a = random.uniform(0, 2 * math.pi)
    d = random.uniform(23, 36)
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=random.uniform(0.4, 0.8), depth=0.05,
                                        location=(d * math.cos(a), d * math.sin(a), -0.55))
    bpy.context.active_object.data.materials.append(LILY)

# Lumière douce et ciel pastel.
world = bpy.data.worlds.new("Sky")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (*srgb(170, 190, 235), 1)
bg.inputs["Strength"].default_value = 1.1
bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), math.radians(10), math.radians(30)))
sun = bpy.context.active_object.data
sun.energy = 3.2
sun.color = srgb(255, 245, 235)
sun.angle = math.radians(8)

bpy.ops.object.camera_add(location=(0, -46, 26))
cam = bpy.context.active_object
cam.rotation_euler = (Vector((0, 0, -2)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 26
scene.camera = cam

try:
    scene.eevee.use_shadows = True
    scene.eevee.use_raytracing = True
    scene.eevee.fast_gi_method = "GLOBAL_ILLUMINATION"
except Exception:
    pass
for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = engine
        break
    except Exception:
        pass
scene.render.resolution_x = 1280
scene.render.resolution_y = 720
scene.view_settings.view_transform = "Standard"
scene.render.filepath = os.path.join(out, "style_test.png")
bpy.ops.render.render(write_still=True)

cam.location = (4, -14, 7)
cam.rotation_euler = (Vector((0, -2, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = os.path.join(out, "style_test_dalles.png")
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, "style_test.blend"))
print("OK")
