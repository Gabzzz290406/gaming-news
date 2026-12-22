"""Les 5 créatures de zone (lot 1) avec les vraies textures de Roblox Studio.

Les formes et couleurs sont lues dans le code du jeu (ZoneCreatureModels.luau,
Creatures.luau, Zones.luau) : rien n'est recopié ici, donc Blender suit le jeu.
Les textures viennent de kit_textures.py (plots et relief du Plastic de Roblox).

Dans le Blender ouvert : lancer le script. Il refait la collection
« Creatures_Zones » et ne touche à rien d'autre dans la scène.
En arrière-plan, il rend une image par créature et une image du groupe :
    blender -b --factory-startup --python creatures_zones.py -- <dossier_sortie>
"""

import math
import os
import re
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

NAMES = ("Perlouche", "Scorillon", "Flocouette", "Voltaupe", "Plumousse")
COLL = "Creatures_Zones"
STUD = 0.3  # taille d'un plot, comme sur le dragon : plus petit que sur les murs
ORIGIN = (0, -40, 0)  # à l'écart du module Lagon
SPACING = 6

HERE = os.path.dirname(os.path.abspath(globals().get("__file__", "")))
if not os.path.exists(os.path.join(HERE, "kit_textures.py")):
    HERE = r"C:\Users\gabin\Documents\gaming-news\jeu-roblox\blender"
_kit = {"__file__": os.path.join(HERE, "kit_textures.py"), "__name__": "kit_textures"}
exec(open(_kit["__file__"], encoding="utf-8").read(), _kit)
if not _kit["USE_ROBLOX"]:
    raise RuntimeError("Textures Roblox absentes de " + _kit["ROBLOX_TEX"] + " (voir .studio/convert_roblox_tex.py)")


# ---------------------------------------------------------------- types Roblox
class V3:
    def __init__(self, x=0, y=0, z=0):
        self.X, self.Y, self.Z = x, y, z

    def arr(self):
        return np.array([self.X, self.Y, self.Z], float)

    def __mul__(self, other):
        return V3(*(self.arr() * (other.arr() if isinstance(other, V3) else other)))

    __rmul__ = __mul__


class Vector3:
    new = V3
    one = V3(1, 1, 1)


class Color:
    def __init__(self, r, g, b):
        self.rgb = np.array([r, g, b], float)

    def Lerp(self, other, t):
        return Color(*(self.rgb + (other.rgb - self.rgb) * t))


class Color3:
    new = Color

    @staticmethod
    def fromRGB(r, g, b):
        return Color(r / 255, g / 255, b / 255)


class CF:
    def __init__(self, rot, pos):
        self.rot, self.pos = rot, pos

    def __mul__(self, other):
        return CF(self.rot @ other.rot, self.rot @ other.pos + self.pos)


class CFrame:
    @staticmethod
    def new(x=0, y=0, z=0):
        return CF(np.eye(3), x.arr() if isinstance(x, V3) else np.array([x, y, z], float))

    @staticmethod
    def Angles(x, y, z):
        c, s = math.cos, math.sin
        rx = np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]])
        ry = np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]])
        rz = np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])
        return CF(rx @ ry @ rz, np.zeros(3))


class Enum:
    class PartType:
        Ball, Block = "Ball", "Block"

    class Material:
        Neon = "Neon"


class Part:
    Material = None
    Reflectance = 0


class Fields(dict):
    __getattr__ = dict.__getitem__


def new_part(model, name, shape, size, color):
    part = Part()
    part.name, part.shape, part.size, part.color = name, shape, size, color
    model.append(part)
    return part


def at(part, parent, offset):
    part.CFrame = parent.CFrame * offset


def add_eyes(model, body, front, height, spread, size):
    """Même chose que addEyes dans CreatureModel.luau."""
    for side in (-1, 1):
        x = side * spread
        eye = new_part(model, "Eye", "Ball", Vector3.one * size, Color(1, 1, 1))
        at(eye, body, CFrame.new(x, height, -front))
        pupil = new_part(model, "Pupil", "Ball", Vector3.one * size * 0.55, Color3.fromRGB(25, 25, 35))
        at(pupil, body, CFrame.new(x, height, -front - size * 0.3))
        shine = new_part(model, "Shine", "Ball", Vector3.one * size * 0.2, Color(1, 1, 1))
        shine.Material = "Neon"
        at(shine, body, CFrame.new(x + size * 0.12, height + size * 0.15, -front - size * 0.45))


# ---------------------------------------------------------------- lecture du jeu
def read(*path):
    return open(os.path.join(HERE, "..", "src", "shared", *path), encoding="utf-8").read()


