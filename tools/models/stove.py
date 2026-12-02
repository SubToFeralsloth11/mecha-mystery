from modelz import *

quality(20)
material('stove_enamel', color='#efeee8', rough=0.3)
material('cooktop_black', color='#18181a', rough=0.2)
material('burner_iron', color='#3a3a3d', metal=0.8, rough=0.5)
material('oven_glass', color='#20262c', rough=0.05)
material('handle_chrome', color='#e8e8ea', metal=1.0, rough=0.12)
material('knob_black', color='#1f1f21', rough=0.4)

W, H, D = 0.8, 0.92, 0.65
box('body', (W, 0.8, D - 0.03), bevel=0.012, bevel_segments=2, mat='stove_enamel', at=(0, 0.46, -0.015))
box('plinth', (W - 0.04, 0.06, D - 0.08), mat='cooktop_black', at=(0, 0.03, -0.03))
box('cooktop', (W, 0.04, D - 0.03), bevel=0.01, bevel_segments=2, mat='cooktop_black', at=(0, 0.88, -0.015))
bur = []
for i, (x, z, r) in enumerate(((-0.19, 0.13, 0.09), (0.19, 0.13, 0.075), (-0.19, -0.15, 0.075), (0.19, -0.15, 0.09))):
    bur.append(torus(f'burner_ring_{i}', R=r, r=0.012, segments=20, ring_segments=6, mat='burner_iron', at=(x, 0.912, z)))
    bur.append(cylinder(f'burner_cap_{i}', r=0.035, h=0.02, segments=14, mat='burner_iron', at=(x, 0.91, z)))
join(bur[0], *bur[1:]).rename('burners')
box('control_panel', (W - 0.04, 0.1, 0.02), bevel=0.006, bevel_segments=1, mat='stove_enamel', at=(0, H - 0.14, D / 2 - 0.02))
kn = []
for i, x in enumerate((-0.27, -0.15, 0.15, 0.27)):
    kn.append(cylinder(f'knob_{i}', r=0.025, h=0.03, axis='z', segments=14, mat='knob_black', at=(x, H - 0.14, D / 2 + 0.005)))
join(kn[0], *kn[1:]).rename('knobs')
box('oven_door', (W - 0.04, 0.55, 0.03), bevel=0.012, bevel_segments=2, mat='stove_enamel', at=(0, 0.1 + 0.275 + 0.02, D / 2 - 0.015))
box('oven_window', (W - 0.24, 0.26, 0.01), bevel=0.01, bevel_segments=2, mat='oven_glass', at=(0, 0.36, D / 2 + 0.002))
sweep('oven_handle', circle2d(0.011, 10), [(-0.3, 0.63, D / 2 - 0.0), (-0.3, 0.63, D / 2 + 0.04), (0.3, 0.63, D / 2 + 0.04), (0.3, 0.63, D / 2 - 0.0)], mat='handle_chrome')
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(0.8, 0.92, None), tol=0.01)
