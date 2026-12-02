from modelz import *

quality(12)
material('rack_blue', color='#2b5b9e', metal=0.6, rough=0.4)
material('rack_orange', color='#e2742a', metal=0.5, rough=0.4)
material('deck_galvanized', color='#a7adb3', metal=0.9, rough=0.45)
material('cardboard', color='#c69a62', rough=0.85)
material('cardboard_tape', color='#e6d3a8', rough=0.6)
material('bin_green', color='#3d8a4a', rough=0.5)

W, H, D = 2.0, 2.2, 0.6
P = 0.07
for sx, sz, s in ((-1, 1, 'fl'), (1, 1, 'fr'), (-1, -1, 'bl'), (1, -1, 'br')):
    box(f'upright_{s}', (P, H, P), bevel=0.006, bevel_segments=1, mat='rack_blue', at=(sx * (W / 2 - P / 2), H / 2, sz * (D / 2 - P / 2)))
for sx, s in ((-1, 'l'), (1, 'r')):
    for k, y in enumerate((0.5, 1.4)):
        box(f'side_brace_{s}_{k}', (0.03, 0.03, D - 2 * P), mat='rack_blue', at=(sx * (W / 2 - P / 2), y, 0))
levels = [0.12, 0.85, 1.55, 2.15]
for i, y in enumerate(levels):
    for sz, s in ((1, 'f'), (-1, 'b')):
        box(f'beam_{i}_{s}', (W - 2 * P, 0.1, 0.05), bevel=0.006, bevel_segments=1, mat='rack_orange', at=(0, y, sz * (D / 2 - 0.025)))
    box(f'deck_{i}', (W - 2 * P, 0.02, D - 0.1), mat='deck_galvanized', at=(0, y + 0.04, 0))
# a few boxes
def carton(name, size, at):
    b = box(name, size, bevel=0.006, bevel_segments=1, mat='cardboard', at=(at[0], at[1] + size[1] / 2, at[2]))
    box(name + '_tape', (size[0] * 0.12, 0.004, size[2] + 0.004), mat='cardboard_tape', at=(at[0], at[1] + size[1] + 0.0, at[2]))
    return b
carton('box_a', (0.55, 0.4, 0.45), (-0.55, 0.17, 0.0))
carton('box_b', (0.45, 0.32, 0.4), (0.1, 0.17, 0.02))
carton('box_c', (0.5, 0.45, 0.45), (0.3, 0.9, 0.0))
carton('box_d', (0.35, 0.28, 0.35), (-0.6, 0.9, 0.05))
carton('box_e', (0.4, 0.3, 0.4), (-0.6, 0.9 + 0.28, 0.05))
box('parts_bin_a', (0.4, 0.22, 0.45), bevel=0.01, bevel_segments=1, mat='bin_green', at=(0.55, 1.6 + 0.11, 0.0))
box('parts_bin_b', (0.4, 0.22, 0.45), bevel=0.01, bevel_segments=1, mat='bin_green', at=(0.1, 1.6 + 0.11, 0.0))
carton('box_f', (0.5, 0.36, 0.42), (-0.5, 1.6, 0.0))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(2.0, 2.2, 0.6), tol=0.01)
