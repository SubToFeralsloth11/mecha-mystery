import math, random
from modelz import *

quality(20)
random.seed(3)
material('pot_terracotta', color='#c4693d', rough=0.8)
material('pot_rim', color='#b15c33', rough=0.8)
material('soil', color='#3b281c', rough=1.0)
material('leaf_green', color='#4a9a3e', rough=0.6)
material('stem_green', color='#3d6e2c', rough=0.7)

revolve('pot', [(0, 0), (0.15, 0), (0.19, 0.34), (0, 0.34)], mat='pot_terracotta')
revolve('pot_rim', [(0.17, 0.32), (0.215, 0.32), (0.215, 0.4), (0.17, 0.4)], mat='pot_rim')
cylinder('soil', r=0.18, h=0.02, at=(0, 0.38, 0), segments=20, mat='soil')
leaves, stems = [], []
n = 22
for i in range(n):
    a = i * 137.5 + random.uniform(-10, 10)
    top = 0.66 + (i / n) * 0.52 + random.uniform(-0.04, 0.04)
    reach = 0.04 + 0.06 * (1 - i / n)
    ar = math.radians(a)
    tip = (reach * math.cos(ar), top, reach * math.sin(ar))
    stems.append(sweep(f'stem_{i}', circle2d(0.007, 5), spline([(0, 0.38, 0), (tip[0] * 0.4, (0.38 + top) / 2, tip[2] * 0.4), tip], n=5), mat='stem_green'))
    L = 0.24 - 0.07 * (i / n)
    leaf = sphere(f'leaf_{i}', size=(0.16, 0.025, L), segments=7, mat='leaf_green')
    # leaf points outward and tilts up ~35 deg
    leaf.rotate(x=-38 + random.uniform(-8, 8)).move(0, 0, L / 2 - 0.02)
    leaf.rotate(y=90 - a, about=(0, 0, 0)).move(*tip)
    leaves.append(leaf)
join(leaves[0], *leaves[1:]).rename('leaves')
join(stems[0], *stems[1:]).rename('stems')

expect('*', on_ground=True, max_tris=4000)
expect('*', size=(0.5, 1.2, 0.5), tol=0.08)
