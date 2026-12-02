from modelz import *

quality(16)
material('wood_walnut', color='#5d3a22', rough=0.5)
material('wood_walnut_door', color='#734a2d', rough=0.45)
material('brass', color='#c49a45', metal=1.0, rough=0.3)

W, H, D = 1.2, 2.1, 0.586
box('body', (W - 0.04, H - 0.18, D - 0.04), bevel=0.01, bevel_segments=1, mat='wood_walnut', at=(0, 0.1 + (H - 0.18) / 2, -0.02))
box('plinth', (W - 0.02, 0.1, D - 0.04), bevel=0.01, bevel_segments=1, mat='wood_walnut', at=(0, 0.05, -0.01))
box('crown', (W, 0.08, D - 0.0), bevel=0.02, bevel_segments=2, mat='wood_walnut', at=(0, H - 0.04, 0))
dw = (W - 0.1) / 2
for sx, s in ((-1, 'l'), (1, 'r')):
    x = sx * (dw / 2 + 0.005)
    box(f'door_{s}', (dw, H - 0.22, 0.03), bevel=0.01, bevel_segments=2, mat='wood_walnut_door', at=(x, 0.11 + (H - 0.22) / 2, D / 2 - 0.025))
    box(f'door_panel_top_{s}', (dw - 0.12, 0.95, 0.02), bevel=0.015, bevel_segments=2, mat='wood_walnut', at=(x, 1.37, D / 2 - 0.005))
    box(f'door_panel_low_{s}', (dw - 0.12, 0.6, 0.02), bevel=0.015, bevel_segments=2, mat='wood_walnut', at=(x, 0.5, D / 2 - 0.005))
    cylinder(f'handle_{s}', r=0.012, h=0.2, segments=8, mat='brass', at=(sx * 0.04, 1.05, D / 2 + 0.002))

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(1.2, 2.1, 0.6), tol=0.01)
