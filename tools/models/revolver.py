from modelz import *

quality(20)
ground_plane(False)
material('gun_metal', color='#3b3f47', metal=0.85, rough=0.35)
material('gun_grip', color='#6b3f22', rough=0.55)

# grip centered at origin, angled down/back; barrel along +Z
grip = box('grip', (0.036, 0.115, 0.048), bevel=0.015, at=(0, 0, 0), mat='gun_grip').rotate(x=22)
grip_cap = box('grip_cap', (0.038, 0.012, 0.05), bevel=0.005, at=(0, -0.058, 0), mat='gun_metal').rotate(x=22, about=(0, 0, 0))

frame = box('frame', (0.034, 0.055, 0.11), bevel=0.01, at=(0, 0.072, 0.025), mat='gun_metal')
cyl = cylinder('cylinder', r=0.032, h=0.05, axis='z', bevel=0.008, at=(0, 0.082, 0.045), mat='gun_metal')
flutes = []
for i in range(6):
    import math
    a = math.radians(i * 60 + 30)
    f = cylinder(f'flute_{i}', r=0.008, h=0.04, segments=10, axis='z', at=(math.cos(a) * 0.034, 0.082 + math.sin(a) * 0.034, 0.045))
    flutes.append(f)
cut(cyl, *flutes)
chambers = [cylinder(f'ch_{i}', r=0.0065, h=0.01, segments=8, axis='z',
                     at=(math.cos(math.radians(i * 60)) * 0.019, 0.082 + math.sin(math.radians(i * 60)) * 0.019, 0.07))
            for i in range(6)]
cut(cyl, *chambers)

barrel = cylinder('barrel', r=0.014, h=0.17, axis='z', bevel=0.003, at=(0, 0.09, 0.155), mat='gun_metal')
muzzle = cylinder('muzzle_tmp', r=0.0065, h=0.03, axis='z', at=(0, 0.09, 0.24))
cut(barrel, muzzle)
lug = box('under_lug', (0.02, 0.016, 0.13), bevel=0.006, at=(0, 0.072, 0.17), mat='gun_metal')
rib = box('top_rib', (0.012, 0.01, 0.17), bevel=0.003, at=(0, 0.105, 0.155), mat='gun_metal')
sight = box('front_sight', (0.005, 0.016, 0.014), bevel=0.002, at=(0, 0.115, 0.23), mat='gun_metal')
hammer = box('hammer', (0.012, 0.035, 0.016), bevel=0.004, at=(0, 0.11, -0.035), mat='gun_metal').rotate(x=-35, about=(0, 0.095, -0.03))
guard = torus('trigger_guard', R=0.022, r=0.0045, axis='x', ring_segments=8, at=(0, 0.035, 0.03), mat='gun_metal')
trigger = capsule('trigger', r=0.0045, h=0.03, at=(0, 0.038, 0.028), mat='gun_metal').rotate(x=20)
for n in ('frame', 'cylinder', 'barrel', 'under_lug', 'top_rib', 'front_sight', 'hammer', 'trigger_guard', 'trigger'):
    get(n).move(z=0.035)
expect('*', max_tris=4000)
expect('grip', center=(0, 0, 0), tol=0.002)
print(info())
