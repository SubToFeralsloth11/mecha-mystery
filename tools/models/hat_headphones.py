from modelz import *
import math

quality(20)
ground_plane(False)
material('hp_shell', color='#2b2f3a', rough=0.4, metal=0.2)
material('hp_accent', color='#38e8ff', emissive='#1aa8c0', rough=0.3)
material('hp_pad', color='#16171b', rough=0.85)

# over-ear: cups centered at x=+-0.2 (outer shell), band over the top of the head
Rb = 0.225
pts = [(math.cos(math.radians(a)) * Rb, 0.02 + math.sin(math.radians(a)) * Rb * 0.98, 0)
       for a in range(-5, 186, 15)]
band = sweep('band', rect2d(0.016, 0.04, r=0.006, segments=3), pts, mat='hp_shell')
cushion = sweep('band_cushion', rect2d(0.012, 0.03, r=0.005, segments=3),
                [(math.cos(math.radians(a)) * (Rb - 0.014), 0.02 + math.sin(math.radians(a)) * (Rb - 0.014) * 0.98, 0)
                 for a in range(45, 136, 10)], mat='hp_pad')
cup_l = cylinder('cup_l', r=0.075, h=0.05, axis='x', bevel=0.018, at=(0.225, 0.0, 0), mat='hp_shell')
pad_l = cylinder('pad_l', r=0.068, h=0.025, axis='x', bevel=0.01, at=(0.19, 0.0, 0), mat='hp_pad')
ring_l = torus('accent_l', R=0.045, r=0.007, axis='x', ring_segments=8, at=(0.251, 0.0, 0), mat='hp_accent')
mirror(['cup_l', 'pad_l', 'accent_l'], 'x')
expect('*', max_tris=4000)
expect('cup_l', center=(0.225, 0, 0), tol=0.002)
