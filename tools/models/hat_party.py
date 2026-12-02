from modelz import *

quality(32)
ground_plane(False)
material('party_pink', color='#ff4fa3', rough=0.5)
material('party_yellow', color='#ffd93b', rough=0.5)
material('party_cyan', color='#3fd8ff', rough=0.5)

# striped cone, underside at y=0.16
H, R0, Y0, N = 0.26, 0.1, 0.16, 5
mats = ['party_pink', 'party_yellow']
for i in range(N):
    y0 = Y0 + H * i / N
    y1 = Y0 + H * (i + 1) / N
    r0 = R0 * (1 - i / N)
    r1 = R0 * (1 - (i + 1) / N)
    cylinder(f'stripe_{i}', r=r0, r2=r1, h=y1 - y0, at=(0, (y0 + y1) / 2, 0), mat=mats[i % 2])
pom = sphere('pompom', r=0.03, at=(0, Y0 + H + 0.01, 0), mat='party_cyan')
rim = torus('rim', R=R0, r=0.008, ring_segments=8, at=(0, Y0 + 0.004, 0), mat='party_cyan')
expect('*', max_tris=4000)
expect('stripe_0', min=(None, 0.16, None), tol=0.002)
