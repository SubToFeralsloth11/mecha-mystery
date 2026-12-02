from modelz import *

quality(16)
material('wood_walnut', color='#6e4428', rough=0.4)
material('wood_walnut_light', color='#9b6a42', rough=0.45)

W, H, D = 1.1, 0.42, 0.6
box('table_top', (W, 0.04, D), bevel=0.015, bevel_segments=3, mat='wood_walnut_light', at=(0, H - 0.02, 0))
box('apron', (W - 0.1, 0.06, D - 0.1), bevel=0.004, bevel_segments=1, mat='wood_walnut', at=(0, H - 0.07, 0))
box('lower_shelf', (W - 0.14, 0.025, D - 0.14), bevel=0.005, bevel_segments=1, mat='wood_walnut_light', at=(0, 0.1, 0))
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    cylinder(f'leg_{s}', r=0.025, r2=0.018, h=H - 0.04, segments=10, mat='wood_walnut', at=(sx * (W / 2 - 0.06), (H - 0.04) / 2, sz * (D / 2 - 0.06))).rotate(x=180)

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(1.1, 0.42, 0.6))
