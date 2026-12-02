from modelz import *

quality(20)
material('porcelain_white', color='#f5f4f0', rough=0.15)
material('tub_inner', color='#e7eef0', rough=0.1)
material('metal_brass', color='#c39b4a', metal=1.0, rough=0.25)

L, Wd, Ht = 1.7, 0.78, 0.6  # length along x
tub = box('tub_shell', (L, Ht - 0.12, Wd), bevel=0.16, bevel_segments=4, mat='porcelain_white', at=(0, 0.12 + (Ht - 0.12) / 2, 0))
cut(tub, box('tub_cavity', (L - 0.12, 0.6, Wd - 0.12), bevel=0.14, bevel_segments=4, at=(0, 0.17 + 0.3, 0)))
box('tub_water_floor', (L - 0.36, 0.01, Wd - 0.32), mat='tub_inner', at=(0, 0.175, 0))
torus('tub_rim', R=0.5, r=0.025, segments=40, ring_segments=8, mat='porcelain_white').scale((L - 0.07, 1, Wd - 0.07)).to(y=Ht - 0.016)
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    revolve(f'claw_foot_{s}', [(0, 0), (0.05, 0), (0.05, 0.02), (0.025, 0.06), (0.035, 0.14), (0, 0.14)], segments=12, mat='metal_brass').to(x=sx * (L / 2 - 0.25), z=sz * (Wd / 2 - 0.14), anchor='bottom').ground()
sweep('faucet_spout', circle2d(0.016, 10), spline([(-L / 2 + 0.035, Ht - 0.03, 0), (-L / 2 + 0.035, Ht + 0.2, 0), (-L / 2 + 0.13, Ht + 0.24, 0), (-L / 2 + 0.2, Ht + 0.16, 0)], n=12), mat='metal_brass')
for sz, s in ((1, 'f'), (-1, 'b')):
    cylinder(f'tap_{s}', r=0.025, h=0.05, segments=12, mat='metal_brass', at=(-L / 2 + 0.035, Ht + 0.0, sz * 0.09))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
