from modelz import *

quality(40)
ground_plane(False)
material('gold', color='#ffc93c', metal=1.0, rough=0.28)

# axis along Z, 0.3 m diameter, 0.04 thick, raised rim and star on both faces
T = 0.02  # half thickness
profile = [(0.0, -0.012), (0.118, -0.012), (0.124, -T), (0.142, -T), (0.15, -0.012),
           (0.15, 0.012), (0.142, T), (0.124, T), (0.118, 0.012), (0.0, 0.012)]
coin = revolve('coin', profile, axis='z', mat='gold')
star_f = extrude('star_front', star2d(0.085, 0.038, 5), depth=0.008, scale_top=0.7, mat='gold')
star_f.to(z=0.012, anchor='back')
join(coin, star_f)
star_b = extrude('star_back', star2d(0.085, 0.038, 5), depth=0.008, scale_top=0.7, mat='gold')
star_b.rotate(y=180).to(z=-0.012, anchor='front')
join(coin, star_b)
expect('coin', size=(0.3, 0.3, 0.04), center=(0, None, 0), tol=0.002)
expect('*', max_tris=4000)
