from modelz import *

quality(16)
material('wood_light', color='#b98552', rough=0.5)
material('wood_light_front', color='#caa06f', rough=0.5)
material('brass', color='#c49a45', metal=1.0, rough=0.3)

W, H, D = 0.5, 0.58, 0.42
box('body', (W, H - 0.1, D), bevel=0.012, bevel_segments=2, mat='wood_light', at=(0, 0.1 + (H - 0.1) / 2, 0))
for i, y in enumerate((0.22, 0.43)):
    box(f'drawer_{i}', (W - 0.06, 0.17, 0.02), bevel=0.008, bevel_segments=2, mat='wood_light_front', at=(0, y, D / 2 + 0.01))
    sphere(f'knob_{i}', r=0.018, segments=10, mat='brass', at=(0, y, D / 2 + 0.03))
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    cylinder(f'leg_{s}', r=0.02, r2=0.013, h=0.1, segments=8, mat='wood_light', at=(sx * (W / 2 - 0.04), 0.05, sz * (D / 2 - 0.04))).rotate(x=180)

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
