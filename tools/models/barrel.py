from modelz import *

quality(28)
material('drum_red', color='#b8352c', metal=0.5, rough=0.4)
material('drum_rim_steel', color='#8e9196', metal=1.0, rough=0.35)
material('drum_label', color='#f0c419', rough=0.5)

R, H = 0.3, 0.9
revolve('drum_body', [(0, 0.012), (R - 0.012, 0.012), (R - 0.012, H - 0.012), (0, H - 0.012)], mat='drum_red')
for i, y in enumerate((0.3, 0.6)):
    torus(f'rolling_hoop_{i}', R=R - 0.012, r=0.012, segments=28, ring_segments=6, mat='drum_red', at=(0, y, 0))
for nm, y in (('rim_bottom', 0.014), ('rim_top', H - 0.014)):
    torus(nm, R=R - 0.014, r=0.014, segments=28, ring_segments=6, mat='drum_rim_steel', at=(0, y, 0))
cylinder('bung', r=0.03, h=0.012, segments=12, mat='drum_rim_steel', at=(0.17, H - 0.006, 0))
cylinder('vent_cap', r=0.018, h=0.012, segments=10, mat='drum_rim_steel', at=(-0.18, H - 0.006, 0.05))
# hazard band label on the front (curved panel)
tube('label_band', r=R - 0.008, h=0.14, thickness=0.004, segments=28, mat='drum_label', at=(0, 0.45, 0))
select('*').to(x=0, z=0).ground()
expect('*', on_ground=True, max_tris=4000)
expect('*', size=(0.6, 0.9, 0.6), tol=0.01)
