from modelz import *

quality(16)
material('wood_bed', color='#7a5233', rough=0.5)
material('sheet_white', color='#f2efe8', rough=0.9)
material('blanket_blue', color='#4a6fae', rough=0.95)
material('pillow_cream', color='#f7f1e1', rough=0.95)
material('fabric_headboard', color='#c9b79c', rough=0.9)

W, L = 1.7, 2.2  # frame outer size
B = dict(bevel_segments=3)
box('bed_frame', (W, 0.22, L - 0.08), bevel=0.02, mat='wood_bed', at=(0, 0.12 + 0.11, 0.04), **B)
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    box(f'leg_{s}', (0.07, 0.12, 0.07), bevel=0.01, bevel_segments=1, mat='wood_bed', at=(sx * (W / 2 - 0.05), 0.06, sz * (L / 2 - 0.12) + 0.04))
box('headboard', (W, 1.1, 0.08), bevel=0.03, mat='wood_bed', at=(0, 0.55, -L / 2 + 0.04), **B)
box('headboard_pad', (W - 0.16, 0.5, 0.05), bevel=0.025, mat='fabric_headboard', at=(0, 0.78, -L / 2 + 0.1), **B)
box('footboard', (W, 0.5, 0.06), bevel=0.02, mat='wood_bed', at=(0, 0.25, L / 2 - 0.03), **B)
MW, ML = W - 0.1, L - 0.2
box('mattress', (MW, 0.22, ML), bevel=0.05, mat='sheet_white', at=(0, 0.34 + 0.11, -L / 2 + 0.08 + ML / 2), **B)
# blanket covers front ~2/3, drapes slightly over the sides
BL = ML * 0.68
box('blanket', (MW + 0.04, 0.05, BL), bevel=0.025, mat='blanket_blue', at=(0, 0.56 + 0.005, -L / 2 + 0.08 + ML - BL / 2 + 0.01), **B)
box('blanket_fold', (MW + 0.05, 0.06, 0.18), bevel=0.03, mat='sheet_white', at=(0, 0.6, -L / 2 + 0.08 + ML - BL + 0.09), **B)
for sx, s in ((-1, 'l'), (1, 'r')):
    p = box(f'pillow_{s}', (0.66, 0.14, 0.4), bevel=0.06, mat='pillow_cream', at=(sx * 0.38, 0.62, -L / 2 + 0.36), bevel_segments=4)
    p.rotate(x=-12)

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
