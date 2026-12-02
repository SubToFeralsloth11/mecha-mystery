from modelz import *

quality(16)
material('wood_crate', color='#b98a52', rough=0.75)
material('wood_crate_trim', color='#8a5f33', rough=0.7)

S = 0.6
body = box('crate_body', (S - 0.04, S - 0.04, S - 0.04), bevel=0.008, bevel_segments=2, mat='wood_crate').ground().move(y=0.02)
# frame edges (12 beams)
t = 0.06
L = S
for sx in (-1, 1):
    for sz in (-1, 1):
        n = f"post_{'l' if sx < 0 else 'r'}{'f' if sz > 0 else 'b'}"
        box(n, (t, L, t), bevel=0.008, bevel_segments=2, mat='wood_crate_trim', at=(sx * (S - t) / 2, S / 2, sz * (S - t) / 2))
for sy in (0, 1):
    y = t / 2 if sy == 0 else S - t / 2
    lvl = 'bottom' if sy == 0 else 'top'
    for sz in (-1, 1):
        box(f"rail_x_{lvl}_{'f' if sz > 0 else 'b'}", (S - 2 * t, t, t), bevel=0.008, bevel_segments=2, mat='wood_crate_trim', at=(0, y, sz * (S - t) / 2))
    for sx in (-1, 1):
        box(f"rail_z_{lvl}_{'l' if sx < 0 else 'r'}", (t, t, S - 2 * t), bevel=0.008, bevel_segments=2, mat='wood_crate_trim', at=(sx * (S - t) / 2, y, 0))
# diagonal braces on front and back
d = (S - 2 * t) * 1.414 - 0.05
for sz, side in ((1, 'front'), (-1, 'back')):
    box(f'brace_{side}', (d, 0.05, 0.025), bevel=0.008, bevel_segments=1, mat='wood_crate_trim', at=(0, S / 2, sz * (S / 2 - 0.0175))).rotate(z=45)
for sx, side in ((1, 'right'), (-1, 'left')):
    box(f'brace_{side}', (0.025, 0.05, d), bevel=0.008, bevel_segments=1, mat='wood_crate_trim', at=(sx * (S / 2 - 0.0175), S / 2, 0)).rotate(x=45)

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True)
expect('*', max_tris=4000)
expect('crate_body', size=(0.56, 0.56, 0.56))
