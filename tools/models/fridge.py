from modelz import *

quality(16)
material('fridge_steel', color='#c9cdd2', metal=0.8, rough=0.3)
material('fridge_door', color='#d8dce0', metal=0.8, rough=0.25)
material('handle_chrome', color='#e8e8ea', metal=1.0, rough=0.12)
material('gasket_dark', color='#2a2a2c', rough=0.8)

W, H, D = 0.8, 1.9, 0.7
box('body', (W, H - 0.04, D - 0.06), bevel=0.02, bevel_segments=2, mat='fridge_steel', at=(0, 0.04 + (H - 0.04) / 2, -0.03))
box('feet_plinth', (W - 0.06, 0.04, D - 0.12), mat='gasket_dark', at=(0, 0.02, -0.03))
box('gasket', (W - 0.02, H - 0.08, 0.012), mat='gasket_dark', at=(0, 0.04 + (H - 0.08) / 2 + 0.02, D / 2 - 0.06 + 0.006))
box('freezer_door', (W - 0.01, 0.55, 0.045), bevel=0.02, bevel_segments=3, mat='fridge_door', at=(0, H - 0.01 - 0.275, D / 2 - 0.045 / 2 - 0.0 - 0.012 + 0.0))
box('fridge_door', (W - 0.01, 1.24, 0.045), bevel=0.02, bevel_segments=3, mat='fridge_door', at=(0, 0.08 + 0.62, D / 2 - 0.045 / 2 - 0.012))
for nm, y0, y1 in (('handle_freezer', H - 0.5, H - 0.12), ('handle_fridge', 0.85, 1.25)):
    x = W / 2 - 0.08
    zf = D / 2 - 0.012
    sweep(nm, circle2d(0.012, 10), [(x, y0, zf - 0.005), (x, y0, zf + 0.04), (x, y1, zf + 0.04), (x, y1, zf - 0.005)], mat='handle_chrome')
select('*').resize(z=0.7).to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(0.8, 1.9, 0.7), tol=0.03)
