from modelz import *

quality(28)
material('cone_orange', color='#f2661b', rough=0.5)
material('reflective_white', color='#f4f4f0', rough=0.25)
material('cone_base_black', color='#1d1d1f', rough=0.8)

box('cone_base', (0.38, 0.03, 0.38), bevel=0.03, bevel_segments=3, mat='cone_base_black', at=(0, 0.015, 0))
revolve('cone_body', [(0, 0.03), (0.15, 0.03), (0.025, 0.72), (0, 0.72)], mat='cone_orange')
def r_at(y):
    return 0.15 + (0.025 - 0.15) * (y - 0.03) / 0.69
for nm, y0, y1 in (('reflective_band_low', 0.3, 0.38), ('reflective_band_high', 0.48, 0.54)):
    revolve(nm, [(r_at(y0) - 0.004, y0), (r_at(y0) + 0.003, y0), (r_at(y1) + 0.003, y1), (r_at(y1) - 0.004, y1)], mat='reflective_white')
expect('*', on_ground=True, max_tris=4000)
