from modelz import *

quality(24)
material('body', color='#f2f2f2', rough=0.45)
material('visor', color='#0b0d12', rough=0.1, metal=0.2)
material('eye', color='#7ff6ff', emissive='#38e8ff')

# joints
HIP_Y, KNEE_Y, ANKLE_Y = 0.95, 0.52, 0.10
SH = (0.27, 1.42, 0.0)
EL = (0.30, 1.14, 0.0)
WR = (0.31, 0.88, 0.0)
NECK_Y = 1.52
HEAD_C = (0.0, 1.66, 0.0)


def hull_of(name, specs):
    """specs: list of ('s', center, r) spheres or ('b', center, size, bevel) boxes."""
    tmp = []
    for i, s in enumerate(specs):
        n = f'_{name}_{i}'
        if s[0] == 's':
            tmp.append(sphere(n, r=s[2], at=s[1]))
        else:
            tmp.append(box(n, s[2], bevel=s[3], at=s[1]))
    p = hull(name, *tmp, mat='body')
    for t in tmp:
        t.delete()
    return p


# ---------------- core ----------------
pelvis = hull_of('pelvis', [
    ('b', (0, 0.965, 0), (0.34, 0.11, 0.22), 0.04),
    ('b', (0, 0.905, 0), (0.18, 0.05, 0.17), 0.02),
])

torso = hull_of('torso', [
    ('b', (0, 1.05, 0), (0.28, 0.10, 0.19), 0.04),
    ('b', (0, 1.36, 0.01), (0.46, 0.22, 0.29), 0.07),
    ('b', (0, 1.49, 0), (0.30, 0.06, 0.2), 0.03),
])
# chest plate ridge for a mecha read
chest = box('chest_plate', (0.30, 0.16, 0.06), bevel=0.025, at=(0, 1.35, 0.135), mat='body')
join(torso, chest)

# ---------------- head (rigid group) ----------------
head = sphere('head', size=(0.44, 0.38, 0.39), at=HEAD_C, mat='body')
neck = cylinder('neck_tmp', r=0.065, h=0.08, at=(0, 1.51, 0), mat='body')
ear_l = cylinder('ear_tmp_l', r=0.06, h=0.05, axis='x', bevel=0.015, at=(0.215, 1.66, 0), mat='body')
ear_r = cylinder('ear_tmp_r', r=0.06, h=0.05, axis='x', bevel=0.015, at=(-0.215, 1.66, 0), mat='body')
join(head, neck, ear_l, ear_r)

visor = sphere('visor', size=(0.452, 0.392, 0.402), at=HEAD_C, mat='visor')
vbox = box('visor_cut', (0.34, 0.17, 0.3), bevel=0.06, at=(0, 1.655, 0.17))
intersect(visor, vbox)
cut(head, copy(visor, 'visor_recess'))

eye_z = raycast((0.075, 1.675, 0.5), (0, 0, -1), parts=['visor'])[0][2]
eye_l = sphere('eye_l', size=(0.055, 0.075, 0.03), at=(0.075, 1.675, eye_z), mat='eye')
mirror(eye_l, 'x')

antenna = cylinder('antenna', r=0.012, h=0.1, at=(0, 1.86, 0))
ball = sphere('antenna_ball', r=0.03, at=(0, 1.92, 0))
join(antenna, ball).material('body')

# ---------------- arms ----------------
upper_arm = hull_of('upper_arm_l', [
    ('s', SH, 0.075),
    ('s', EL, 0.06),
])
pad = sphere('shoulder_pad', size=(0.17, 0.13, 0.19), at=(SH[0] + 0.015, SH[1] + 0.02, 0), mat='body')
join(upper_arm, pad)

lower_arm = hull_of('lower_arm_l', [
    ('s', EL, 0.058),
    ('s', (0.305, 0.97, 0), 0.07),
    ('s', WR, 0.045),
])

hand = hull_of('hand_l', [
    ('s', WR, 0.042),
    ('b', (0.312, 0.80, 0.005), (0.075, 0.10, 0.10), 0.03),
])
thumb = capsule('thumb_tmp', r=0.02, h=0.07, at=(0.29, 0.83, 0.055), mat='body').rotate(x=-35)
join(hand, thumb)

# ---------------- legs ----------------
upper_leg = hull_of('upper_leg_l', [
    ('s', (0.12, HIP_Y, 0), 0.1),
    ('s', (0.12, KNEE_Y, 0), 0.085),
])
lower_leg = hull_of('lower_leg_l', [
    ('s', (0.12, KNEE_Y, 0), 0.08),
    ('s', (0.12, 0.28, 0.005), 0.1),
    ('s', (0.12, ANKLE_Y, 0), 0.06),
])
kneecap = sphere('kneecap', size=(0.13, 0.13, 0.05), at=(0.12, KNEE_Y - 0.01, 0.065), mat='body')
join(lower_leg, kneecap)

foot = hull_of('foot_l', [
    ('s', (0.12, ANKLE_Y, 0), 0.055),
    ('b', (0.12, 0.05, 0.055), (0.15, 0.10, 0.27), 0.04),
])

mirror(['upper_arm_l', 'lower_arm_l', 'hand_l', 'upper_leg_l', 'lower_leg_l', 'foot_l'], 'x')

group('robot', '*')

# ---------------- intent ----------------
expect('robot', on_ground=True, max_tris=9000)
expect('robot', size=(None, None, None))
expect('pelvis', min=(None, 0.88, None), max=(None, 1.02, None), tol=0.01)
expect('torso', min=(None, 1.0, None), max=(None, 1.52, None), tol=0.01)
expect('head', center=(0, 1.66, None), tol=0.01)
for s, sx in (('l', 1), ('r', -1)):
    expect(f'upper_arm_{s}', max=(None, SH[1] + 0.085, None), min=(None, EL[1] - 0.06, None), tol=0.01)
    expect(f'lower_arm_{s}', max=(None, EL[1] + 0.058, None), min=(None, WR[1] - 0.045, None), tol=0.005)
    expect(f'hand_{s}', max=(None, WR[1] + 0.042, None), tol=0.005)
    expect(f'upper_leg_{s}', max=(None, HIP_Y + 0.1, None), min=(None, KNEE_Y - 0.085, None), tol=0.005)
    expect(f'lower_leg_{s}', max=(None, KNEE_Y + 0.08, None), min=(None, ANKLE_Y - 0.06, None), tol=0.005)
    expect(f'foot_{s}', min=(None, 0.0, None), max=(None, ANKLE_Y + 0.055, None), tol=0.005)
expect('antenna', max=(None, 1.95, None), tol=0.01)
print(info())
