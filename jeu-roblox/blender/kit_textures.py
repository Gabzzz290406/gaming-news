"""Kit de textures du jeu (Blender) : texture n°1 « studs ».

Matériau réglable en couleur : couleur de base + notre image transparente
assets/textures/studs_overlay.png (joints, plot carré, reflets) répétée tous les
`tile` mètres, avec une légère variation de teinte par carreau. Projection
« boîte » : marche sur n'importe quel bloc sans dépliage UV.

Utilisation dans un autre script :
    exec(open(".../kit_textures.py", encoding="utf-8").read(), ns)
    mat = ns["studs_material"]("Mur_Orange", (226, 128, 52), tile=1.0)

Lancé seul avec un dossier de sortie, il rend un mur de test :
    blender -b --python kit_textures.py -- <dossier>
"""

import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(globals().get("__file__", "")))
if not os.path.exists(os.path.join(HERE, "kit_textures.py")):
    HERE = r"C:\Users\gabin\Documents\gaming-news\jeu-roblox\blender"
STUDS_PNG = os.path.normpath(os.path.join(HERE, "..", "assets", "textures", "studs_overlay.png"))
# Vraies textures de Roblox Studio, copiées et converties sur le PC de gabin par
# .studio/convert_roblox_tex.py (hors GitHub : ce sont des fichiers de Roblox).
# Si elles sont là, studs_material s'en sert ; sinon il garde notre dessin maison.
ROBLOX_TEX = os.path.normpath(os.path.join(HERE, "..", "..", ".studio", "roblox_textures"))
USE_ROBLOX = os.path.exists(os.path.join(ROBLOX_TEX, "studs_tile.png"))


