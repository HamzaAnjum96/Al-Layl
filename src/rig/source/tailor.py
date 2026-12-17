"""Build the editable cast wardrobe with Python 3 and Inkscape.
Units are stage pixels. Local (0,0) is each piece's bone pivot. The matching
source rectangles and pivots are declared in cast.gd. No textures or fonts used.
Regenerate the offline picking mask from the project root with
    godot --headless --script src/rig/source/mask.gd
then run godot --headless --import to refresh the atlas.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
from subprocess import run

# Outline ink, indigo shadow, brass, sun, pearl, lavender, linen, silk
ink, navy, brass, sun, pearl, lilac, linen, silk = (
    '090c22','151735','d57636','ffd779','fffbeb','978bb2','ffeed2','ee2444')
# Base dye, shadow, light, rim
dyes = [
    ('106079','132a49','23818e','81d3d1'),
    ('fff4de','afaacc','fffdf0','ffffff'),
    ('313974','181b47','455492','969fef'),
    ('e4861d','b54427','ffb932','ffe696'),
    ('d5353c','6e1738','fa5532','ff9652')]
paths = []
def place(x,y,*layers):
    paths.append(f'<g transform="translate({x},{y + 96*i})">')
    for color,d in layers:
        paths.append(f'<path fill="#{color}" d="{d}"/>')
    paths.append('</g>')

for i,(c,s,h,e) in enumerate(dyes):
    co,bu,gu,po,sa = (j==i for j in range(5))
    staff = po or sa
    # Torso. The neckline, armhole and centre dart define a three quarter view.
    garment=[
        (ink,'M-7 -53L-7 -75H7L8 -50Z'),
        (c,'M-22 -57L-6 -65L6 -65Q17 -61 20 -57L17 -38Q9 -17 15 11Q-3 8 -16 11L-12 -18Q-18 -36 -22 -57Z'),
        (s,'M-22 -57L-12 -57Q-19 -42 -5 -25L-11 -27L-6 -9L-16 11L-12 -18Q-18 -36 -22 -57Z'),
        (e,'M-22 -57L-8 -64L-12 -59L-20 -55L-17 -37Z'),
        (h,'M10 -61L20 -57Q17 -40 12 -31L13 -47Z')]
    if bu:
        garment.extend([
            (s,'M-6 -66L13 -58L6 -11Z'),
            (ink,'M-9 -66L9 -64L7 -17L-16 -57L-10 -55L-12 -49L6 -16L16 -45L12 -52L16 -52L11 -62L8 -61L8 -42L6 -24L0 -45Z'),
            (pearl,'M-8 -66L1 -60L5 -35L9 -59L9 -65L12 -60L8 -33L6 -19Z'),
            (navy,'M3 -61L7 -61L6 -56L8 -35L6 -28L3 -47L4 -56Z'),
            (s,'M-7 -71L3 -62L0 -54L-7 -66M6 -63L9 -69L11 -64L9 -57Z'),
            (ink,'M7 -19L8 -17L6 -15L5 -17M6 -11L7 -9L5 -7L4 -9M-14 -42L-5 -43L-4 -42L-13 -40Z'),
            (silk,'M-14 -42L-11 -47L-9 -45L-7 -49L-5 -43Z'),
            (s,'M9 -27L8 -11L4 9L8 9Z')])
    else:
        if co:
            garment.extend([(s,'M-14 -59L10 -45L-9 -14L5 -34M15 -57L-12 -18L-4 -23L17 -48Z'),
                            (h,'M14 -55Q5 -29 -13 -22Z'),
                            (e,'M-12 -20L2 -30L-6 -22Z')])
        elif gu:
            garment.extend([(navy,'M-18 -57L-10 -61L13 -32L12 -23Z'),
                            (brass,'M-18 -58L-11 -62L14 -33L12 -28Z'),
                            (sun,'M-18 -58L-16 -59L12 -28M-6 -48L-1 -53L4 -48L-1 -43Z')])
        else:
            garment.extend([(s,'M-17 -59Q-1 -48 -1 -31L8 -57L-2 -53ZM13 -42L0 -24L11 -29Z'),
                            (h,'M-16 -59L1 -66L5 -47Z')])
        belt = '891730' if co else brass if gu else linen if po else navy
        edge = silk if co else sun if gu else lilac if po else brass
        garment.extend([(belt,'M-14 -16Q-6 -11 13 -17L14 -5Q-2 -2 -15 -4Z'),
                       (edge,'M-14 -12L14 -16L14 -13L-14 -8Z'),
                       (sun if co or gu else pearl,'M-14 -17Q-1 -14 13 -18L13 -16Q0 -13 -14 -16Z')])
        if co or gu: garment.extend([(sun,'M3 -11L8 -17L13 -11L8 -5Z'),(navy,'M5 -11L8 -15L11 -11L8 -7Z')])
    place(28,76,*garment)

    # Head. The face is kept in complete shadow.
    head = [
        (ink,'M-9 -5C-18 -20 -9 -32 3 -31C17 -31 14 -13 9 -2L3 0Z'),
        (navy,'M-9 -5C-18 -20 -9 -32 3 -31C-6 -28 -10 -20 -9 -5Z')]
    if co:
        head.extend([
            (lilac,'M-16 -21Q-15 -7 -20 5L-8 7L3 -22Z'),
            (linen,'M-15 -19L-11 -13L-17 4Z'),
            (lilac,'M-17 -24C-12 -36 9 -39 16 -24L14 -20Q0 -19 -12 -9Z'),
            (linen,'M-15 -26C-13 -35 5 -39 13 -30L16 -24Q-5 -19 -14 -12L-18 -20Z'),
            (brass,'M-17 -18Q-8 -21 13 -30Q1 -21 -17 -18Z'),
            (pearl,'M-18 -22Q-2 -31 9 -32L11 -31Q-4 -26 -16 -18Z'),
            (pearl,'M-15 -27L-6 -33L9 -34L-3 -32Z'),
            (linen,'M-13 -12Q2 -5 12 -14L7 1L1 6L-12 1Z'),
            (lilac,'M-13 -12Q-3 -5 8 -10L-4 -4L-10 -5L-2 1L-8 3L-12 1Z')])
    elif bu:
        head.extend([(navy,'M-12 -10C-16 -18 -13 -35 1 -34Q14 -35 14 -23Q11 -29 0 -27Q-12 -25 -12 -10Z'),
                     (lilac,'M-13 -21Q-11 -34 1 -34Q8 -35 12 -30Q3 -33 -2 -31Q-11 -28 -13 -21Z')])
    elif gu:
        head.extend([(s,'M-14 -16L-18 -32L13 -34L16 -20Z'),
                     (c,'M-18 -32L11 -34L5 -26L-16 -21Z'),
                     (e,'M-18 -32L9 -34L-16 -30Z'),
                     (brass,'M-16 -22L15 -25L16 -21L-14 -17Z'),
                     (sun,'M3 -23L8 -30L13 -24L9 -18Z')])
    else:
        head.extend([(s,'M-14 -20Q-15 -33 -4 -33Q10 -35 17 -23L11 -18L-12 -13L-19 7L-20 -6Z'),
                     (c,'M-17 -24L-4 -33Q10 -37 16 -24L-14 -16Z'),
                     (h,'M-17 -24Q-12 -34 5 -34L12 -30L-14 -21Z'),
                     (e,'M-15 -25Q-5 -34 6 -33Z')])
    place(80,37,*head)

    if co:
        place(83,66,('991133','M-16 -7Q0 -6 14 -10L17 0L7 10L-19 1Z'),
              (silk,'M-16 -9Q0 -6 12 -10L15 -5Q8 3 -18 0Z'),
              ('ff6840','M-16 -9Q0 -7 12 -10Q-3 -5 -18 -6Z'))
    elif gu: place(83,66,(s,'M-10 -7L10 -7L9 4L-9 4Z'),(sun,'M-10 -7L10 -7L9 -5L-10 -5Z'))
    elif staff: place(83,66,(s if po else linen,'M-11 -7L2 0L11 -6L10 1L4 10L-10 -2Z'))
    # Sleeves and cuffs.
    place(126,11,(c,'M-10 1Q-10 -8 -1 -9Q10 -9 8 9L7 34Q7 39 0 39Q-7 39 -7 33Z'),
          (s,'M-10 1Q-11 -8 -1 -9Q-7 -8 -4 19L-2 34L0 39Q-7 39 -7 33Z'),
          (h,'M-1 -9Q10 -9 8 9L7 25L4 2Z'),
          (e,'M-9 -2Q-9 -8 -1 -9L-7 -5Z'))
    sleeve = [(ink if staff else c,'M-6 0Q-2 -6 6 -2L6 33L-6 34Z'),
              (navy if staff else s,'M-6 -1L-4 0L-2 32L-6 34Z')]
    if staff: sleeve.extend([(s,'M-8 -3L8 -4L9 6L-10 10Z'),(h,'M-8 -3L8 -4L9 2L-10 5Z')])
    else:
        sleeve.extend([(navy,'M-7 25L6 23L7 34L-6 35Z'),
                       (linen if bu else brass,'M-7 25L6 23L7 26L-7 28Z'),
                       (sun,'M0 30L2 28L4 30L2 32Z')])
        if bu:sleeve.append((pearl,'M-6 32L7 31L7 35L-6 36Z'))
    place(152,9,*sleeve)

    # Trousers, boots and sole.
    pants = ('f4e4dc' if bu else '472348' if po else '321d4b' if sa else navy)
    seam = lilac if bu else '51395b' if staff else '253255'
    place(183,11,(pants,'M-11 -7Q-3 -12 8 -8Q21 25 6 49L-7 49Q-17 40 -11 -7Z' if staff else 'M-11 -7Q-3 -12 9 -8L7 47Q7 54 1 54Q-6 54 -7 47Z'),
          (seam,'M-11 -7L-4 -6L-6 25L-4 46L-7 47Z'),
          (h if bu else seam, 'M8 -8L6 42L2 4Z'))
    place(213,9,(pants if bu else ink,'M-7 1Q-6 -9 6 -4Q5 27 8 49L-6 49Z' if bu else 'M-7 -3Q-1 -10 6 -5L4 49L-5 49Z'),
          (seam if bu else navy,'M-7 1L-4 -2L-3 35L1 47L-6 48Z'),
          (pants if bu else seam,'M-5 -2L5 -2L5 2L-5 2Z' if bu else 'M-8 0L7 -3L7 6L-8 8Z'))
    place(176,81,(ink,'M-5 -5L4 -7Q6 -1 13 0Q19 1 21 5L20 6L-5 6Z'),
          (navy,'M-5 -4L3 -6L11 1L-5 0Z'))
    # Long rear fan sweeps back with the wind.
    if co:
        place(286,15,(s,'M-13 -9L11 -10Q25 27 22 54L10 50L8 31L2 51Q-15 48 -44 61L-37 46L-54 50Q-24 27 -13 -9Z'),
              (c,'M-13 -9Q1 -3 10 -10Q7 27 -16 53L-12 39L-48 57L-43 48L-56 52Q-23 24 -13 -9Z'),
              (h,'M-13 -9Q-20 29 -56 52L-37 33Z'),
              (s,'M-8 0Q-19 32 -41 45Q-25 38 -14 23Z'),
              (brass,'M-46 52Q-16 41 -8 31L-14 39Z'),
              (h,'M11 -9Q25 27 22 54L13 38Z'))
    elif bu:
        place(286,15,(s,'M-13 -10L11 -8L18 24L1 18L-30 24Z'),(c,'M-13 -7L6 -10Q6 15 -34 24L-22 14Z'),
              (h,'M7 -8L12 -7L18 24Q9 21 7 -8Z'))
    elif gu:
        place(286,15,(s,'M-11 -10L11 -8Q15 10 19 48L3 45L-39 50Z'),(c,'M-13 -7L5 -9Q-4 31 -11 43L-37 49Z'),
              (brass,'M-34 43L-11 38L-12 41L-36 46Z'),(h,'M13 0L19 48L13 41Z'))
    else:
        place(286,15,(s,'M-12 -10L13 -9L18 20L-12 25L-28 19Z'),(c,'M-13 -7L0 -7L-12 25L-32 18Z'),
              (h,'M-13 -7L-16 23L-32 18Z'),(linen if po else brass,'M-13 -10Q-17 5 -38 6L-28 1L-35 -2L-14 -13Z'))
    # Different hand poses are shared by all characters.
    shape=[
        'M-3 -3Q2 -2 6 -6L10 -7L11 -6L7 -3L18 -3L18 -1L13 0L16 0L15 2L12 2L13 3Q9 5 7 4L-3 3Z',
        'M-3 -3Q1 -3 4 -5L11 -6L14 -4L12 -3L17 -2L16 0L13 0L15 2L11 3L9 5L-3 3Z',
        'M-3 -3Q1 -2 6 -7L11 -9L12 -8L8 -4Q12 -2 17 -5L19 -5Q15 2 8 4L-3 3Z',
        'M-3 -3L6 -6Q12 -8 13 -3L12 4L8 6L-3 3Z',
        'M-3 -3L4 -3L11 -7L12 -6L10 -3L17 -5L19 -4L14 -2L19 -1L19 0L13 1L17 2L16 3L11 3L13 5L10 5L-3 3Z'][i]
    place(128,73,(ink,shape))

svg = '<svg xmlns="http://www.w3.org/2000/svg" width="312" height="480">' + ''.join(paths) + '</svg>'
target = Path(__file__).resolve().parents[1] / 'wardrobe.png'
with TemporaryDirectory() as folder:
    source = Path(folder)/'wardrobe.svg'
    source.write_text(svg)
    run(['inkscape',str(source),'-w','1872','-o',str(target)],check=True)
