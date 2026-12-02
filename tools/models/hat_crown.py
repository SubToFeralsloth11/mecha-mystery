from modelz import *
import math

quality(20)
ground_plane(False)
material('gold', color='#ffc93c', metal=1.0, rough=0.28)
material('gem_red', color='#e0193a', rough=0.08, metal=0.1)
material('gem_blue', color='#2f7bff', rough=0.08, metal=0.1)

# ring band sitting on the head sphere: underside y=0.16
band = tube('band', r=0.14, thickness=0.018, h=0.07, at=(0, 0.195, 0), mat='gold')
lip = torus('base_lip', R=0.14, r=0.01, ring_segments=8, at=(0, 0.163, 0), mat='gold')
spike = cone('spike', r=0.03, h=0.07, at=(0, 0.265, 0.13), mat='gold')
ball = sphere('spike_ball', r=0.014, at=(0, 0.298, 0.13), mat='gold')
join(spike, ball)
spike.rotate(x=8, about=(0, 0.23, 0.13))
radial('spike', 5, axis='y')
gem = sphere('gem_front', size=(0.04, 0.04, 0.02), at=(0, 0.195, 0.14), mat='gem_red')
for i in range(1, 5):
    a = math.radians(i * 72)
    sphere(f'gem_{i}', size=(0.03, 0.03, 0.016), mat='gem_blue' if i % 2 else 'gem_red',
           at=(math.sin(a) * 0.14, 0.195, math.cos(a) * 0.14)).rotate(y=i * 72)
expect('*', max_tris=4000)
expect('band', min=(None, 0.16, None), tol=0.002)
