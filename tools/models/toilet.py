from modelz import *

quality(24)
material('porcelain_white', color='#f5f4f0', rough=0.15)
material('seat_white', color='#ecebe6', rough=0.3)
material('chrome', color='#e3e4e6', metal=1.0, rough=0.12)

# bowl: oval loft (wide toward the back, narrows to the floor)
def oval(rx, rz, cz=0.0):
    return ellipse2d(rx, rz, segments=28, center=(0, cz))
loft('bowl', [(0.0, oval(0.12, 0.16, 0.06)), (0.2, oval(0.15, 0.2, 0.08)), (0.38, oval(0.19, 0.25, 0.1)), (0.4, oval(0.19, 0.25, 0.1))], points=28, mat='porcelain_white')
cut('bowl', loft('bowl_inside', [(0.18, oval(0.06, 0.08, 0.11)), (0.42, oval(0.16, 0.22, 0.1))], points=28))
torus('seat', R=0.5, r=0.025, segments=32, ring_segments=8, mat='seat_white').scale((0.34, 0.9, 0.44)).to(y=0.4 + 0.011, z=0.1)
box('tank', (0.42, 0.38, 0.18), bevel=0.03, bevel_segments=3, mat='porcelain_white', at=(0, 0.4 + 0.19, -0.2 - 0.0))
box('tank_lid', (0.45, 0.04, 0.2), bevel=0.015, bevel_segments=2, mat='porcelain_white', at=(0, 0.79, -0.2))
box('tank_neck', (0.24, 0.12, 0.12), bevel=0.02, bevel_segments=2, mat='porcelain_white', at=(0, 0.36, -0.17))
box('seat_hinge', (0.18, 0.03, 0.05), bevel=0.008, bevel_segments=1, mat='seat_white', at=(0, 0.41, -0.1))
box('flush_lever', (0.06, 0.015, 0.02), bevel=0.004, bevel_segments=1, mat='chrome', at=(-0.16, 0.72, -0.1))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
