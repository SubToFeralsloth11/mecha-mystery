from modelz import *

quality(48)
ground_plane(False)
material('halo_glow', color='#fff3a8', emissive='#ffe066', rough=0.3)

halo = torus('halo', R=0.13, r=0.018, ring_segments=12, at=(0, 0.32, 0), mat='halo_glow')
expect('halo', center=(0, 0.32, 0), max_tris=4000)
