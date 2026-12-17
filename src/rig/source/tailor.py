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
    '08091b','151735','d57636','ffd779','fffbeb','978bb2','ffeed2','ee2444')
# Base dye, shadow, light, rim
dyes = [
    ('086075','102344','1d9098','81d3d1'),
    ('fff4e5','afaacc','fffdf0','ffffff'),
    ('313974','181b47','455492','969fef'),
    ('ed911c','b54427','ffb932','ffe696'),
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
    # The cut of the coat, its lapels and the set of the shoulder vary by role.
    # Keep the light side in wide unbroken planes so it survives downsampling.
    if bu:
        garment = [
            (ink,'M-7 -50L-6 -75L5 -76L10 -52Z'),
            (c,'M-26 -58L-8 -65L5 -62L10 -68L23 -60L18 -41L12 -22L19 13L5 8L3 -3L1 8L-18 12L-12 -17Z'),
            (s,'M-26 -58L-15 -48L-8 -20L-10 -23L-7 -10L-18 12L-12 -17Z'),
            ('e5c9bc','M-26 -58L-14 -62L-18 -58L-11 -42ZM3 -3L5 8L19 13L14 -7L13 5Z'),
            (pearl,'M10 -68L23 -60L17 -44L16 -56ZM-26 -58L-9 -65L-4 -63Z'),
            # Two different widths of black satin lapel sell the turned torso.
            (ink,'M-11 -65L-18 -54L-11 -55L-14 -51L4 -17L18 -54L14 -57L19 -57L9 -69L5 -61Z'),
            ('353054','M-10 -63L-15 -57L-9 -58L-12 -52L2 -24ZM11 -62L14 -53L6 -27Z'),
            (pearl,'M-7 -65L5 -59L10 -67L4 -26Z'),
            (s,'M-7 -70L4 -61L0 -51L-5 -60ZM7 -61L10 -70L10 -55Z'),
            (ink,'M1 -59L7 -60L5 -54L7 -43L4 -28L2 -45L4 -54Z'),
            (ink,'M-15 -42L-6 -44L-5 -42L-15 -40ZM-14 -8L-6 -10L-5 -9L-15 -6Z'),
            (silk,'M-15 -42L-13 -48L-11 -45L-8 -49L-6 -44Z'),
            (brass,'M-10 -50L-8 -52L-6 -50L-8 -48Z'),
            (sun,'M-10 -50L-8 -52L-8 -49Z'),
            (ink,'M2 -16l1.4 -1.6l1.5 1.6l-1.5 1.4ZM2 -9l1.4 -1.6L5 -9L3.4 -7.6Z'),
            (brass,'M-13 -8Q-4 -2 3 -15Q-3 0 -13 -8Z')]
    else:
        if co:
            garment.extend([
                (s,'M-22 -57L-10 -63L11 -46L-6 -18L-15 -47ZM-11 -28L10 -13L-10 -18Z'),
                (c,'M-20 -53L-6 -57L6 -37L-8 -23Z'),
                (h,'M-20 -53L-10 -57L-5 -35Z'),
                (s,'M19 -57L18 -43Q10 -27 -16 -18L-12 -26Z'),
                (h,'M19 -57Q9 -34 -13 -22L-12 -27Z'),
                (brass,'M18 -46Q4 -27 -14 -21L-14 -23Q4 -29 18 -46Z'),
                (sun,'M-12 -23L-7 -26L-2 -28L-12 -22Z')])
        elif gu:
            garment.extend([
                (navy,'M-21 -58L-7 -64L14 -34L12 -21ZM-11 -31L11 -54L8 -41L-11 -22Z'),
                (brass,'M-20 -58L-12 -62L14 -33L12 -26Z'),
                (sun,'M-19 -58L-17 -59L13 -28ZM-8 -49L-1 -56L6 -48L-1 -42Z'),
                (navy,'M-5 -49L-1 -53L3 -48L-1 -45Z'),
                (brass,'M-2 -35h5v1H-2ZM-2 -30h5v1H-2Z')])
        elif po:
            garment.extend([(s,'M-17 -59Q-1 -48 -1 -31L8 -57L-2 -53ZM13 -42L0 -24L11 -29Z'),
                            (h,'M-16 -59L1 -66L5 -47Z'),(brass,'M-13 -19L14 -37L-12 -23Z')])
        else:
            garment.extend([(linen,'M-16 -60L-4 -65L14 -62L4 -19Z'),
                            (lilac,'M-16 -60L-7 -63L2 -34Z'),
                            (s,'M-16 -60L-4 -56L4 -19L-10 -43L-7 -43Z'),
                            (sun,'M-12 -61L5 -23L-10 -52ZM16 -56L5 -21L14 -55Z')])
        belt = '88112f' if co else brass if gu else 'a12c33' if po else navy
        edge = silk if co else sun if gu else 'ed4734' if po else brass
        garment.extend([(belt,'M-14 -18Q-3 -13 14 -19L15 -5Q-2 -2 -15 -4Z'),
                       (edge,'M-14 -15L15 -17L13 -14L-15 -8ZM-13 -5L8 -12L4 -8Z'),
                       (sun if co or gu else pearl,'M-14 -19Q-1 -16 13 -20L13 -18Q0 -15 -14 -17Z')])
        if co or gu: garment.extend([
            (brass,'M0 -12L7 -20L15 -11L7 -3Z'),
            (sun,'M0 -12L7 -20L15 -11L7 -16L3 -12L7 -3Z'),
            (navy,'M3 -12L7 -17L12 -11L7 -6Z'),
            (h,'M5 -12L7 -16L10 -11L7 -9Z')])
    place(28,76,*garment)

    # Heads in silhouette. The courier wears a folded turban with its free end
    # tucked at the nape. The buyer has a high temple and a knife-cut jaw.
    head = [(ink,'M-10 -8Q-16 -25 -6 -30Q4 -35 12 -25L14 -9L10 1L3 -1Z')]
    if co:
        head.extend([
            (lilac,'M-15 -24L-16 -9L-23 6L-11 3L-6 -15Z'),
            (linen,'M-14 -17L-18 -8L-21 4L-16 -1Z'),
            (lilac,'M-20 -24L-12 -33L7 -35L17 -23L16 -19L-12 -8Z'),
            (linen,'M-14 -29L-6 -35L10 -34L16 -30L18 -24L-11 -10L-21 -20Z'),
            ('cc9274','M-21 -20L-9 -22L17 -28L-12 -18L-10 -15L7 -23L-11 -10Z'),
            ('e3b894','M-15 -27L-8 -33L11 -31L-11 -30L6 -27Z'),
            (pearl,'M-20 -22L-2 -27L17 -28L-9 -22L-19 -20ZM-15 -29L-6 -35L10 -34L14 -32L-4 -32Z'),
            (brass,'M-12 -11L18 -25L18 -23L4 -18Z'),
            (linen,'M-13 -14L-5 -8L-4 -4L4 0L-11 -1Z'),
            (lilac,'M-14 -13L-6 -10L-10 -7L-4 -3L-9 -1Z')])
    elif bu:
        head = [
            (ink,'M-12 -10C-19 -26 -11 -34 0 -34Q11 -34 14 -23L13 -12L10 0L4 -2Z'),
            (navy,'M-12 -10C-20 -27 -11 -36 2 -35L16 -30L13 -24L4 -26L-6 -19L-7 -10Z'),
            ('504364','M-13 -20C-10 -35 3 -34 15 -30Q-8 -31 -13 -20Z'),
            (lilac,'M-12 -25Q-7 -36 5 -34L15 -30Q-4 -36 -12 -25Z')]
    elif gu:
        head.extend([(s,'M-14 -16L-19 -32L14 -35L15 -21Z'),
                     (c,'M-19 -32L11 -34L5 -26L-16 -21Z'),
                     (e,'M-19 -32L9 -34L-16 -30Z'),
                     (brass,'M-16 -22L15 -25L16 -21L-14 -17Z'),
                     (ink,'M0 -19L19 -22L16 -19L4 -17Z'),
                     (sun,'M3 -23L8 -30L13 -24L9 -18Z'),
                     (navy,'M6 -23L8 -27L11 -24L9 -21Z')])
    elif po:
        head.extend([(s,'M-14 -20L-7 -33L15 -29L18 -20L-11 -13L-20 8L-19 -4Z'),
                     (c,'M-16 -24L-10 -31L6 -35L17 -26L16 -22L-14 -16Z'),
                     (h,'M-16 -24L-6 -34L5 -34L12 -30L-14 -21Z'),
                     ('fff4c5','M-19 -21L13 -29L17 -27L-16 -20Z')])
    else:
        head.extend([(s,'M-14 -20L-13 -28L15 -23L14 -18L-10 -12L-21 7L-20 -4Z'),
                     (c,'M-18 -22Q-14 -37 2 -34L15 -25L15 -21L-13 -13Z'),
                     (h,'M-18 -22Q-12 -35 2 -34L10 -29L-15 -20Z'),
                     (brass,'M-16 -18L11 -27L14 -25Z'),
                     (ink,'M-19 -17L-14 -21L-10 -16L-15 -11Z')])
    place(80,37,*head)

    if co:
        place(83,66,('741533','M-20 -7L12 -9L18 -1L10 12L-18 1Z'),
              (silk,'M-21 -8L7 -4L15 -10L18 -4L10 6L-22 -1Z'),
              ('ff6940','M-21 -8L5 -5L13 -8L3 -2L-18 -6Z'),
              ('c21338','M-18 -1L17 -4L5 2L-2 1Z'),
              (brass,'M-13 -6L-10 -9L-6 -5L-10 -1Z'),
              (sun,'M-13 -6L-10 -9L-6 -5L-10 -7L-11 -4Z'))
    elif gu: place(83,66,(s,'M-11 -9L10 -7L10 6L-10 0Z'),(sun,'M-11 -9L10 -7L10 -5L-10 -7Z'))
    elif staff: place(83,66,(s if po else linen,'M-11 -7L2 0L11 -6L10 1L4 10L-10 -2Z'))

    # Tapered sleeves with folded fabric around the elbow. The top facets
    # disappear into the coat rather than outlining the pivot of the joint.
    sleeve_c,sleeve_s,sleeve_h = (linen,lilac,pearl) if sa else (c,s,h)
    upper = [
        (sleeve_c,'M-12 -4L-1 -9L9 -5L9 13L7 25L10 32L4 39L-8 39L-10 31L-9 22Z'),
        (sleeve_s,'M-12 -4L-5 -3L-7 1L-4 24L-7 19L-5 33L-1 39L-8 39L-10 31L-9 22Z'),
        (sleeve_h,'M-1 -9L9 -5L9 13L6 22L5 1Z'),
        (sleeve_s,'M7 22L4 30L-6 32L3 28Z')]
    if gu:
        upper.extend([(navy,'M-12 -5L1 -9L10 -6L10 2L-12 6Z'),
                      (brass,'M-12 3L10 -1L10 2L-12 6Z'),
                      (sun,'M-12 3L-5 1L2 1L-12 5Z')])
    if co:
        upper.extend([(s,'M-12 -4L-1 -9L9 -5L-3 -5L-7 2L-10 19Z'),
                      (h,'M-2 -5L6 0L3 19Z'),
                      (e,'M-12 -4L-1 -9L-6 -5L-10 -1Z')])
    place(126,11,*upper)
    sleeve = [(ink if staff else c,'M-8 -2L4 -5L8 -1L6 30L-6 34L-8 15L-6 13Z'),
              (navy if staff else s,'M-8 -2L-4 -1L-5 4L2 3L-4 7L-1 30L-6 34L-8 15L-6 13Z')]
    if staff:
        sleeve.extend([(sleeve_s,'M-10 -3L9 -4L10 7L-10 12Z'),(sleeve_h,'M-10 -3L9 -4L10 2L-10 5Z')])
    else:
        sleeve.extend([(h,'M5 0L8 -1L6 22L4 18Z'),
                       (navy,'M-8 20L7 18L7 34L-7 35Z'),
                       (linen if bu else brass,'M-8 20L7 18L7 21L-8 23Z'),
                       (sun,'M-1 28L2 24L5 27L2 30Z')])
        if bu:
            sleeve.extend([(c,'M-8 18L7 16L7 26L-7 27Z'),(pearl,'M-7 31L7 30L7 35L-7 36Z'),
                           (brass,'M-1 29L1 27L3 29L1 31Z')])
        if co:sleeve.extend([(brass,'M-7 33L7 31L7 34L-7 35Z'),(s,'M0 27L2 25L3 27L2 29Z')])
    place(152,9,*sleeve)

    # Trousers, boots and sole.
    pants = ('f4e4dc' if bu else '472348' if po else '321d4b' if sa else navy)
    seam = lilac if bu else '51395b' if staff else '253255'
    place(183,11,(pants,'M-11 -7Q-3 -12 8 -8Q21 25 6 49L-7 49Q-17 40 -11 -7Z' if staff else 'M-11 -7L8 -9L10 7L7 41L9 45L7 51L-7 52L-8 43Z'),
          (seam,'M-11 -7L-4 -6L-6 25L-4 46L-7 47Z'),
          (h if bu else seam, 'M8 -8L6 42L2 4Z'))
    place(213,9,(pants if bu else ink,'M-7 1Q-6 -9 6 -4L5 24L9 48L-7 50L-5 40Z' if bu else 'M-7 -3Q-1 -10 6 -5L4 49L-5 49Z'),
          (seam if bu else navy,'M-7 1L-4 -2L-3 35L1 47L-6 48Z'),
          (pants if bu else seam,'M-5 -2L5 -2L5 2L-5 2Z' if bu else 'M-8 0L7 -3L7 6L-8 8Z'))
    # A raised heel, a slender toe and a narrow reflection along the sole.
    place(176,81,(ink,'M-6 -5L4 -7L8 -2L22 3L22 5L7 6L0 4L-1 6L-6 6Z'),
          (navy,'M-4 -4L4 -6L7 -2L16 2L2 0Z'),
          (brass if co else '514261','M4 4L19 3L22 4L10 5Z'))
    # Let the front and rear panels separate under the wind. The courier’s
    # border repeats the negative diamonds in the port's balcony screens.
    if co:
        place(286,15,
              (s,'M-13 -9L11 -10Q26 32 23 58L9 54L7 29L-1 57Q-27 55 -55 70L-47 53L-57 54Q-28 32 -13 -9Z'),
              ('081831','M-9 1L8 12Q-4 48 -33 56L-55 70L-42 49L-57 54Z'),
              (c,'M-13 -9Q0 -4 10 -10Q8 25 -13 52L-11 36L-39 59L-35 46L-57 53Q-24 20 -13 -9Z'),
              (h,'M-13 -9Q-14 17 -45 44L-57 53Q-22 17 -13 -9Z'),
              (s,'M-6 0Q-17 32 -47 50L-29 36Z'),
              ('18828b','M5 1L-11 36L-39 59L-19 36L-4 11Z'),
              (s,'M-14 27L-20 37L-35 43L-24 35Z'),
              (brass,'M-54 50Q-27 42 -13 31L-21 39L-39 46L-57 53Z'),
              (sun,'M-49 49L-36 44L-40 47L-49 50ZM-30 41L-19 35L-25 40Z'),
              (h,'M11 -9Q26 32 23 58L14 42Z'),
              (brass,'M9 48L23 52L23 55L9 51Z'),
              (c,'M0 32L7 14L-1 57L-9 57Z'))
    elif bu:
        place(286,15,(s,'M-13 -10L11 -8L19 29L6 24L3 11L-4 23L-28 30Z'),
              (c,'M-13 -7L6 -10Q1 15 -31 29L-22 15Z'),
              (h,'M7 -8L12 -7L19 29L12 22Z'),
              ('d2b5b0','M-15 1L-9 11L-29 27L-17 14Z'))
    elif gu:
        place(286,15,(s,'M-11 -10L11 -8Q15 10 19 60L3 57L-44 64Z'),
              (c,'M-13 -7L5 -9Q-4 31 -14 55L-44 64Z'),
              (brass,'M-38 52L-14 46L-15 50L-40 57Z'),
              (h,'M13 0L19 60L13 52Z'),
              (navy,'M-11 57L2 39L1 55Z'),
              (brass,'M-3 51L18 52L19 56L-6 55Z'))

    else:
        place(286,15,(s,'M-12 -10L13 -9L18 20L-12 25L-28 19Z'),(c,'M-13 -7L0 -7L-12 25L-32 18Z'),
              (h,'M-13 -7L-16 23L-32 18Z'),(linen if po else brass,'M-13 -10Q-17 5 -38 6L-28 1L-35 -2L-14 -13Z'))
    # Different hand poses are shared by all characters.
    shape=[
        'M-3 -3L6 -6L14 -5L18 -4L18 -2L9 -2L12 0L18 1L18 3L13 3L9 5L-3 3Z',
        'M-3 -3Q1 -3 4 -5L11 -6L14 -4L12 -3L17 -2L16 0L13 0L15 2L11 3L9 5L-3 3Z',
        'M-3 -3L4 -5L13 -10L14 -9L9 -4L13 -2L20 -4L20 -2L11 3L6 4L-3 3Z',
        'M-3 -3L6 -6Q12 -8 13 -3L12 4L8 6L-3 3Z',
        'M-3 -3L4 -3L11 -7L12 -6L10 -3L17 -5L19 -4L14 -2L19 -1L19 0L13 1L17 2L16 3L11 3L13 5L10 5L-3 3Z'][i]
    place(128,73,(ink,shape))

svg = '<svg xmlns="http://www.w3.org/2000/svg" width="312" height="480">' + ''.join(paths) + '</svg>'
target = Path(__file__).resolve().parents[1] / 'wardrobe.png'
with TemporaryDirectory() as folder:
    source = Path(folder)/'wardrobe.svg'
    source.write_text(svg)
    run(['inkscape',str(source),'-w','1872','-o',str(target)],check=True)
