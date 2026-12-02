from modelz import *

quality(16)
material('wood_oak', color='#b8875a', rough=0.45)
material('cabinet_charcoal', color='#34373b', rough=0.5)
material('tv_black', color='#121214', rough=0.3)
material('tv_screen', color='#0d1620', rough=0.08)
material('metal_dark', color='#3a3b3f', metal=1.0, rough=0.4)

W, H, D = 1.6, 0.5, 0.42
box('stand_body', (W - 0.02, H - 0.15, D - 0.02), bevel=0.012, bevel_segments=2, mat='cabinet_charcoal', at=(0, 0.12 + (H - 0.15) / 2, 0))
box('stand_top', (W, 0.03, D), bevel=0.01, bevel_segments=2, mat='wood_oak', at=(0, H - 0.015, 0))
dw = (W - 0.06) / 3
for i in range(3):
    x = -W / 2 + 0.03 + dw * (i + 0.5)
    box(f'door_{i}', (dw - 0.012, H - 0.17, 0.02), bevel=0.008, bevel_segments=2, mat='wood_oak', at=(x, 0.12 + (H - 0.15) / 2, D / 2))
    box(f'handle_{i}', (0.12, 0.012, 0.016), bevel=0.004, bevel_segments=1, mat='metal_dark', at=(x, H - 0.085, D / 2 + 0.018))
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    cylinder(f'leg_{s}', r=0.02, r2=0.014, h=0.12, segments=8, mat='wood_oak', at=(sx * (W / 2 - 0.08), 0.06, sz * (D / 2 - 0.06))).rotate(z=sx * -8, x=sz * 8)
TY = H
box('tv_foot', (0.4, 0.015, 0.22), bevel=0.006, bevel_segments=2, mat='metal_dark', at=(0, TY + 0.0075, -0.02))
box('tv_neck', (0.06, 0.12, 0.03), bevel=0.006, bevel_segments=1, mat='metal_dark', at=(0, TY + 0.075, -0.06))
TW, TH = 1.3, 0.76
box('tv_frame', (TW, TH, 0.04), bevel=0.01, bevel_segments=2, mat='tv_black', at=(0, TY + 0.1 + TH / 2, -0.04))
box('tv_screen', (TW - 0.03, TH - 0.03, 0.004), mat='tv_screen', at=(0, TY + 0.1 + TH / 2 + 0.0, -0.04 + 0.02 + 0.002))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
