from modelz import *

quality(16)
material('stone_grey', color='#a39d92', rough=0.9)
material('stone_hearth', color='#857e74', rough=0.85)
material('wood_mantel', color='#5b3a24', rough=0.5)
material('soot_black', color='#131010', rough=1.0)
material('log_bark', color='#5a3b25', rough=0.95)
material('ember_glow', color='#ff6a1a', emissive='#ff5a10')
material('iron_dark', color='#2b2b2e', metal=1.0, rough=0.5)

W, H, D = 1.6, 1.2, 0.5
ZB, ZF = -0.25, 0.15  # stone body back/front
body = box('stone_body', (W - 0.1, H - 0.12, ZF - ZB), bevel=0.02, bevel_segments=2, mat='stone_grey', at=(0, 0.05 + (H - 0.12) / 2, (ZB + ZF) / 2))
OB, OT = 0.08, 0.7
cut(body, box('opening_tool', (0.82, OT - OB + 0.01, 0.5), at=(0, (OB + OT) / 2, ZF + 0.25 - 0.3)))
fb = box('firebox', (0.8, OT - OB, 0.3), mat='soot_black', at=(0, (OB + OT) / 2, ZF - 0.15))
shell(fb, 0.012, open='front')
box('hearth', (W - 0.04, 0.08, D), bevel=0.015, bevel_segments=2, mat='stone_hearth', at=(0, 0.04, 0))
box('mantel', (W, 0.07, D), bevel=0.015, bevel_segments=2, mat='wood_mantel', at=(0, H - 0.035, 0))
box('mantel_trim', (W - 0.12, 0.08, 0.06), bevel=0.01, bevel_segments=2, mat='wood_mantel', at=(0, H - 0.11, ZF + 0.03))
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'pilaster_{s}', (0.14, H - 0.08 - 0.15 - 0.0, 0.06), bevel=0.01, bevel_segments=2, mat='stone_hearth', at=(sx * 0.6, 0.08 + (H - 0.23) / 2, ZF + 0.03))
cylinder('log_0', r=0.05, h=0.36, axis='x', segments=10, mat='log_bark', at=(-0.06, 0.135, -0.02)).rotate(y=28)
cylinder('log_1', r=0.05, h=0.36, axis='x', segments=10, mat='log_bark', at=(0.06, 0.135, -0.03)).rotate(y=-28)
cylinder('log_2', r=0.045, h=0.34, axis='x', segments=10, mat='log_bark', at=(0, 0.215, -0.03))
box('embers', (0.46, 0.02, 0.2), bevel=0.008, bevel_segments=1, mat='ember_glow', at=(0, 0.095, -0.03))
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'andiron_{s}', (0.025, 0.1, 0.24), bevel=0.006, bevel_segments=1, mat='iron_dark', at=(sx * 0.27, 0.135, -0.01))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(1.6, 1.2, 0.5), tol=0.01)
