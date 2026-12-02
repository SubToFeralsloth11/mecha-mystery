from modelz import *

quality(32)
ground_plane(False)
material('hat_black', color='#1b1b1f', rough=0.55)
material('hat_red', color='#d62839', rough=0.5)

# sits on a r=0.2 head sphere at origin: underside y=0.16
brim = revolve('brim', [(0.0, 0.16), (0.2, 0.16), (0.215, 0.168), (0.21, 0.178), (0.0, 0.175)], mat='hat_black')
crown = revolve('crown', [(0.0, 0.17), (0.13, 0.17), (0.14, 0.37), (0.138, 0.382), (0.13, 0.39), (0.0, 0.39)], mat='hat_black')
band = tube('band', r=0.1365, thickness=0.004, h=0.045, at=(0, 0.2 + 0.0225, 0), mat='hat_red')
expect('*', max_tris=4000)
expect('brim', min=(None, 0.16, None), center=(0, None, 0), tol=0.002)
