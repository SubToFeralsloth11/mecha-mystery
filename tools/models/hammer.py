from modelz import *

quality(20)
ground_plane(False)
material('hammer_head', color='#ffc61a', rough=0.4)
material('hammer_stripe', color='#151515', rough=0.5)
material('hammer_handle', color='#3a3e46', metal=0.6, rough=0.4)
material('hammer_grip', color='#1e1f22', rough=0.8)

# grip region around origin, handle along +Y, total height 0.85 (y -0.09 .. 0.76)
pommel = sphere('pommel', r=0.04, at=(0, -0.05, 0), mat='hammer_handle')
grip = cylinder('grip', r=0.03, h=0.18, bevel=0.008, segments=16, at=(0, 0.05, 0), mat='hammer_grip')
for i, y in enumerate((0.0, 0.05, 0.1)):
    join(grip, torus(f'grip_rib_{i}', R=0.03, r=0.006, segments=16, ring_segments=6, at=(0, y, 0)))
shaft = cylinder('shaft', r=0.022, h=0.42, at=(0, 0.33, 0), mat='hammer_handle')
collar = cylinder('collar', r=0.038, h=0.04, bevel=0.01, at=(0, 0.52, 0), mat='hammer_handle')

HY = 0.65
head = cylinder('head', r=0.11, h=0.32, axis='z', bevel=0.03, at=(0, HY, 0), mat='hammer_head')
for i, z in enumerate((-0.09, 0.0, 0.09)):
    cut(head, tube(f'groove_{i}', r=0.12, thickness=0.012, h=0.03, axis='z', at=(0, HY, z)))
    tube(f'stripe_{i}', r=0.1115, thickness=0.0035, h=0.03, axis='z', at=(0, HY, z), mat='hammer_stripe')
cap_f = cylinder('bumper_front', r=0.085, h=0.03, axis='z', bevel=0.012, at=(0, HY, 0.168), mat='hammer_stripe')
mirror(cap_f, 'z')

expect('*', max_tris=4000)
expect('pommel', min=(None, -0.09, None), tol=0.002)
expect('head', max=(None, 0.76, None), tol=0.003)
print(info())