def load_builders():
    """Traduit ligne à ligne ZoneCreatureModels.luau en Python et renvoie ses fonctions.

    shortcut: ne comprend que la syntaxe utilisée aujourd'hui dans ce fichier (ni « if »,
    ni « while ») ; à remplacer par un export depuis Studio si les modèles se compliquent.
    """
    out, factory_indent = [], ""
    source = read("ZoneCreatureModels.luau").replace("math.abs", "abs")
    source = source.replace("local oval = sculptor", "local oval, _ = sculptor")
    for line in source.split("\n"):
        line = re.sub(r"\blocal ", "", re.sub(r"--.*", "", line))
        text = line.strip()
        skipped = ("type ", "newPart: ", "at: ", "addEyes: ", "}", "return Zone", "ZoneCreatureModels =")
        if text in ("", "end") or text.startswith(skipped):
            continue
        if m := re.match(r"(\t*)builders\.(\w+) = function", line):
            line = f"{m[1]}@_register('{m[2]}')\n{m[1]}def _build(model, body, define, s):"
        elif m := re.match(r"(\t*)return function", line):
            factory_indent = m[1]
            line = f"{m[1]}def _add(parent, name, size, color, offset):"
        elif m := re.match(r"(\t*)function sculptor", line):
            line = f"{m[1]}def sculptor(model):"
        elif m := re.match(r"(\t*)function add\(", line):
            line = f"{m[1]}def add(shape):"
        elif text.startswith("function ZoneCreatureModels.register"):
            line = "def register(builders, helpers):"
        line = re.sub(r"for _, (\w+) in \{(.*)\} do", r"for \1 in (\2):", line)
        line = re.sub(r"for (\w+) = 1, (\d+) do", r"for \1 in range(1, \2 + 1):", line)
        line = line.replace("def.", "define.").replace(":Lerp", ".Lerp")
        line = re.sub(r"^(\t*)(oval\(.*\))\.Material = ", r"\1\2.__dict__['Material'] = ", line)
        if text.startswith("* CFrame"):
            out[-1] += " \\"
        out.append(line)
        if text == "return part":
            out.append(factory_indent + "return _add")

    builders = {}
    scope = dict(
        math=math, Vector3=Vector3, Color3=Color3, CFrame=CFrame, Enum=Enum,
        _register=lambda name: lambda f: builders.__setitem__(name, f),
    )
    exec("\n".join(out), scope)
    scope["register"]({}, Fields(newPart=new_part, at=at, addEyes=add_eyes))
    return builders


def build_parts(name, builders, creatures):
    """Pièces de la créature, posées comme dans CreatureModel.Build (sol à y = 0)."""
    block = creatures[creatures.index(f'["{name}"]'):]
    block = block[:block.index("\n\t},")] + "\n"

    def field(key, default=None):
        m = re.search(rf"\t{key} = (.*),\n", block)
        return m[1] if m else default

    color = {"Color3": Color3}
    define = Fields(Body=eval(field("Body"), color), Accent=eval(field("Accent"), color))
    size = float(field("Size"))
    s = {'"Long"': V3(size * 0.75, size * 0.7, size * 1.3), '"Ball"': V3(size, size, size)}[field("Shape")]
    height = s.Y * (0.5 + float(field("Lift", 0))) + (3 if field("Float") else 0)
    model = []
    body = new_part(model, "Body", "Ball", s, define.Body)
    body.CFrame = CFrame.new(0, height, 0)
    for feature in re.findall(r'"(\w+)"', field("Features")):
        builders[feature](model, body, define, s)
    return model


# ---------------------------------------------------------------- Blender
# Roblox : Y en haut, regarde vers -Z. Blender : Z en haut, regarde vers -Y.
AXES = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]], float)


def to_matrix(cf):
    m = Matrix((AXES @ cf.rot @ AXES.T).tolist()).to_4x4()
    m.translation = Vector((AXES @ cf.pos).tolist())
    return m


def node_of(tree, kind):
    # Par type : dans un Blender en français, le nom du nœud peut être traduit.
    return next(n for n in tree.nodes if n.type == kind)


def plain_material(name, rgb, neon, reflectance):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = node_of(m.node_tree, "BSDF_PRINCIPLED")
    color = _kit["srgb"](*rgb)
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = 0.15 if reflectance else 0.4
    bsdf.inputs["Emission Color"].default_value = color
    bsdf.inputs["Emission Strength"].default_value = 1.5 if neon else 0.0
    return m


def material_for(creature, part):
    rgb = tuple(round(float(c) * 255) for c in part.color.rgb)
    neon = part.Material == "Neon"
    # Plots seulement sur les pièces assez larges pour en montrer au moins deux.
    wide = sorted(part.size.arr())[1] >= 2 * STUD
    eye = part.name in ("Eye", "Pupil", "Shine")
    kind = "Neon" if neon else "Studs" if wide and not eye and not part.Reflectance else "Lisse"
    name = "CZ_{}_{}_{:02x}{:02x}{:02x}".format(creature, kind, *rgb)
    if kind == "Studs":
        return _kit["studs_material"](name, rgb, tile=STUD)
    return plain_material(name, rgb, neon, part.Reflectance)


