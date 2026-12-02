from modelz import *

quality(16)
material('wood_butcher', color='#c9965a', rough=0.55)
material('steel_frame', color='#4b5560', metal=0.7, rough=0.45)
material('vise_blue', color='#2f62b0', metal=0.4, rough=0.4)
material('tool_steel', color='#b9bec4', metal=1.0, rough=0.3)
material('grip_red', color='#cf2f2a', rough=0.5)
material('grip_yellow', color='#f0b81d', rough=0.5)
material('wood_handle', color='#9a6a3c', rough=0.6)

W, H, D = 2.0, 0.95, 0.8
box('bench_top', (W, 0.06, D), bevel=0.01, bevel_segments=2, mat='wood_butcher', at=(0, H - 0.03, 0))
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    box(f'leg_{s}', (0.06, H - 0.06, 0.06), bevel=0.005, bevel_segments=1, mat='steel_frame', at=(sx * (W / 2 - 0.08), (H - 0.06) / 2, sz * (D / 2 - 0.08)))
for sz, s in ((1, 'f'), (-1, 'b')):
    box(f'rail_{s}', (W - 0.16, 0.06, 0.04), mat='steel_frame', at=(0, H - 0.09, sz * (D / 2 - 0.08)))
box('lower_shelf', (W - 0.16, 0.025, D - 0.1), mat='steel_frame', at=(0, 0.2, 0))
box('drawer_unit', (0.55, 0.22, D - 0.16), bevel=0.006, bevel_segments=1, mat='steel_frame', at=(0.55, H - 0.06 - 0.11 - 0.06, 0.0))
box('drawer_front', (0.5, 0.16, 0.02), bevel=0.006, bevel_segments=1, mat='vise_blue', at=(0.55, H - 0.06 - 0.17, D / 2 - 0.08 + 0.01))
box('drawer_pull', (0.16, 0.02, 0.02), mat='tool_steel', at=(0.55, H - 0.06 - 0.17, D / 2 - 0.08 + 0.03))
# vise at front-left corner
VX = -0.7
box('vise_base', (0.2, 0.05, 0.22), bevel=0.01, bevel_segments=2, mat='vise_blue', at=(VX, H + 0.025, 0.18))
box('vise_body', (0.12, 0.08, 0.28), bevel=0.01, bevel_segments=2, mat='vise_blue', at=(VX, H + 0.09, 0.2))
box('vise_jaw_fixed', (0.18, 0.1, 0.04), bevel=0.008, bevel_segments=2, mat='vise_blue', at=(VX, H + 0.1, 0.1))
box('vise_jaw_moving', (0.18, 0.1, 0.05), bevel=0.008, bevel_segments=2, mat='vise_blue', at=(VX, H + 0.1, 0.36))
cylinder('vise_screw', r=0.012, h=0.12, axis='z', segments=8, mat='tool_steel', at=(VX, H + 0.08, 0.44))
cylinder('vise_handle', r=0.008, h=0.24, axis='x', segments=8, mat='tool_steel', at=(VX, H + 0.08, 0.5))
# hammer
cylinder('hammer_handle', r=0.014, h=0.3, axis='x', segments=8, mat='wood_handle', at=(-0.15, H + 0.014, 0.15)).rotate(y=20)
box('hammer_head', (0.03, 0.03, 0.12), bevel=0.005, bevel_segments=1, mat='tool_steel', at=(0.0, H + 0.015, 0.0)).rotate(y=20).snap('center', to=get('hammer_handle').point('right'))
# wrench
w = box('wrench_shaft', (0.22, 0.01, 0.025), bevel=0.004, bevel_segments=1, mat='tool_steel', at=(0.2, H + 0.005, 0.18)).rotate(y=-35)
torus('wrench_ring', R=0.022, r=0.008, segments=12, ring_segments=6, mat='tool_steel').snap('center', to=w.point('right')).ground(H)
# screwdrivers
for i, (x, mat) in enumerate(((0.5, 'grip_red'), (0.58, 'grip_yellow'))):
    cylinder(f'screwdriver_{i}_grip', r=0.015, h=0.1, axis='z', segments=8, mat=mat, at=(x, H + 0.015, 0.2 + 0.05))
    cylinder(f'screwdriver_{i}_shaft', r=0.004, h=0.12, axis='z', segments=6, mat='tool_steel', at=(x, H + 0.015, 0.2 - 0.06))
# toolbox at the back right
box('toolbox', (0.45, 0.2, 0.22), bevel=0.012, bevel_segments=2, mat='grip_red', at=(0.6, H + 0.1, -0.22))
sweep('toolbox_handle', circle2d(0.008, 6), [(0.5, H + 0.2, -0.22), (0.5, H + 0.25, -0.22), (0.7, H + 0.25, -0.22), (0.7, H + 0.2, -0.22)], mat='steel_frame')
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('bench_top', max=(None, 0.95, None))