def srgb(r, g, b, a=1.0):
    def lin(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return (lin(r), lin(g), lin(b), a)


def _sock(node, name, kind):
    for s in node.inputs:
        if s.name == name and s.type == kind and s.enabled:
            return s
    return node.inputs[name]


def _mix_out(node):
    for s in node.outputs:
        if s.type == "RGBA" and s.enabled:
            return s
    return node.outputs[0]


def studs_material(name, color, tile=1.0, rough=0.55, variation=0.06, linear=False):
    """color : (r, g, b) 0-255, ou couleur linéaire (r, g, b, a) si linear=True. tile : taille d'un carreau en mètres."""
    if USE_ROBLOX:
        return _roblox_studs(name, color, tile, rough, variation, linear)
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    N.clear()
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough
    L.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = N.new("ShaderNodeTexCoord")
    scale = N.new("ShaderNodeVectorMath")
    scale.operation = "SCALE"
    scale.inputs["Scale"].default_value = 1.0 / tile
    L.new(tc.outputs["Object"], scale.inputs[0])

    img = N.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(STUDS_PNG, check_existing=True)
    img.projection = "BOX"
    img.projection_blend = 0.15
    img.interpolation = "Cubic"
    L.new(scale.outputs["Vector"], img.inputs["Vector"])

    # Variation de teinte par carreau : cellules Voronoï alignées sur la grille.
    vor = N.new("ShaderNodeTexVoronoi")
    vor.inputs["Randomness"].default_value = 0.0
    L.new(scale.outputs["Vector"], vor.inputs["Vector"])
    var = N.new("ShaderNodeMix")
    var.data_type = "RGBA"
    var.blend_type = "OVERLAY"
    _sock(var, "Factor", "VALUE").default_value = variation
    _sock(var, "A", "RGBA").default_value = tuple(color) if linear else srgb(*color)
    L.new(vor.outputs["Color"], _sock(var, "B", "RGBA"))

    # Image posée par-dessus la couleur selon sa transparence.
    over = N.new("ShaderNodeMix")
    over.data_type = "RGBA"
    L.new(img.outputs["Alpha"], _sock(over, "Factor", "VALUE"))
    L.new(_mix_out(var), _sock(over, "A", "RGBA"))
    L.new(img.outputs["Color"], _sock(over, "B", "RGBA"))
    L.new(_mix_out(over), bsdf.inputs["Base Color"])

    # Petit relief : les joints et le plot accrochent la lumière.
    bump = N.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.25
    bump.inputs["Distance"].default_value = 0.02
    L.new(img.outputs["Alpha"], bump.inputs["Height"])
    L.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def _box_image(N, L, vec, path, non_color=False):
    img = N.new("ShaderNodeTexImage")
    img.image = bpy.data.images.load(path, check_existing=True)
    if non_color:
        img.image.colorspace_settings.name = "Non-Color"
    img.projection = "BOX"
    img.projection_blend = 0.1
    img.interpolation = "Cubic"
    L.new(vec, img.inputs["Vector"])
    return img


def _roblox_studs(name, color, tile, rough, variation, linear):
    """Version « vraie Roblox » : plots de studs.dds + relief du matériau Plastic + joints.

    Une image Roblox = 2 x 2 plots, donc elle se répète tous les 2 x tile mètres.
    Les images sont grises (128 = neutre) et se posent en « Overlay » sur la couleur,
    comme Roblox teinte ses pièces.
    """
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    N.clear()
    out = N.new("ShaderNodeOutputMaterial")
    bsdf = N.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough
    L.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = N.new("ShaderNodeTexCoord")
    scale = N.new("ShaderNodeVectorMath")
    scale.operation = "SCALE"
    scale.inputs["Scale"].default_value = 1.0 / (2 * tile)
    L.new(tc.outputs["Object"], scale.inputs[0])
    vec = scale.outputs["Vector"]

    # Couleur de base + légère variation par plot.
    cells = N.new("ShaderNodeVectorMath")
    cells.operation = "SCALE"
    cells.inputs["Scale"].default_value = 2.0
    L.new(vec, cells.inputs[0])
    vor = N.new("ShaderNodeTexVoronoi")
    vor.inputs["Randomness"].default_value = 0.0
    L.new(cells.outputs["Vector"], vor.inputs["Vector"])
    var = N.new("ShaderNodeMix")
    var.data_type = "RGBA"
    var.blend_type = "OVERLAY"
    _sock(var, "Factor", "VALUE").default_value = variation
    _sock(var, "A", "RGBA").default_value = tuple(color) if linear else srgb(*color)
    L.new(vor.outputs["Color"], _sock(var, "B", "RGBA"))

    # Lues en « Non-Color » : le gris 128 vaut alors 0,5, le neutre de l'Overlay.
    studs_img = _box_image(N, L, vec, os.path.join(ROBLOX_TEX, "studs_tile.png"), non_color=True)
    joints_img = _box_image(N, L, vec, os.path.join(ROBLOX_TEX, "joints.png"), non_color=True)
    normal_img = _box_image(N, L, vec, os.path.join(ROBLOX_TEX, "studs_normal.png"), non_color=True)

    over = N.new("ShaderNodeMix")
    over.data_type = "RGBA"
    over.blend_type = "OVERLAY"
    _sock(over, "Factor", "VALUE").default_value = 1.0
    L.new(_mix_out(var), _sock(over, "A", "RGBA"))
    L.new(studs_img.outputs["Color"], _sock(over, "B", "RGBA"))
    joints = N.new("ShaderNodeMix")
    joints.data_type = "RGBA"
    joints.blend_type = "OVERLAY"
    _sock(joints, "Factor", "VALUE").default_value = 0.8
    L.new(_mix_out(over), _sock(joints, "A", "RGBA"))
    L.new(joints_img.outputs["Color"], _sock(joints, "B", "RGBA"))
    L.new(_mix_out(joints), bsdf.inputs["Base Color"])

    nmap = N.new("ShaderNodeNormalMap")
    nmap.inputs["Strength"].default_value = 1.0
    L.new(normal_img.outputs["Color"], nmap.inputs["Color"])
    L.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def _test_scene(out_dir):
    """Mur de test comme l'exemple de gabin : bloc orange sur bloc brun, herbe devant."""
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    scene = bpy.context.scene

    def block(name, loc, size, mat):
        bpy.ops.mesh.primitive_cube_add(location=loc)
        o = bpy.context.object
        o.name = name
        o.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
        bpy.ops.object.transform_apply(scale=True)
        o.data.materials.append(mat)
        return o

    block("Mur_Bas", (0, 0, 1.5), (12, 3, 3), studs_material("Studs_Brun", (150, 78, 44)))
    block("Mur_Haut", (0, 0.2, 4.5), (12, 3.4, 3), studs_material("Studs_Orange", (226, 128, 52)))
    block("Herbe", (0, -6, -0.25), (30, 12, 0.5), studs_material("Studs_Herbe", (96, 196, 70)))
    block("Allee", (6, -4, -0.2), (6, 6, 0.6), studs_material("Studs_Allee", (170, 90, 70)))

    sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (0.9, 0.2, -0.6)
    scene.collection.objects.link(sun)
    world = scene.world or bpy.data.worlds.new("Monde")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = srgb(170, 200, 255)
    bg.inputs["Strength"].default_value = 0.8

    cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 35
    scene.render.engine = "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"  # couleurs franches, comme dans Roblox
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    shots = (("studs_mur_face", (-1.5, -9, 2.6), (-1.5, 0, 3.0)), ("studs_mur_biais", (-8, -9, 3.5), (0, 0, 2.5)))
    from mathutils import Vector

    for name, loc, target in shots:
        cam.location = loc
        cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(out_dir, name + ".png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__" and "--" in sys.argv and sys.argv.index("--") + 1 < len(sys.argv):
    _test_scene(sys.argv[sys.argv.index("--") + 1])
print("Kit textures OK", "textures Roblox" if USE_ROBLOX else "dessin maison", STUDS_PNG)
