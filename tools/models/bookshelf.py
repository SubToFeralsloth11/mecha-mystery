import random
from modelz import *

quality(12)
random.seed(7)
material('wood_mahogany', color='#6b3a24', rough=0.5)
material('wood_mahogany_back', color='#4e2918', rough=0.6)
cols = {'book_red': '#b8332e', 'book_blue': '#2f5c9e', 'book_green': '#3f8a4f', 'book_yellow': '#e3b23c', 'book_cream': '#efe3c6'}
for n, c in cols.items():
    material(n, color=c, rough=0.7)

W, H, D, T = 1.2, 2.0, 0.35, 0.03
for sx, s in ((-1, 'l'), (1, 'r')):
    box(f'side_{s}', (T, H, D), bevel=0.004, bevel_segments=1, mat='wood_mahogany', at=(sx * (W / 2 - T / 2), H / 2, 0))
box('top', (W, 0.04, D), bevel=0.008, bevel_segments=2, mat='wood_mahogany', at=(0, H - 0.02, 0.0))
box('plinth', (W - 2 * T, 0.08, D - 0.02), mat='wood_mahogany', at=(0, 0.04, 0.0))
box('back_panel', (W - 2 * T, H - 0.12, 0.012), mat='wood_mahogany_back', at=(0, 0.08 + (H - 0.12) / 2, -D / 2 + 0.006))
# shelves: bottom at 0.08, top under 1.96
levels = [0.08 + i * 0.376 for i in range(5)]
for i, y in enumerate(levels):
    box(f'shelf_{i}', (W - 2 * T, 0.025, D - 0.02), mat='wood_mahogany', at=(0, y + 0.0125, 0.0))
books = {n: [] for n in cols}
inner = W - 2 * T
for i, y in enumerate(levels):
    x = -inner / 2 + 0.01
    end = inner / 2 - (0.05 + 0.25 * (i % 2))  # leave a gap on alternating rows
    k = 0
    while True:
        w = random.uniform(0.03, 0.055)
        if x + w > end:
            break
        h = random.uniform(0.22, 0.3)
        d = random.uniform(0.2, 0.25)
        name = random.choice(list(cols))
        b = box(f'book_{i}_{k}', (w - 0.003, h, d), mat=name, at=(x + w / 2, y + 0.025 + h / 2, D / 2 - 0.03 - d / 2))
        books[name].append(b)
        x += w
        k += 1
for name, lst in books.items():
    if lst:
        join(lst[0], *lst[1:]).rename(name.replace('book_', 'books_'))

select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(1.2, 2.0, 0.35))
