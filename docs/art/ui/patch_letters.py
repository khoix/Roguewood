"""W21-4: the Larger Text setting's lettering, a clearer B and 7.
Usage: python3 docs/art/ui/patch_letters.py INPUT.ttf OUTPUT.ttf
Input is assets/ui/fonts/PixelifySans.ttf (with patch_numerals.py and
patch_symbols.py already applied); output is assets/ui/fonts/PixelifySansClear.ttf.
Run it again after any change to the input. Requires fontTools.

Why: the face's B shares almost all of its shape with 8 and G ("Boss Ball" reads as
"Goss Gall"), and its 7 reads as a 1. These are on the font's own pixel grid with the
same advance and left bearing, so nothing is laid out differently. Original outlines
for Roguewood, under OFL 1.1.
"""
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen

OUTLINES = {
    # Square on the left, so it cannot be an 8; two closed bowls, so it cannot be a G.
    "B": [[(60, -12), (60, 631), (433, 631), (433, 540), (525, 540), (525, 350), (433, 350), (433, 270), (525, 270), (525, 78), (433, 78), (433, -12)],
          [(161, 88), (423, 88), (423, 260), (161, 260)],
          [(161, 359), (423, 359), (423, 530), (161, 530)]],
    # A full bar across the top and a stem that steps down to the left.
    "7": [[(60, 540), (60, 631), (525, 631), (525, 350), (433, 350), (433, 169), (343, 169), (343, -12), (241, -12), (241, 169), (333, 169), (333, 350), (423, 350), (423, 540)]],
}

font = TTFont(sys.argv[1])
names = font.getBestCmap()
for letter, contours in OUTLINES.items():
    pen = TTGlyphPen(None)
    for contour in contours:
        pen.moveTo(contour[0])
        for point in contour[1:]:
            pen.lineTo(point)
        pen.closePath()
    glyph = names[ord(letter)]
    font["glyf"][glyph] = pen.glyph()
    font["gvar"].variations[glyph] = []
for record in font["name"].names:
    if record.nameID in (1, 3, 4, 6, 16, 17):
        value = record.toUnicode().replace("Roguewood Numerals", "Roguewood Clear").replace("RoguewoodNumerals", "RoguewoodClear")
        record.string = value.encode(record.getEncoding())
font.save(sys.argv[2])
