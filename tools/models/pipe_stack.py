import math
from modelz import *

quality(20)
material('pipe_green', color='#3f7d5a', metal=0.5, rough=0.4)
material('pipe_inside', color='#2a2d30', metal=0.6, rough=0.6)
material('wood_sleeper', color='#8a6338', rough=0.85)
material('strap_yellow', color='#f2b51d', rough=0.6)

R, L = 0.12, 2.0
GAP = 0.005
SY = 0.1  # sleeper height
for k, x in enumerate((-0.65, 0.65)):
    box(f'sleeper_{k}', (0.14, SY, 0.9), bevel=0.008, bevel_segments=1, mat='wood_sleeper', at=(x, SY / 2, 0))
idx = 0
for row, n in enumerate((3, 2, 1)):
    y = SY + R + row * (2 * R + GAP) * math.sqrt(3) / 2
    for i in range(n):
        z = (i - (n - 1) / 2) * (2 * R + GAP)
        tube(f'pipe_{idx}', r=R, h=L, thickness=0.012, axis='x', mat='pipe_green', at=(0, y, z))
        cylinder(f'pipe_bore_{idx}', r=R - 0.012, h=L - 0.04, axis='x', segments=16, mat='pipe_inside', at=(0, y, z))
        idx += 1
for k, x in enumerate((-0.65, 0.65)):
    for sz, s in ((1, 'f'), (-1, 'b')):
        wedge(f'chock_{k}_{s}', (0.12, 0.08, 0.08), mat='wood_sleeper').rotate(y=180 if sz < 0 else 0).to(x=x, y=SY, anchor='bottom').snap('back' if sz > 0 else 'front', to=get('pipe_0' if sz < 0 else 'pipe_2'), at='front' if sz > 0 else 'back', axes='z')
    strap_r = 3 * R + GAP + 0.01
    top_y = SY + R + 2 * (2 * R + GAP) * math.sqrt(3) / 2 + R
    sweep(f'strap_{k}', rect2d(0.05, 0.006), [(x, SY, -strap_r), (x, SY + R, -strap_r), (x, top_y + 0.004, -0.0), (x, SY + R, strap_r), (x, SY, strap_r)], mat='strap_yellow')
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
