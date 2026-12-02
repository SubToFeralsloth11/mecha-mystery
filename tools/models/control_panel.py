import math
from modelz import *

quality(16)
material('panel_grey', color='#5c6873', metal=0.5, rough=0.45)
material('panel_dark', color='#2c3238', metal=0.5, rough=0.5)
material('screen', color='#163a4a', rough=0.1, emissive='#1f7f9c')
material('button_red', color='#d62a26', rough=0.35)
material('button_green', color='#2fb35a', rough=0.35)
material('button_yellow', color='#f2c21b', rough=0.35)
material('button_blue', color='#2d7fd6', rough=0.35)
material('switch_metal', color='#c3c7cc', metal=1.0, rough=0.25)
material('hazard_yellow', color='#f2c318', rough=0.5)

W = 1.2
ZB, ZF = -0.3, 0.3
DY0, DY1, DZ1 = 0.8, 0.95, -0.06  # desk slope: front edge (ZF, DY0) to back edge (DZ1, DY1)
prof = [(ZB, 0.06), (ZF - 0.04, 0.06), (ZF - 0.04, DY0), (DZ1, DY1), (DZ1, 1.26), (ZB, 1.26)]
body = extrude('console_body', prof, depth=W - 0.04, plane='zy', mat='panel_grey')
body.to(x=0)
box('plinth', (W - 0.1, 0.06, 0.5), mat='panel_dark', at=(0, 0.03, -0.02))
box('desk_lip', (W, 0.03, 0.04), bevel=0.008, bevel_segments=2, mat='panel_dark', at=(0, DY0, ZF - 0.02))
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'side_trim_{s}', (0.02, 0.06, ZF - ZB - 0.03), mat='hazard_yellow', at=(sx * (W / 2 - 0.01), 0.55, (ZB + ZF - 0.04) / 2))
box('screen_bezel', (0.94, 0.3, 0.03), bevel=0.01, bevel_segments=2, mat='panel_dark', at=(0, 1.12, DZ1 + 0.015))
box('screen', (0.86, 0.23, 0.006), mat='screen', at=(0, 1.12, DZ1 + 0.033))
box('top_cap', (W, 0.04, DZ1 - ZB + 0.02), bevel=0.01, bevel_segments=2, mat='panel_dark', at=(0, 1.3 - 0.02, (ZB + DZ1) / 2 + 0.01))
# points on the sloped desk
ang = math.degrees(math.atan2(DY1 - DY0, (ZF - 0.04) - DZ1))
L = math.hypot(DY1 - DY0, (ZF - 0.04) - DZ1)
def desk(x, t, h=0.0):
    z = (ZF - 0.04) + t * (DZ1 - (ZF - 0.04))
    y = DY0 + t * (DY1 - DY0)
    nz, ny = math.sin(math.radians(ang)), math.cos(math.radians(ang))
    return (x, y + ny * h, z + nz * h)
groups = {'button_green': [], 'button_yellow': [], 'button_blue': [], 'switch_metal': []}
for i in range(5):
    x = -0.5 + i * 0.07
    for row, (mat, t) in enumerate((('button_green', 0.3), ('button_yellow', 0.55), ('button_blue', 0.8))):
        if (i + row) % 4 == 3:
            continue
        groups[mat].append(cylinder(f'btn_{mat}_{i}', r=0.018, h=0.02, segments=10, mat=mat, at=desk(x, t, 0.008)).rotate(x=ang))
for i in range(6):
    groups['switch_metal'].append(box(f'toggle_{i}', (0.012, 0.05, 0.012), mat='switch_metal', at=desk(0.12 + i * 0.05, 0.65, 0.022)).rotate(x=ang + 20))
for mat, lst in groups.items():
    join(lst[0], *lst[1:]).rename(mat.replace('button_', 'buttons_').replace('switch_metal', 'toggle_switches'))
cylinder('estop_collar', r=0.05, h=0.02, segments=16, mat='button_yellow', at=desk(0.45, 0.45, 0.008)).rotate(x=ang)
cylinder('estop_button', r=0.04, h=0.04, segments=16, mat='button_red', at=desk(0.45, 0.45, 0.035)).rotate(x=ang)
cylinder('joystick_base', r=0.04, h=0.02, segments=12, mat='panel_dark', at=desk(0.2, 0.25, 0.008)).rotate(x=ang)
cylinder('joystick_stick', r=0.008, h=0.1, segments=8, mat='switch_metal', at=desk(0.2, 0.25, 0.065)).rotate(x=ang)
sphere('joystick_knob', r=0.022, segments=10, mat='button_red', at=desk(0.2, 0.25, 0.12))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(1.2, 1.3, 0.6), tol=0.03)
