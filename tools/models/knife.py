from modelz import *

quality(24)
ground_plane(False)
material('steel_blade', color='#c9d0d8', metal=1.0, rough=0.25)
material('knife_grip', color='#2a2d33', rough=0.6)

# grip centered at origin, blade along +Y; total length 0.32 (y -0.075 .. 0.245)
grip = capsule('grip', r=0.017, h=0.125, at=(0, 0, 0), mat='knife_grip').scale((1, 1, 0.75))
for i, y in enumerate((-0.03, 0.0, 0.03)):
    ring = torus(f"grip_ring_{i}", R=0.017, r=0.0035, ring_segments=8, at=(0, y, 0)).scale((1, 1, 0.75))
    join(grip, ring)
pommel = sphere('pommel', size=(0.036, 0.03, 0.03), at=(0, -0.06, 0), mat='steel_blade')
guard = box('guard', (0.085, 0.014, 0.022), bevel=0.006, at=(0, 0.068, 0), mat='steel_blade')

blade_profile = spline([(-0.017, 0.075), (0.022, 0.075), (0.026, 0.14), (0.022, 0.195), (0.008, 0.232),
                        (-0.017, 0.245), (-0.011, 0.215), (-0.017, 0.19)], n=40, closed=True)
blade = extrude('blade', blade_profile, depth=0.01, center=False, mat='steel_blade')
blade.to(z=0)
import numpy as np


def sharpen(p):
    # thin toward the cutting edge (+X) for a ground-edge look
    t = np.clip((p[:, 0] + 0.005) / 0.03, 0, 1)
    p = p.copy()
    p[:, 2] *= 1 - 0.75 * t
    return p


warp(blade, sharpen, edge=0.012)

expect('pommel', min=(None, -0.075, None), tol=0.003)
expect('blade', max=(None, 0.245, None), tol=0.003)
expect('grip', center=(0, 0, 0), tol=0.004)
print(info())
expect('*', max_tris=4000)
