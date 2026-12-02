from modelz import *

quality(20)
material('robot_orange', color='#ee7a1a', metal=0.3, rough=0.35)
material('joint_grey', color='#4a4f57', metal=0.7, rough=0.4)
material('base_dark', color='#2c2f35', metal=0.6, rough=0.5)
material('hazard_yellow', color='#f2c318', rough=0.5)
material('cable_black', color='#151515', rough=0.7)

box('base_plate', (0.8, 0.05, 0.8), bevel=0.012, bevel_segments=2, mat='base_dark', at=(0, 0.025, 0))
box('base_stripe', (0.74, 0.012, 0.74), bevel=0.004, bevel_segments=1, mat='hazard_yellow', at=(0, 0.056, 0))
cylinder('base_pedestal', r=0.26, r2=0.22, h=0.3, mat='robot_orange', at=(0, 0.062 + 0.15, 0))
cylinder('turntable', r=0.24, h=0.08, bevel=0.01, mat='joint_grey', at=(0, 0.4, 0))
box('shoulder_housing', (0.36, 0.28, 0.3), bevel=0.06, bevel_segments=3, mat='robot_orange', at=(0, 0.58, 0))
cylinder('shoulder_joint', r=0.15, h=0.42, axis='x', bevel=0.01, mat='joint_grey', at=(0, 0.7, 0))
# lower arm leans forward
SH = (0, 0.7, 0)
L1 = 1.05
la = box('lower_arm', (0.2, L1, 0.2), bevel=0.07, bevel_segments=3, mat='robot_orange', at=(0, 0.7 + L1 / 2, 0)).rotate(x=10, about=SH)
EL = la.point('top', offset=(0, -0.06, 0))
cylinder('elbow_joint', r=0.12, h=0.3, axis='x', bevel=0.01, mat='joint_grey', at=tuple(EL))
L2 = 0.8
ua = box('upper_arm', (0.16, L2, 0.16), bevel=0.06, bevel_segments=3, mat='robot_orange', at=(EL[0], EL[1] + L2 / 2, EL[2]))
ua.rotate(x=65, about=tuple(EL))
WR = ua.point('top', offset=(0, -0.04, 0))
cylinder('wrist_joint', r=0.09, h=0.22, axis='x', bevel=0.008, mat='joint_grey', at=tuple(WR))
wrist = cylinder('wrist_flange', r=0.065, h=0.12, mat='joint_grey', at=(WR[0], WR[1] - 0.08, WR[2]))
box('gripper_palm', (0.16, 0.05, 0.08), bevel=0.01, bevel_segments=2, mat='base_dark', at=(WR[0], WR[1] - 0.165, WR[2]))
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'gripper_finger_{s}', (0.03, 0.13, 0.06), bevel=0.008, bevel_segments=2, mat='base_dark', at=(WR[0] + sx * 0.055, WR[1] - 0.25, WR[2]))
cable = sweep('arm_cable', circle2d(0.018, 8), spline([(-0.15, 0.62, -0.1), (-0.17, 0.95, -0.25), tuple(EL + (-0.16, 0.05, -0.05))], n=14), mat='cable_black')
select('*').ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(None, 2.0, None), tol=0.12)