def add_part(coll, root, creature, part):
    size = np.abs(AXES) @ part.size.arr()
    mesh = (sphere_mesh if part.shape == "Ball" else cube_mesh)(part.name, size)
    obj = bpy.data.objects.new(f"{creature}_{part.name}", mesh)
    mesh.materials.append(material_for(creature, part))
    coll.objects.link(obj)
    obj.parent = root
    obj.matrix_local = to_matrix(part.CFrame)


def _mesh(name, make, size, smooth):
    # La taille est mise dans le maillage, pas dans l'échelle de l'objet :
    # sinon les plots seraient étirés sur les pièces ovales.
    bm = bmesh.new()
    make(bm)
    bmesh.ops.scale(bm, vec=Vector(size.tolist()), verts=bm.verts)
    for face in bm.faces:
        face.smooth = smooth
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def sphere_mesh(name, size):
    return _mesh(name, lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=0.5), size, True)


def cube_mesh(name, size):
    return _mesh(name, lambda bm: bmesh.ops.create_cube(bm, size=1), size, False)


def build_all():
    old = bpy.data.collections.get(COLL)
    if old:
        for o in list(old.all_objects):
            bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.collections.remove(old)
    coll = bpy.data.collections.new(COLL)
    bpy.context.scene.collection.children.link(coll)

    builders, creatures = load_builders(), read("Config", "Creatures.luau")
    roots = {}
    for i, name in enumerate(NAMES):
        root = bpy.data.objects.new(name, None)
        root.location = (ORIGIN[0] + (i - (len(NAMES) - 1) / 2) * SPACING, ORIGIN[1], ORIGIN[2])
        coll.objects.link(root)
        parts = build_parts(name, builders, creatures)
        for part in parts:
            add_part(coll, root, name, part)
        roots[name] = root
        print(name, len(parts), "pièces")
    return coll, roots


def ground_color(name):
    before = read("Config", "Zones.luau").split(f'"{name}"')[0]
    return tuple(int(v) for v in re.findall(r"Ground = Color3\.fromRGB\((.*?)\)", before)[-1].split(","))


def render_all(out_dir, coll, roots):
    os.makedirs(out_dir, exist_ok=True)
    scene = bpy.context.scene
    for o in list(scene.objects):  # cube, lampe et caméra de la scène de départ
        if o.name not in coll.all_objects:
            bpy.data.objects.remove(o, do_unlink=True)

    sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (0.7, 0.2, -0.6)
    scene.collection.objects.link(sun)
    scene.world = scene.world or bpy.data.worlds.new("Monde")
    scene.world.use_nodes = True
    sky = node_of(scene.world.node_tree, "BACKGROUND")
    sky.inputs["Color"].default_value = _kit["srgb"](170, 200, 255)
    sky.inputs["Strength"].default_value = 0.8
    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    cam.data.lens = 60
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.engine = "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"  # couleurs franches, comme dans Roblox

    floor_mesh = cube_mesh("Sol", np.array([80.0, 80.0, 0.2]))
    floor = bpy.data.objects.new("Sol", floor_mesh)
    floor.location = (ORIGIN[0], ORIGIN[1], ORIGIN[2] - 0.1)
    scene.collection.objects.link(floor)
    floor_mesh.materials.append(None)

    def shoot(file, shown, zone, direction, size):
        scene.render.resolution_x, scene.render.resolution_y = size
        floor_mesh.materials[0] = _kit["studs_material"]("CZ_Sol_" + zone, ground_color(zone), tile=1.0)
        for name, root in roots.items():
            for o in root.children:
                o.hide_render = name not in shown
        bpy.context.view_layer.update()
        corners = [
            o.matrix_world @ Vector(c) for name in shown for o in roots[name].children for c in o.bound_box
        ]
        center = sum(corners, Vector()) / len(corners)
        ray = Vector(direction).normalized()
        cam.rotation_euler = (-ray).to_track_quat("-Z", "Y").to_euler()
        cam.location = center + ray * 10
        bpy.context.view_layer.update()
        fit, _ = cam.camera_fit_coords(bpy.context.evaluated_depsgraph_get(), [v for c in corners for v in c])
        cam.location = fit + ray * 1.5  # un peu d'air autour
        scene.render.filepath = os.path.join(out_dir, file + ".png")
        bpy.ops.render.render(write_still=True)

    for name in NAMES:
        shoot(name + "_face", (name,), name, (-0.65, -1, 0.35), (1000, 1000))
        shoot(name + "_dos", (name,), name, (0.65, 1, 0.45), (1000, 1000))
    shoot("groupe", NAMES, NAMES[0], (-0.1, -1, 0.3), (1920, 800))


_coll, _roots = build_all()
_args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if bpy.app.background and _args:
    render_all(os.path.abspath(_args[0]), _coll, _roots)
