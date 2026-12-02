from modelz import *

quality(16)
material('fabric_teal', color='#3d7f88', rough=0.9)
material('fabric_teal_cushion', color='#4a929b', rough=0.92)
material('wood_dark', color='#3f2819', rough=0.55)

W, H, D = 2.1, 0.85, 0.9
B = dict(bevel_segments=3)
box('sofa_base', (W - 0.3, 0.2, D - 0.04), bevel=0.03, mat='fabric_teal', at=(0, 0.2, 0.0), **B)
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'arm_{s}', (0.18, 0.56, D), bevel=0.06, mat='fabric_teal', at=(sx * (W / 2 - 0.09), 0.1 + 0.28, 0), **B)
box('sofa_back', (W - 0.36, 0.62, 0.2), bevel=0.05, mat='fabric_teal', at=(0, 0.1 + 0.31 + 0.02, -D / 2 + 0.1), **B)
cw = (W - 0.36) / 3
for i, s in enumerate(('l', 'm', 'r')):
    x = (i - 1) * cw
    box(f'seat_cushion_{s}', (cw - 0.01, 0.15, D - 0.24), bevel=0.05, mat='fabric_teal_cushion', at=(x, 0.3 + 0.075, -D / 2 + 0.2 + (D - 0.24) / 2), **B)
    box(f'back_cushion_{s}', (cw - 0.02, 0.4, 0.15), bevel=0.06, mat='fabric_teal_cushion', at=(x, 0.45 + 0.2 + 0.0, -D / 2 + 0.2 + 0.075), **B).rotate(x=-10)
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    cylinder(f'leg_{s}', r=0.03, r2=0.022, h=0.1, segments=10, mat='wood_dark', at=(sx * (W / 2 - 0.12), 0.05, sz * (D / 2 - 0.1))).rotate(x=180)

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(2.1, None, 0.9))
expect('*', max=(None, 0.85, None), tol=0.03)
