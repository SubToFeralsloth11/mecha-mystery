from modelz import *

quality(20)
material('cabinet_sage', color='#86a585', rough=0.55)
material('cabinet_sage_door', color='#97b796', rough=0.5)
material('countertop_marble', color='#ece8df', rough=0.25)
material('steel_sink', color='#c4c8cc', metal=1.0, rough=0.25)
material('kick_dark', color='#2f2f2f', rough=0.8)

W, H, D = 2.0, 0.92, 0.65
box('toe_kick', (W - 0.04, 0.1, D - 0.12), mat='kick_dark', at=(0, 0.05, -0.06))
cab = box('cabinet', (W - 0.02, H - 0.14, D - 0.06), bevel=0.006, bevel_segments=1, mat='cabinet_sage', at=(0, 0.1 + (H - 0.14) / 2, -0.03))
cut(cab, box('sink_cavity', (0.6, 0.3, 0.44), at=(0.35, H - 0.1, 0.02)))
top = box('countertop', (W, 0.04, D), bevel=0.008, bevel_segments=2, mat='countertop_marble', at=(0, H - 0.02, 0))
cut(top, box('sink_hole', (0.56, 0.1, 0.4), bevel=0.04, at=(0.35, H, 0.02)))
sink = box('sink_basin', (0.58, 0.2, 0.42), bevel=0.04, bevel_segments=3, mat='steel_sink', at=(0.35, H - 0.1, 0.02))
shell(sink, 0.012, open='top')
sweep('faucet', circle2d(0.014, 10), spline([(0.35, H, -0.24), (0.35, H + 0.28, -0.24), (0.35, H + 0.3, -0.16), (0.35, H + 0.2, -0.08)], n=14), mat='steel_sink')
cylinder('faucet_base', r=0.03, h=0.03, mat='steel_sink', at=(0.35, H + 0.015, -0.24))
cylinder('faucet_tap', r=0.012, h=0.06, axis='x', mat='steel_sink', at=(0.41, H + 0.015, -0.24))
dw = (W - 0.06) / 4
handles = []
for i in range(4):
    x = -W / 2 + 0.03 + dw * (i + 0.5)
    box(f'door_{i}', (dw - 0.012, 0.56, 0.02), bevel=0.008, bevel_segments=2, mat='cabinet_sage_door', at=(x, 0.12 + 0.28 + 0.0, D / 2 - 0.05))
    box(f'drawer_{i}', (dw - 0.012, 0.13, 0.02), bevel=0.008, bevel_segments=2, mat='cabinet_sage_door', at=(x, 0.78 - 0.005, D / 2 - 0.05))
    handles.append(box(f'h_drawer_{i}', (0.14, 0.014, 0.02), bevel=0.005, bevel_segments=1, mat='steel_sink', at=(x, 0.775, D / 2 - 0.03)))
    hx = x + (dw / 2 - 0.05) * (1 if i % 2 == 0 else -1)
    handles.append(box(f'h_door_{i}', (0.014, 0.14, 0.02), bevel=0.005, bevel_segments=1, mat='steel_sink', at=(hx, 0.58, D / 2 - 0.03)))
join(handles[0], *handles[1:]).rename('handles')
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(2.0, None, 0.65), tol=0.01)
expect('countertop', max=(None, 0.92, None))
