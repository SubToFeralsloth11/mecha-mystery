from modelz import *

quality(32)
ground_plane(False)
material('cap_red', color='#e02b35', rough=0.7)
material('cap_white', color='#f4f4f4', rough=0.6)

# baseball cap, brim toward +Z, underside y~0.15
dome = hemisphere('dome', r=0.165, at=(0, 0.15, 0), mat='cap_red').scale((1, 0.72, 1.04), about='bottom')
dome.to(y=0.15, anchor='bottom')
brim = extrude('brim', ellipse2d(0.12, 0.11), depth=0.012, plane='xz', mat='cap_red')
brim.to(y=0.15, z=0.155, anchor='bottom')
brim.rotate(x=7, about='back')
button = sphere('button', size=(0.035, 0.016, 0.035), at=(0, 0.15 + 0.165 * 0.72, 0), mat='cap_red')
logo = cylinder('logo', r=0.032, h=0.006, axis='z', mat='cap_white', at=(0, 0.212, 0.142)).rotate(x=-40)
expect('*', max_tris=4000)
expect('dome', min=(None, 0.15, None), tol=0.002)
