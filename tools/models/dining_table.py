from modelz import *

quality(16)
material('wood_dark', color='#5a3620', rough=0.45)
material('wood_dark_trim', color='#43281a', rough=0.5)

W, H, D = 2.0, 0.76, 1.0
box('table_top', (W, 0.05, D), bevel=0.012, bevel_segments=3, mat='wood_dark', at=(0, H - 0.025, 0))
box('apron', (W - 0.24, 0.1, D - 0.24), bevel=0.005, bevel_segments=1, mat='wood_dark_trim', at=(0, H - 0.05 - 0.05, 0))
prof = [(0, 0), (0.028, 0), (0.032, 0.03), (0.026, 0.06), (0.03, 0.35), (0.04, 0.5), (0.038, 0.6), (0.045, 0.62), (0.045, 0.71), (0, 0.71)]
leg = revolve('leg_fl', prof, segments=12, mat='wood_dark_trim').to(x=-(W / 2 - 0.15), z=D / 2 - 0.15, anchor='bottom').ground()
mirror(leg, 'x'); mirror(['leg_fl', 'leg_fr'], 'z')

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(2.0, 0.76, 1.0))
