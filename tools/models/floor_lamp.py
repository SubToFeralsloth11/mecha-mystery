from modelz import *

quality(24)
material('metal_brass', color='#b88d3e', metal=1.0, rough=0.3)
material('lamp_shade', color='#f3e7c8', rough=0.85)
material('bulb_warm', color='#fff3d0', emissive='#ffd890')

revolve('lamp_base', [(0, 0), (0.17, 0), (0.17, 0.02), (0.14, 0.045), (0.03, 0.06), (0, 0.06)], mat='metal_brass')
cylinder('lamp_pole', r=0.015, h=1.45, at=(0, 0.06 + 0.725, 0), segments=12, mat='metal_brass')
cylinder('pole_collar', r=0.025, h=0.04, at=(0, 0.7, 0), segments=12, mat='metal_brass')
sphere('lamp_bulb', r=0.05, segments=12, at=(0, 1.5, 0), mat='bulb_warm')
revolve('lamp_shade', [(0.24, 1.38), (0.245, 1.38), (0.155, 1.72), (0.15, 1.72)], mat='lamp_shade')
# spider arms holding the shade
for i in range(3):
    box(f'shade_spoke_{i}', (0.16, 0.008, 0.008), mat='metal_brass', at=(0.08, 1.7, 0)).rotate(y=i * 120, about=(0, 1.7, 0))
cylinder('pole_top', r=0.02, h=0.2, at=(0, 1.61, 0), segments=12, mat='metal_brass')

expect('*', on_ground=True, max_tris=4000)
