from modelz import *

quality(16)
material('wood_dark', color='#5a3620', rough=0.45)
material('fabric_burgundy', color='#7d2738', rough=0.85)

SW, SD, SH = 0.46, 0.46, 0.45
box('seat_frame', (SW, 0.04, SD), bevel=0.008, bevel_segments=2, mat='wood_dark', at=(0, SH - 0.06, 0))
box('seat_cushion', (SW - 0.03, 0.05, SD - 0.03), bevel=0.02, bevel_segments=3, mat='fabric_burgundy', at=(0, SH - 0.025, 0.0))
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'leg_f{s}', (0.04, SH - 0.08, 0.04), bevel=0.006, bevel_segments=1, mat='wood_dark', at=(sx * (SW / 2 - 0.03), (SH - 0.08) / 2, SD / 2 - 0.03))
    box(f'leg_back_{s}', (0.04, 0.96, 0.04), bevel=0.006, bevel_segments=1, mat='wood_dark', at=(sx * (SW / 2 - 0.03), 0.48, -SD / 2 + 0.03)).rotate(x=-4, about='bottom')
    box(f'stretcher_{s}', (0.025, 0.025, SD - 0.08), mat='wood_dark', at=(sx * (SW / 2 - 0.03), 0.14, 0))
box('back_top_rail', (SW - 0.04, 0.09, 0.03), bevel=0.01, bevel_segments=2, mat='wood_dark', at=(0, 0.9, -SD / 2 + 0.005))
for i, x in enumerate((-0.11, 0, 0.11)):
    box(f'back_slat_{i}', (0.035, 0.34, 0.02), bevel=0.005, bevel_segments=1, mat='wood_dark', at=(x, 0.68, -SD / 2 + 0.018))
box('back_low_rail', (SW - 0.04, 0.04, 0.03), mat='wood_dark', at=(0, 0.49, -SD / 2 + 0.025))

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
