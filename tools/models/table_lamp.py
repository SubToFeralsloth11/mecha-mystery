from modelz import *

quality(24)
material('ceramic_blue', color='#4f7fb8', rough=0.25)
material('metal_brass', color='#b88d3e', metal=1.0, rough=0.3)
material('lamp_shade', color='#f3e7c8', rough=0.85)
material('bulb_warm', color='#fff3d0', emissive='#ffd890')

revolve('lamp_base', spline([(0.0, 0.0), (0.07, 0.0), (0.075, 0.015), (0.11, 0.1), (0.1, 0.2), (0.05, 0.27), (0.035, 0.3), (0.0, 0.3)], n=24), mat='ceramic_blue')
cylinder('lamp_neck', r=0.012, h=0.1, at=(0, 0.35, 0), segments=10, mat='metal_brass')
sphere('lamp_bulb', r=0.035, segments=12, at=(0, 0.41, 0), mat='bulb_warm')
revolve('lamp_shade', [(0.17, 0.33), (0.175, 0.33), (0.11, 0.55), (0.105, 0.55)], mat='lamp_shade')
for i in range(3):
    box(f'shade_spoke_{i}', (0.11, 0.006, 0.006), mat='metal_brass', at=(0.055, 0.54, 0)).rotate(y=i * 120, about=(0, 0.54, 0))
cylinder('neck_top', r=0.008, h=0.1, at=(0, 0.49, 0), segments=8, mat='metal_brass')

select('*').ground()
expect('*', on_ground=True, max_tris=4000)
