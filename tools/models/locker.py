from modelz import *

quality(12)
material('locker_blue', color='#3a6e9f', metal=0.5, rough=0.4)
material('locker_blue_door', color='#4680b6', metal=0.5, rough=0.35)
material('locker_dark', color='#23272c', metal=0.4, rough=0.6)
material('handle_chrome', color='#dfe1e4', metal=1.0, rough=0.15)
material('label_white', color='#f1f1ee', rough=0.6)

W, H, D = 0.5, 1.9, 0.5
box('locker_body', (W, H - 0.08, D - 0.02), bevel=0.008, bevel_segments=1, mat='locker_blue', at=(0, 0.08 + (H - 0.08) / 2, -0.01))
box('locker_plinth', (W - 0.02, 0.08, D - 0.06), mat='locker_dark', at=(0, 0.04, -0.02))
door = box('locker_door', (W - 0.04, H - 0.14, 0.02), bevel=0.006, bevel_segments=1, mat='locker_blue_door', at=(0, 0.11 + (H - 0.14) / 2, D / 2 - 0.01))
vents = []
for blk, y0 in (('top', 1.62), ('low', 0.3)):
    for i in range(5):
        vents.append(box(f'vent_{blk}_{i}', (0.26, 0.016, 0.02), at=(0, y0 + i * 0.035, D / 2)))
cut(door, *vents)
box('handle_plate', (0.05, 0.16, 0.008), bevel=0.003, bevel_segments=1, mat='handle_chrome', at=(W / 2 - 0.07, 1.0, D / 2 + 0.004))
box('handle_lever', (0.03, 0.1, 0.025), bevel=0.006, bevel_segments=1, mat='handle_chrome', at=(W / 2 - 0.07, 0.98, D / 2 + 0.02))
box('number_plate', (0.1, 0.05, 0.004), mat='label_white', at=(0, 1.45, D / 2 + 0.002))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(0.5, 1.9, 0.5), tol=0.04)
