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
            (ink,'M-9 -51L-7 -74L6 -74L8 -53Z'),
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
    if co:
        # The shoulder harness repeats the pierced diamond of the cuffs.
        garment += [('08485b','M-17 -55L-8 -58L-6 -47L-10 -33Z'),
                    ('39a4a6','M-17 -55L-9 -57L-14 -53L-11 -40Z'),
                    (sun,'M-13 -50L-9 -55L-5 -50L-9 -45Z'),
                    (navy,'M-11 -50L-9 -53L-7 -50L-9 -47Z'),
                    (brass,'M-13 -15L-10 -12L-7 -16L-4 -13L-1 -16L-4 -10L-7 -13L-10 -9Z')]
    if bu:
        # Grosgrain lapels, a turned pocket edge and a three-point square.
        garment += [('463959','M-10 -63L-13 -58L-11 -55L-17 -54ZM-14 -51L-9 -53L2 -24Z'),
                    (navy,'M-18 -43L-6 -45L-5 -42L-17 -40Z'),
                    ('971539','M-17 -43L-16 -49L-13 -47L-11 -51L-9 -46L-7 -49L-6 -44Z'),
                    ('ff4037','M-16 -48L-12 -47L-13 -43L-17 -43ZM-11 -50L-8 -45L-12 -44Z'),
                    (brass,'M-17 -42L-6 -44L-6 -43Z'),
                    ('644762','M-13 -9L-5 -11V-9L-13 -7Z'),
                    ('b56f40','M-10 -8Q-4 -3 3 -15Q-2 -2 -10 -8Z')]
    # The harbour watch wears a double braid. The working clothes have
    # knotted linen and indigo folded across the waist instead of a buckle.
    if gu:
        garment += [(navy,'M-16 -52L-6 -60L11 -31L5 -35Z'),
                    ('f3a742','M-13 -56L-8 -60L12 -30L9 -30ZM-15 -48Q2 -22 12 -42Q5 -19 -15 -48Z'),
                    (sun,'M-15 -44Q1 -20 12 -39Q1 -16 -15 -44ZM-11 -55L-8 -59L0 -46Z')]
    elif staff:
        garment += [(navy if sa else '762538','M-14 -17L12 -19L14 -13L-15 -6Z'),
                    (brass if sa else silk,'M-14 -15L8 -18L-14 -10ZM-10 -6L13 -13L14 -10Z'),
                    (c,'M-11 -54L-9 -51L-11 -46L-14 -50Z'),
                    (linen,'M-12 -47L0 -23L-10 -38Z' if sa else 'M-18 -57L-12 -61L-3 -40L-14 -55L-9 -47Z'),
                    (sun,'M-16 -20L10 -20L-12 -17Z')]
    place(28,76,*garment)

    # Heads in silhouette. The courier wears a folded turban with its free end
    # tucked at the nape. The buyer has a high temple and a knife-cut jaw.
    head = [(ink,'M-11 -10Q-16 -25 -6 -30Q6 -35 13 -24Q15 -12 10 2L4 0Z')]
    if co:
        head.extend([
            (lilac,'M-15 -24L-16 -9L-21 6L-11 3L-6 -15Z'),
            (linen,'M-14 -17L-18 -8L-21 4L-16 -1Z'),
            (lilac,'M-20 -24L-12 -33L7 -35L17 -23L16 -19L-12 -8Z'),
            (linen,'M-14 -29L-6 -35L10 -34L16 -30L18 -24L-11 -10L-21 -20Z'),
            ('bc8265','M-21 -20Q-8 -21 17 -28L-11 -17L-10 -15L7 -23L-11 -10Z'),
            ('e3b894','M-15 -27L-8 -33L11 -31L-11 -30L6 -27Z'),
            (pearl,'M-20 -22L-2 -27L17 -28L-9 -22L-19 -20ZM-15 -29L-6 -35L10 -34L14 -32L-4 -32Z'),
            (brass,'M-12 -11L18 -25L18 -23L4 -18Z'),
            (linen,'M-14 -14L-6 -9L-8 -3L-11 0Z'),
            (lilac,'M-14 -13L-6 -10L-10 -7L-4 -3L-9 -1Z')])
    elif bu:
        head = [
            (ink,'M-12 -10C-18 -26 -11 -34 0 -34Q13 -34 14 -21Q15 -10 10 1L4 -1Z'),
            (navy,'M-12 -10C-20 -27 -11 -36 2 -35L16 -30L13 -26Q-2 -29 -7 -21L-7 -12Z'),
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
    if gu:
        head += [(navy,'M-17 -28L7 -32L-2 -29L-13 -27L-12 -24Z'),
                 (brass,'M-13 -30L4 -32L-13 -28Z'),
                 (sun,'M-14 -22L-7 -23L-11 -21ZM-6 -23L2 -24L-3 -22Z'),
                 (h,'M11 -34L14 -35L15 -25L13 -27Z')]
    elif staff:
        head += [(s,'M-15 -24L-4 -31L-9 -25L13 -28L-7 -21L-13 -22L-15 -18Z'),
                 (linen if po else brass,'M-17 -23Q1 -24 12 -30L4 -25L-12 -20Z'),
                 (e,'M-12 -30L-7 -34L3 -34L-6 -32ZM-6 -17L15 -23L11 -19Z'),
                 (brass,'M-13 -22L-8 -24L-12 -20Z')]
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

    # Use broad, uninterrupted planes across the shoulder seams. The bias
    # fold darkens the inside of the elbow and carries onto the next cell.
    col,shade,lit = (linen,lilac,pearl) if sa else (c,s,h)
    upper = [
        (col,'M-10 -4Q-6 -10 2 -8L10 -4Q8 13 7 24L9 32L5 38L-7 38L-10 31Q-9 14 -10 -4Z'),
        (shade,'M-10 -4L-4 -7Q-10 4 -4 25L-7 23L-4 32L2 37L-7 38L-10 31Z'),
        (lit,'M2 -8L10 -4L7 20L5 1L-3 -4Z'),
        (shade,'M7 24L3 31L-6 32L3 29Z')]
    if gu:
        upper.extend([(navy,'M-11 -4L0 -9L10 -5L10 2L-11 5Z'),
                      (brass,'M-11 2L10 -1L10 2L-11 5Z'),
                      (sun,'M-11 2L-6 1L6 0L-11 4Z')])
    if co:
        upper.extend([(s,'M-10 -4L-2 -9L9 -5L-3 -5L-8 7Z'),
                      (e,'M-10 -4L-3 -9L9 -5L-3 -7Z')])
        upper += [(navy,'M-9 -2L8 -2L9 5L-9 5Z'),
                  (brass,'M-9 -2H8V0H-9ZM-9 4H8V5H-9Z'),
                  (sun,'M-4 1L-1 -2L2 1L-1 4Z'),
                  (navy,'M-2 1L-1 0L0 1L-1 2Z'),
                  (h,'M-3 8L2 13L4 25L-3 17Z')]
    if bu:
        upper += [('c99585','M-8 -4L-3 -7L-7 -1L-6 15Z'),
                  ('ccafaa','M-6 7L-3 24L-8 30L-5 21Z'),
                  ('d89478','M-7 30L7 24L-1 29L4 30L-3 32Z'),
                  ('6b5067','M-7 32L-3 30L-6 35Z')]
    if gu:
        upper += [(navy,'M-11 6L-1 11L8 5L7 15L-2 20L-10 16Z'),
                  (brass,'M-11 5L-1 11L9 4L8 8L-2 14L-10 9ZM-10 12L-2 17L8 10L8 13L-2 20L-9 16Z'),
                  (sun,'M-1 11L9 4L8 6L-2 13ZM-2 17L8 10L8 12L-2 19Z')]
    elif staff:
        upper += [(shade,'M-9 5L7 17L-6 11L-4 22L-8 18ZM-8 24L7 18L3 24L6 27L-2 30Z'),
                  (lit,'M-7 16L5 23L0 24ZM-5 26L7 21L-5 29Z'),
                  (e,'M-10 -4L-2 -8L8 -6L-1 -5L-8 -1Z')]
    place(126,11,*upper)
    sleeve = [(ink if staff else col,'M-8 -1Q0 -6 8 0L6 31L-6 34L-8 13L-6 10Z'),
              (navy if staff else shade,'M-8 -1L-1 -3L-5 2L2 2L-4 6L-1 32L-6 34L-8 13L-6 10Z')]
    if staff:
        sleeve.extend([(shade,'M-10 -2L8 -3L9 7L-10 11Z'),(lit,'M-10 -3L8 -3L9 2L-10 6Z')])
    else:
        sleeve.extend([(lit,'M4 -1L8 0L6 19L4 16Z'),
                       (navy,'M-7 20L7 18L7 34L-7 35Z')])
        if bu:
            sleeve.extend([(col,'M-7 16L7 15L7 27L-7 29Z'),(pearl,'M-7 31L7 30L7 35L-7 36Z'),
                           (brass,'M-1 29L1 27L3 29L1 31Z')])
        else:
            sleeve.extend([(brass,'M-7 20L7 18L7 21L-7 23ZM-7 33L7 31L7 34L-7 35Z'),
                           (sun,'M-7 20L7 18L7 19ZM-3 27L1 23L5 26L1 30Z'),
                           (s,'M-1 27L1 25L3 26L1 28Z')])
    if bu:
        # The buyer has no collar. The spare slot below the profile
        # holds his far sleeve, without duplicating the wristwatch.
        place(80,55,*sleeve)
        # Indigo silk cuff with an octagonal watch catching the market lantern.
        sleeve += [('e1bdb1','M-7 3L2 8L-3 9L-5 23L-7 26ZM6 13L6 24L2 26Z'),
                   ('cf9374','M-6 9L3 12L-6 11Z'),
                   (navy,'M-7 26L7 24L7 30L-7 32Z'),
                   (brass,'M-4 26L0 23L4 25L4 29L0 32L-4 30Z'),
                   (sun,'M-4 26L0 23L4 25L0 25L-3 27L-4 30Z'),
                   (navy,'M-2.5 27L0 25L2.5 26L2.5 29L0 30L-2.5 29Z'),
                   (pearl,'M-1 26L0 28L2 27L0 29Z')]
    if staff:
        sleeve += [(shade,'M-10 3L9 -1L9 2L-9 6Z'),
                   (lit,'M-8 7L7 4L5 6L-9 10Z'),
                   (e,'M-5 11L-4 23L-6 20Z'),
                   (brass if po else c,'M-6 26L7 23L7 28L-6 31Z'),
                   (sun if po else e,'M-6 27L7 24L7 25L-5 29Z')]
    place(152,9,*sleeve)

    # Trousers, boots and sole.
    pants = ('f4e4dc' if bu else '472348' if po else '321d4b' if sa else navy)
    seam = lilac if bu else '51395b' if staff else '253255'
    place(183,11,(pants,'M-11 -7Q-3 -12 8 -8Q21 25 6 49L-7 49Q-17 40 -11 -7Z' if staff else 'M-10 -5L8 -7Q12 9 7 39L8 45L6 51L-7 52L-7 43Z'),
          (seam,'M-11 -7L-4 -6L-6 25L-4 46L-7 47Z'),
          (h if bu else seam, 'M8 -8L6 42L2 4Z'))
    place(213,9,(pants if bu else ink,'M-7 1Q-6 -9 6 -4L5 24L9 48L-7 50L-5 40Z' if bu else 'M-7 -3Q-1 -10 6 -5Q6 14 4 27L4 49L-5 49L-4 36Z'),
          (seam if bu else navy,'M-7 1L-4 -2L-3 35L1 47L-6 48Z'),
          (pants if bu else seam,'M-5 -2L5 -2L5 2L-5 2Z' if bu else 'M-8 0L7 -3L7 6L-8 8Z'))
    if bu:
        # The soft break in the trouser falls over the shoe's heel.
        place(183,11,('997f9d','M-10 -4L-5 -2L-3 24L-5 44L-8 48Z'),
              ('e2b9af','M-4 0L6 35L-2 24L3 39L-6 43Z'),
              ('d2b7bb','M-6 45L6 40L1 44L-7 47Z'))
        place(213,9,('cea09b','M-6 1L2 -3L6 1L-1 3L6 9L-5 5Z'),
              ('9885a5','M-6 2L-1 7L-3 23L-5 39Z'),
              ('b28487','M-4 37L5 32L-1 37L6 39L-4 40Z'),
              ('997490','M-6 45L5 42L-4 46L7 47L-6 49Z'),
              (pearl,'M4 11L5 24L3 33L1 17Z'))
    # A raised heel, a slender toe and a narrow reflection along the sole.
    place(176,81,(ink,'M-6 -5L4 -7L9 -2L21 2L23 5L7 6L0 4L-1 6L-6 6Z'),
          (navy,'M-4 -4L4 -6L7 -2L16 2L2 0Z'),
          (brass if co else '514261','M4 4L19 3L22 4L10 5Z'))
    # Let the front and rear panels separate under the wind. The courier’s
    # border repeats the negative diamonds in the port's balcony screens.
    if co:
        place(286,15,
              (s,'M-13 -9L11 -10Q26 32 23 58L9 54L7 29L-1 57Q-27 55 -55 70L-47 53L-57 54Q-28 32 -13 -9Z'),
              ('081831','M-9 1L8 12Q-7 42 -27 55L-55 70L-42 49L-57 54Z'),
              (c,'M-13 -9Q0 -4 10 -10Q8 25 -13 52L-11 36L-39 59L-35 46L-57 53Q-24 20 -13 -9Z'),
              (h,'M-13 -9Q-14 17 -45 44L-57 53Q-22 17 -13 -9Z'),
              (s,'M-6 0Q-17 32 -47 50L-29 36Z'),
              ('18828b','M5 1L-11 36L-39 59L-19 36L-4 11Z'),
              (s,'M-14 27L-20 37L-35 43L-24 35Z'),
              (brass,'M-54 50Q-27 42 -13 31Q-19 41 -57 53Z'),
              (brass,'M-38 44L-30 38L-31 42L-34 43L-31 43L-28 39L-26 39L-29 43L-37 45ZM-26 39L-21 34L-19 35L-23 39Z'),
              (sun,'M-49 49L-36 44L-40 47L-49 50ZM-30 41L-19 35L-25 40Z'),
              (h,'M11 -9Q26 32 23 58L14 42Z'),
              (brass,'M9 48L23 52L23 55L9 51Z'),
              (c,'M0 32L7 14L-1 57L-9 57Z'),
              (navy,'M-35 40L-19 30L-14 35L-35 45Z'),
              (brass,'M-35 40L-16 28L-15 29L-35 41ZM-35 44L-16 33L-14 35L-35 46Z'),
              (sun,'M-26 37L-24 32L-20 34L-22 39ZM-33 41L-31 36L-27 38L-29 43Z'),
              (navy,'M-24 36L-23 34L-22 35L-23 37ZM-31 40L-30 38L-29 39L-30 41Z'))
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
    if gu:
        place(286,15,
              (navy,'M-13 -2L-6 6L-24 52L-41 59L-22 35L-28 39Z'),
              ('6168af','M-13 -3L-31 43L-38 51Z'),
              (brass,'M-38 50L-9 39L-11 43L-40 54ZM-42 58L-13 48L-14 51L-43 62Z'),
              (sun,'M-33 53L-29 47L-24 50L-28 56ZM-23 49L-19 43L-14 46L-18 52Z'),
              (navy,'M-30 52L-29 50L-27 51L-28 53ZM-20 48L-19 46L-17 47L-18 49Z'),
              (h,'M7 11L12 40L6 32L-3 44Z'))
    if staff:
        place(286,15,
              (s,'M-12 2L-1 4L-17 20L-31 18L-11 16Z'),
              (h,'M7 2L17 18L4 18Z'),
              (linen if po else brass,'M-26 17L-5 21L-7 23L-29 19Z'))
    if staff or gu:
        # A narrow free end in the spare strip below the collar. The rig
        # hangs this from the belt. Its tip lags behind the moving hips.
        light,mid,dark = (sun,brass,'993740') if gu else ((pearl,linen,'bc897b') if po else ('7593b1',navy,ink))
        place(106,90,(dark,'M-48 -3L-12 -4L2 -3L1 4L-33 4L-41 1L-38 0Z'),
              (mid,'M-48 -3L-12 -4L1 -2L2 2L-26 3Z'),
              (light,'M-47 -3L-20 -4L-9 -1L-18 -2L-30 0ZM-11 1L1 -3L1 1Z'),
              (dark,'M-34 -3L-30 -4L-26 3L-29 2ZM-23 -3L-19 1L-22 2L-25 -3Z'))
    # Match glove silhouettes to the grip. A lit thumb overlaps the fingers.
    # Wrist is at (0,0) and the object socket is fourteen points forward.
    shape, fold = [
        ('M-3 -3L5 -5L10 -5L17 -4L18 -2L10 -2L9 0L18 1L18 2L11 4L6 4L-3 3Z',
         'M1 -3L6 -5L16 -4L8 -3L5 0Z'),
        ('M-2 -3L5 -4L10 -6L13 -5L9 -3L14 -2L18 -1L17 .5L13 0L17 2L16 3L11 2L13 4L11 4.5L4 3L-2 3Z',
         'M2 -2L9 -3L14 -2L9 -1Z'),
        ('M-3 -3L5 -4L12 -10L14 -9L9 -3L12 -2L19 -5L20 -3L13 1L19 -1L18 1L10 4L6 4L-3 3Z',
         'M0 -3L4 -4L12 -9L8 -3L14 -2L7 0Z'),
        ('M-3 -3L6 -6L10 -6L14 -3L13 0L14 1L11 5L5 5L-3 3Z',
         'M2 -3L6 -6L10 -6L13 -3L10 -4L11 -1L8 1L8 -2Z'),
        ('M-3 -3L4 -4L11 -9L12 -8L10 -4L18 -7L19 -6L13 -2L20 -3L20 -1L13 0L18 2L17 3L11 2L14 5L12 6L7 4L-3 3Z',
         'M0 -3L5 -4L11 -8L8 -2L14 -3L7 0Z')][i]
    place(128,73,(ink,shape),('212142',fold))

    # The head leads a pivot, followed by shoulders and coat. These cels
    # have their own light direction and never reflect halfway through a turn.
    front = [(ink, 'M-7 -54L-6 -75H6L7 -54Z'),
             (c, 'M-24 -55L-7 -64L6 -64L24 -55Q13 -34 13 -12L15 9H-15L-13 -14Q-14 -30 -24 -55Z'),
             (s, 'M-24 -55L-11 -61Q-16 -44 -3 -27L-13 -33L-10 -13H-13Q-15 -39 -24 -55Z'),
             (h, 'M10 -62L24 -55L12 -34L15 -54ZM4 -31L15 -43L12 -32L-7 -19Z'),
             (e, 'M-24 -55L-10 -63L-17 -56L-20 -47Z')]
    if bu:
        front += [
            (ink,'M-7 -72L6 -72L8 -60L14 -61L19 -52L12 -54L14 -49L1 -17L-15 -49L-12 -54L-18 -52L-12 -62L-7 -61Z'),
            (navy,'M-14 -57L-7 -60L-1 -29L-10 -48L-8 -52Z'),
            (pearl,'M-9 -64L0 -59L9 -64L0 -26Z'),
            (ink,'M-3 -59L2 -59L1 -53L3 -36L0 -28L-2 -36L-1 -53Z'),
            (s,'M-8 -66L0 -59L-5 -55ZM8 -66L0 -59L5 -55Z'),
            (silk,'M9 -43L11 -49L13 -47L16 -49L16 -44Z'),
            (ink,'M8 -43L16 -45L16 -43L9 -42ZM0 -16l1.5 1.5l-1.5 1.5l-1.5 -1.5Z'),
            (brass,'M0 -15Q7 -4 14 -9Q8 -2 0 -15Z')]
    else:
        if co:
            front += [(s, 'M-16 -58L16 -41L13 -29ZM14 -59Q10 -35 -14 -23L-10 -16L12 -29Z'),
                      (h, 'M15 -56Q2 -32 -14 -26L-13 -22Q10 -31 15 -56Z'),
                      (sun, 'M14 -43Q8 -29 -13 -22L-13 -20Q11 -29 14 -43Z')]
        if gu:
            front += [(navy,'M-18 -59L-11 -61L15 -25L14 -15Z'),
                      (brass,'M-18 -59L-13 -61L14 -26L14 -19Z'),
                      (sun,'M-9 -42L-4 -49L3 -43L-3 -37Z'),
                      (navy,'M-7 -42L-4 -46L0 -43L-3 -39Z')]
        if staff:
            front += [(linen if sa else s,'M-11 -63L11 -62L0 -31Z'),
                      (brass,'M-14 -61L0 -31L13 -60L0 -25Z')]
        front += [(belt,'M-14 -18Q0 -15 14 -18L15 -4L-15 -3Z'),
                  (edge,'M-14 -17L14 -13L-15 -6ZM15 -5L-4 -6L14 -10Z'),
                  (sun if co or gu else linen,'M-14 -19Q0 -16 14 -19V-17Q0 -15 -14 -17Z')]
        if co or gu:
            front += [(brass,'M-8 -11L0 -19L8 -11L0 -3Z'),
                      (sun,'M-8 -11L0 -19L8 -11L0 -16L-6 -11L0 -3Z'),
                      (navy,'M-5 -11L0 -16L5 -11L0 -6Z')]
    place(340,76,*front)
    face = [(ink,'M-13 -18Q-13 -33 0 -32Q13 -34 13 -19L10 -6L2 1H-2L-10 -6Z')]
    if co:
        face += [(lilac,'M-16 -23L-8 -26L-13 4L-20 6L-16 -5Z'),
                 (linen,'M-17 -22L-13 -30L0 -35L14 -31L18 -19L14 -13L-3 -17L-16 -12Z'),
                 ('cc8867','M-17 -19L-11 -27L16 -24L-9 -24L15 -17L14 -14L-2 -18L-15 -13L-5 -19Z'),
                 (pearl,'M-16 -19L6 -28L-11 -26L0 -34L14 -31L16 -27L4 -30ZM-16 -13L-4 -19L14 -14L-4 -17Z'),
                 (sun,'M-18 -18Q-4 -34 14 -26Q-2 -32 -18 -16Z')]
        place(395,66,('861131','M-18 -6L18 -4L13 4L0 13L-17 4Z'),
              (silk,'M-20 -7L10 -1L18 -7L17 0L-4 6L-19 -1Z'),
              ('ff7444','M-17 -6L12 -1L-6 1Z'),(sun,'M-16 -2L-13 -6L-9 -2L-13 1Z'))
    elif bu:
        face += [(navy,'M-13 -12Q-21 -34 0 -35L15 -31L12 -16Q12 -24 5 -26L-8 -24Z'),
                 ('695678','M-13 -22Q-10 -37 14 -31Q-8 -33 -13 -22Z')]
    elif gu:
        face += [(s,'M-17 -32L0 -36L17 -32L13 -16H-13Z'),
                 (c,'M-17 -32L7 -33L15 -29L-14 -21Z'),
                 (e,'M-17 -32L0 -36L14 -32L1 -33Z'),
                 (brass,'M-15 -22H15L13 -17H-13Z'),
                 (sun,'M-5 -23L0 -30L5 -23L0 -17Z'),
                 (navy,'M-3 -23L0 -27L3 -23L0 -19Z')]
        place(395,66,(s,'M-11 -6L0 0L11 -6V1L0 5L-11 0Z'),(sun,'M-11 -6L0 0L11 -6L0 2Z'))
    else:
        face += [(s,'M-14 -23L-17 6L-9 -5L-11 -18L14 -14L15 -24Z'),
                 (c,'M-15 -17Q-16 -35 0 -35L14 -30L16 -18L0 -21Z'),
                 (h,'M-13 -25L-7 -32L5 -33L13 -29Z'),
                 (brass if sa else linen,'M-16 -21L2 -25L14 -21L-14 -17Z')]
        place(395,66,(s if po else linen,'M-12 -8L0 -1L12 -8L10 2L1 9L-12 -1Z'))
    place(392,37,*face)
    if co or gu:
        place(467,15,
              (s,'M-14 -10L13 -10Q19 22 34 57L5 63L0 28L-7 59L-38 64Q-18 26 -14 -10Z'),
              (c,'M-14 -9L2 -7L-9 54L-38 64Q-18 26 -14 -9Z'),
              (h,'M-13 -6L-23 41L-37 62ZM7 -8Q12 39 9 57L33 56Q19 24 13 -8Z'),
              (navy,'M-6 7L-15 47L-31 55L-18 43Z'),
              (brass,'M-32 51L-8 46L-9 50L-34 55ZM8 49L29 45L31 49L9 53Z'),
              (sun,'M-32 51L-9 46L-31 53ZM8 49L25 46L9 51Z'))
    else:
        place(467,15,(s,'M-12 -9L13 -8L21 24L2 21L0 11L-2 22L-23 26Z'),
              (c,'M-13 -10H7L-5 19L-22 25Z'),
              (h,'M9 -10L13 -8L21 24L9 17Z'))

svg = '<svg xmlns="http://www.w3.org/2000/svg" width="512" height="480">' + ''.join(paths) + '</svg>'
target = Path(__file__).resolve().parents[1] / 'wardrobe.png'
with TemporaryDirectory() as folder:
    source = Path(folder)/'wardrobe.svg'
    source.write_text(svg)
    run(['inkscape',str(source),'-w','3072','-o',str(target)],check=True)
