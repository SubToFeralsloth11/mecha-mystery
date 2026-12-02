from modelz import *

quality(16)
material('fabric_mustard', color='#d39a32', rough=0.9)
material('fabric_mustard_cushion', color='#e2ad48', rough=0.92)
material('wood_dark', color='#3f2819', rough=0.55)

W, D = 0.86, 0.86
B = dict(bevel_segments=3)
box('chair_base', (W - 0.28, 0.2, D - 0.04), bevel=0.03, mat='fabric_mustard', at=(0, 0.22, 0), **B)
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'arm_{s}', (0.15, 0.5, D - 0.02), bevel=0.06, mat='fabric_mustard', at=(sx * (W / 2 - 0.075), 0.12 + 0.25, 0.01), **B)
# wingback
box('chair_back', (W - 0.04, 0.82, 0.18), bevel=0.07, mat='fabric_mustard', at=(0, 0.12 + 0.41, -D / 2 + 0.09), **B).rotate(x=-6)
box('seat_cushion', (W - 0.31, 0.15, D - 0.24), bevel=0.05, mat='fabric_mustard_cushion', at=(0, 0.32 + 0.075, -D / 2 + 0.2 + (D - 0.24) / 2), **B)
box('back_cushion', (W - 0.33, 0.42, 0.14), bevel=0.06, mat='fabric_mustard_cushion', at=(0, 0.69, -D / 2 + 0.24), **B).rotate(x=-10)
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    cylinder(f'leg_{s}', r=0.028, r2=0.02, h=0.12, segments=10, mat='wood_dark', at=(sx * (W / 2 - 0.08), 0.06, sz * (D / 2 - 0.08))).rotate(x=180)

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
