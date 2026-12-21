"""Génère notre texture « studs » (carreau avec petit plot carré au centre).

Image transparente à poser PAR-DESSUS une couleur : la couleur de la pièce
(Roblox) ou du matériau (Blender) donne la teinte, l'image ajoute les joints,
le plot, ses reflets et ses ombres. Un carreau par image (elle se répète).

Usage : python tools/make_studs_texture.py [taille]  -> assets/textures/studs_overlay.png
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFilter

SIZE = int(sys.argv[1]) if len(sys.argv) > 1 else 256
S = SIZE * 4  # dessin en grand puis réduction = bords nets sans escaliers


def px(f):
    return round(f * S)


img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

# 1. Léger dégradé du carreau : un peu plus clair en haut à gauche.
grad = Image.new("RGBA", (S, S))
gd = ImageDraw.Draw(grad)
for y in range(0, S, 4):
    a = int(22 * (1 - y / S))
    gd.rectangle((0, y, S, y + 4), fill=(255, 255, 255, a))
img = Image.alpha_composite(img, grad)

d = ImageDraw.Draw(img)
# 2. Joints entre carreaux (ligne sombre) + biseau clair juste à l'intérieur.
j = px(0.025)
d.rectangle((0, 0, S, j), fill=(30, 15, 10, 110))
d.rectangle((0, 0, j, S), fill=(30, 15, 10, 110))
d.rectangle((0, S - j, S, S), fill=(30, 15, 10, 110))
d.rectangle((S - j, 0, S, S), fill=(30, 15, 10, 110))
d.rectangle((j, j, S - j, j + px(0.015)), fill=(255, 255, 255, 45))
d.rectangle((j, j, j + px(0.015), S - j), fill=(255, 255, 255, 30))

# 3. Ombre douce autour du plot.
a0, a1 = 0.32, 0.68
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(shadow).rectangle((px(a0) + px(0.02), px(a0) + px(0.03), px(a1) + px(0.03), px(a1) + px(0.04)),
                                  fill=(40, 15, 5, 70))
shadow = shadow.filter(ImageFilter.GaussianBlur(px(0.025)))
img = Image.alpha_composite(img, shadow)
d = ImageDraw.Draw(img)

# 4. Le plot : intérieur un peu plus sombre.
d.rectangle((px(a0), px(a0), px(a1), px(a1)), fill=(25, 10, 5, 60))
e = px(0.035)
# Reflet blanc en haut, reflet plus doux en bas.
d.rectangle((px(a0), px(a0), px(a1), px(a0) + e), fill=(255, 245, 230, 170))
d.rectangle((px(a0), px(a1) - e, px(a1), px(a1)), fill=(255, 240, 225, 120))
# Bords gauche et droit bleutés (reflet du ciel), comme sur les vieux plots.
d.rectangle((px(a0), px(a0) + e, px(a0) + e, px(a1) - e), fill=(70, 90, 210, 140))
d.rectangle((px(a1) - e, px(a0) + e, px(a1), px(a1) - e), fill=(70, 90, 210, 100))

img = img.resize((SIZE, SIZE), Image.LANCZOS)
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "textures", "studs_overlay.png")
img.save(os.path.normpath(out))
print("ok", os.path.normpath(out), img.size)
