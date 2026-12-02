from modelz import *

quality(14)
material('forklift_yellow', color='#f2b51f', metal=0.3, rough=0.4)
material('counterweight_dark', color='#2b2d31', metal=0.5, rough=0.5)
material('mast_steel', color='#3c4046', metal=0.8, rough=0.4)
material('fork_steel', color='#5d6168', metal=0.9, rough=0.35)
material('tire_rubber', color='#1a1a1b', rough=0.9)
material('hub_grey', color='#9aa0a6', metal=0.8, rough=0.35)
material('seat_black', color='#202022', rough=0.7)
material('beacon_amber', color='#ff9a1a', emissive='#ff7a00')

W = 1.0
# chassis: z from -0.6 (rear) to 0.38 (front)
box('chassis', (W, 0.5, 0.98), bevel=0.04, bevel_segments=2, mat='forklift_yellow', at=(0, 0.17 + 0.25, -0.11))
box('counterweight', (W + 0.04, 0.7, 0.36), bevel=0.1, bevel_segments=3, mat='counterweight_dark', at=(0, 0.14 + 0.35, -0.77))
box('engine_hood', (W - 0.1, 0.18, 0.45), bevel=0.04, bevel_segments=2, mat='forklift_yellow', at=(0, 0.67 + 0.09, -0.36))
box('seat', (0.46, 0.1, 0.42), bevel=0.03, bevel_segments=2, mat='seat_black', at=(0, 0.85 + 0.05, -0.36))
box('seat_back', (0.46, 0.4, 0.1), bevel=0.03, bevel_segments=2, mat='seat_black', at=(0, 0.95 + 0.2, -0.56)).rotate(x=-10)
box('dash', (0.6, 0.35, 0.18), bevel=0.03, bevel_segments=2, mat='forklift_yellow', at=(0, 0.67 + 0.175, 0.22))
cylinder('steering_column', r=0.025, h=0.35, segments=10, mat='mast_steel', at=(0, 1.1, 0.16)).rotate(x=-30)
torus('steering_wheel', R=0.15, r=0.016, segments=24, ring_segments=6, mat='seat_black', at=(0, 1.26, 0.07)).rotate(x=-30).snap('center', to=get('steering_column').point('top'))
box('steering_spoke', (0.3, 0.025, 0.025), mat='seat_black').rotate(x=-30).snap('center', to=get('steering_column').point('top'))
# wheels
for sx, s in ((-1, 'l'), (1, 'r')):
    cylinder(f'wheel_front_{s}', r=0.28, h=0.22, axis='x', bevel=0.04, mat='tire_rubber', at=(sx * (W / 2 - 0.02), 0.28, 0.16)).ground()
    cylinder(f'hub_front_{s}', r=0.15, h=0.03, axis='x', segments=14, mat='hub_grey', at=(sx * (W / 2 + 0.1), 0.28, 0.16))
    cylinder(f'wheel_rear_{s}', r=0.22, h=0.18, axis='x', bevel=0.035, mat='tire_rubber', at=(sx * (W / 2 - 0.04), 0.22, -0.58)).ground()
    cylinder(f'hub_rear_{s}', r=0.11, h=0.03, axis='x', segments=14, mat='hub_grey', at=(sx * (W / 2 + 0.06), 0.22, -0.58))
# overhead guard
G = []
for sx, s in ((-1, 'l'), (1, 'r')):
    G.append(box(f'guard_post_front_{s}', (0.06, 1.35, 0.06), bevel=0.01, bevel_segments=1, mat='mast_steel', at=(sx * 0.45, 0.67 + 0.675, 0.28)).rotate(x=-6, about='bottom'))
    G.append(box(f'guard_post_rear_{s}', (0.06, 1.35, 0.06), bevel=0.01, bevel_segments=1, mat='mast_steel', at=(sx * 0.45, 0.67 + 0.675, -0.68)))
for i in range(5):
    box(f'roof_slat_{i}', (0.96, 0.04, 0.05), mat='mast_steel', at=(0, 2.04, 0.2 - i * 0.215))
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'roof_rail_{s}', (0.06, 0.06, 1.0), bevel=0.01, bevel_segments=1, mat='mast_steel', at=(sx * 0.45, 2.04, -0.22))
cylinder('beacon', r=0.05, h=0.08, segments=12, mat='beacon_amber', at=(0.3, 2.1 + 0.0, -0.62))
# mast at the front
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'mast_rail_{s}', (0.08, 2.0, 0.1), bevel=0.01, bevel_segments=1, mat='mast_steel', at=(sx * 0.32, 0.1 + 1.0, 0.43))
for k, y in enumerate((0.35, 1.2, 2.05)):
    box(f'mast_cross_{k}', (0.72, 0.08, 0.06), mat='mast_steel', at=(0, y, 0.43))
cylinder('lift_cylinder', r=0.04, h=1.4, segments=12, mat='hub_grey', at=(0, 0.2 + 0.7, 0.4))
box('carriage', (0.86, 0.45, 0.05), bevel=0.01, bevel_segments=1, mat='fork_steel', at=(0, 0.12 + 0.225, 0.505))
box('load_backrest', (0.86, 0.45, 0.03), mat='fork_steel', at=(0, 0.57 + 0.225, 0.495))
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'fork_upright_{s}', (0.1, 0.42, 0.04), mat='fork_steel', at=(sx * 0.25, 0.04 + 0.21, 0.55))
    box(f'fork_tine_{s}', (0.1, 0.04, 0.72), bevel=0.006, bevel_segments=1, mat='fork_steel', at=(sx * 0.25, 0.02, 0.53 + 0.36))
# hazard-ish stripe on counterweight sides is the dark colour already; tail lights
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'tail_light_{s}', (0.12, 0.06, 0.02), mat='beacon_amber', at=(sx * 0.35, 0.7, -0.96))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(None, None, 2.2), tol=0.06)
