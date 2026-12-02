from modelz import *

quality(24)
ground_plane(False)
material('can_body', color='#f4f4f4', rough=0.35, metal=0.3)
material('can_cap', color='#ff3d7f', rough=0.4)
material('can_metal', color='#b9bec6', metal=1.0, rough=0.3)

# centered at origin, 0.22 m tall (y -0.11 .. 0.11)
R = 0.033
shoulder = [(R * 0.62 + (R * 0.38) * c, 0.047 + 0.024 * sn) for c, sn in
            [(__import__('math').cos(t), __import__('math').sin(t)) for t in [i * 3.14159 / 2 / 8 for i in range(9)]]]
profile = ([(0.0, -0.104), (0.02, -0.104), (0.024, -0.108), (R - 0.004, -0.11), (R + 0.0015, -0.107),
            (R + 0.0015, -0.103), (R, -0.1)]
           + [(R, 0.04), (R + 0.0015, 0.042), (R + 0.0015, 0.046)]
           + shoulder[1:] + [(0.012, 0.071), (0.0, 0.071)])
body = revolve('body', profile, mat='can_body')
label = tube('label_band', r=R + 0.0015, thickness=0.0015, h=0.07, at=(0, -0.02, 0), mat='can_cap')
valve = cylinder('valve', r=0.012, h=0.012, bevel=0.003, at=(0, 0.077, 0), mat='can_metal')
actuator = cylinder('nozzle', r=0.014, h=0.028, bevel=0.005, at=(0, 0.096, 0), mat='can_cap')
tip = cylinder('tip_hole', r=0.004, h=0.01, axis='z', at=(0, 0.101, 0.014))
cut(actuator, tip)
expect('*', max_tris=4000)
expect('body', min=(None, -0.11, None), tol=0.002)
expect('nozzle', max=(None, 0.11, None), tol=0.002)
