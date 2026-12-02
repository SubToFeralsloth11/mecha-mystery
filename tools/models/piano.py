from modelz import *

quality(16)
material('piano_black', color='#151518', rough=0.12)
material('keys_white', color='#f4f1ea', rough=0.35)
material('keys_black', color='#0a0a0b', rough=0.3)
material('metal_brass', color='#c19a48', metal=1.0, rough=0.3)
material('felt_red', color='#8e1f2a', rough=0.95)

W, H = 1.5, 1.25
ZB, ZF = -0.3, -0.06  # case back / front
B2 = dict(bevel_segments=2)
box('case', (W - 0.1, H - 0.04, ZF - ZB), bevel=0.012, mat='piano_black', at=(0, (H - 0.04) / 2, (ZB + ZF) / 2), **B2)
box('lid', (W, 0.04, ZF - ZB + 0.04), bevel=0.012, mat='piano_black', at=(0, H - 0.02, (ZB + ZF) / 2 + 0.02), **B2)
box('upper_panel', (W - 0.16, 0.38, 0.03), bevel=0.01, mat='piano_black', at=(0, 1.02, ZF + 0.015), **B2)
box('bottom_board', (W - 0.16, 0.5, 0.03), bevel=0.01, mat='piano_black', at=(0, 0.32, ZF + 0.015), **B2)
KW = W - 0.12
box('key_bed', (KW, 0.06, 0.3), bevel=0.006, bevel_segments=1, mat='piano_black', at=(0, 0.66, ZF + 0.15))
box('keys_white', (KW - 0.02, 0.025, 0.15), bevel=0.003, bevel_segments=1, mat='keys_white', at=(0, 0.69 + 0.0125, 0.1))
box('key_slip', (KW, 0.03, 0.02), mat='piano_black', at=(0, 0.69 + 0.005, 0.24 - 0.0))
wk = (KW - 0.02) / 52
bl = []
pattern = [1, 1, 0, 1, 1, 1, 0]
for i in range(51):
    if pattern[(i + 5) % 7]:
        x = -(KW - 0.02) / 2 + (i + 1) * wk
        bl.append(box(f'bk_{i}', (wk * 0.55, 0.02, 0.09), mat='keys_black', at=(x, 0.715 + 0.01, 0.07)))
join(bl[0], *bl[1:]).rename('keys_black')
box('felt_strip', (KW - 0.02, 0.012, 0.012), mat='felt_red', at=(0, 0.69 + 0.006, 0.019))
box('key_back_rail', (KW, 0.06, 0.07), bevel=0.006, bevel_segments=1, mat='piano_black', at=(0, 0.72, -0.025))
box('fallboard', (KW, 0.12, 0.025), bevel=0.006, bevel_segments=1, mat='piano_black', at=(0, 0.81, -0.045)).rotate(x=-14)
box('music_rest', (0.72, 0.22, 0.022), bevel=0.005, bevel_segments=1, mat='piano_black', at=(0, 1.0, -0.035)).rotate(x=-12)
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'cheek_{s}', (0.05, 0.16, 0.34), bevel=0.015, mat='piano_black', at=(sx * (W / 2 - 0.025), 0.7, ZF + 0.17), **B2)
    box(f'leg_{s}', (0.06, 0.63, 0.06), bevel=0.01, mat='piano_black', at=(sx * (W / 2 - 0.05), 0.315, 0.2), **B2)
    box(f'toe_{s}', (0.07, 0.04, 0.22), bevel=0.01, bevel_segments=1, mat='piano_black', at=(sx * (W / 2 - 0.05), 0.02, 0.13))
for i, x in enumerate((-0.07, 0, 0.07)):
    box(f'pedal_{i}', (0.035, 0.015, 0.11), bevel=0.005, bevel_segments=1, mat='metal_brass', at=(x, 0.07, ZF + 0.055))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
