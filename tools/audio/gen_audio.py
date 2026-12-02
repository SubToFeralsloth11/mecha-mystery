"""Procedural SFX + music for Mecha Mystery. Run: python3 tools/audio/gen_audio.py"""
import os
import wave
import numpy as np
from scipy.signal import lfilter

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, d=0.2, curve=3.0):
    x = np.arange(n) / SR
    att = np.clip(x / max(a, 1e-4), 0, 1)
    dec = np.exp(-np.maximum(x - a, 0) * curve / max(d, 1e-4))
    return att * dec


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lp(x, cutoff):
    # one-pole lowpass
    a = np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([1 - a], [1, -a], x)


def hp(x, cutoff):
    return x - lp(x, cutoff)


def sweep(f0, f1, d, shape="sine"):
    tt = t(d)
    f = np.geomspace(max(f0, 1), max(f1, 1), len(tt))
    ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == "square":
        return np.sign(np.sin(ph))
    if shape == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    if shape == "tri":
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1.0) - 1) - 1
    return np.sin(ph)


def tone(f, d, shape="sine"):
    return sweep(f, f, d, shape)


def pad(x, d):
    n = int(SR * d)
    return np.concatenate([x, np.zeros(max(0, n - len(x)))])


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def at(x, delay):
    return np.concatenate([np.zeros(int(SR * delay)), x])


def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) + 1e-9
    x = x / peak * gain
    # tiny fades to avoid clicks
    f = min(64, len(x) // 4)
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    data = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def sfx():
    # footsteps: metallic robot feet on floor
    for i in range(4):
        d = 0.16
        n = noise(d) * env(int(SR * d), 0.001, 0.03, 4)
        thump = tone(70 + i * 8, d) * env(int(SR * d), 0.001, 0.05, 5)
        clank = tone(1800 + i * 220, d) * env(int(SR * d), 0.0005, 0.02, 6) * 0.25
        save(f"step_{i}", mix(lp(n, 2500) * 0.6, thump, clank), 0.5)
    save("jump", mix(sweep(220, 520, 0.18, "tri") * env(int(SR * 0.18), 0.005, 0.12), lp(noise(0.1), 3000) * env(int(SR * 0.1), 0.001, 0.04) * 0.4), 0.5)
    save("land", mix(tone(60, 0.25) * env(int(SR * 0.25), 0.001, 0.08, 4), lp(noise(0.2), 1500) * env(int(SR * 0.2), 0.001, 0.06) * 0.8), 0.7)
    # knife
    sw = hp(noise(0.25), 1500) * np.sin(np.linspace(0, np.pi, int(SR * 0.25))) ** 2
    save("knife_swing", sw, 0.6)
    stab = mix(lp(noise(0.2), 900) * env(int(SR * 0.2), 0.001, 0.06), tone(140, 0.2) * env(int(SR * 0.2), 0.001, 0.05) * 0.6,
               tone(3100, 0.3) * env(int(SR * 0.3), 0.001, 0.12) * 0.15)
    save("knife_stab", stab, 0.85)
    save("knife_throw", mix(hp(noise(0.4), 2500) * np.sin(np.linspace(0, np.pi, int(SR * 0.4))) ** 3, sweep(900, 400, 0.4) * 0.1 * env(int(SR * 0.4), 0.01, 0.3)), 0.6)
    save("knife_draw", mix(hp(noise(0.35), 4000) * env(int(SR * 0.35), 0.05, 0.2, 2), sweep(4000, 7000, 0.35) * 0.08 * env(int(SR * 0.35), 0.05, 0.25)), 0.5)
    # gun
    d = 0.9
    boom = mix(lp(noise(d), 1800) * env(int(SR * d), 0.0005, 0.25, 4), sweep(180, 40, d) * env(int(SR * d), 0.0005, 0.2, 3),
               hp(noise(0.05), 3000) * env(int(SR * 0.05), 0.0002, 0.02, 3))
    save("gunshot", boom, 0.95)
    rel = mix(tone(1200, 0.08) * env(int(SR * 0.08), 0.0005, 0.02), at(tone(900, 0.08) * env(int(SR * 0.08), 0.0005, 0.02), 0.35),
              at(mix(tone(2000, 0.1), lp(noise(0.1), 4000)) * env(int(SR * 0.1), 0.0005, 0.03), 0.9))
    save("gun_reload", rel, 0.5)
    # robot death: metal crash + power down
    crash = mix(lp(noise(1.2), 3000) * env(int(SR * 1.2), 0.001, 0.35, 3),
                sum(tone(f, 1.2) * env(int(SR * 1.2), 0.001, 0.5, 4) * 0.2 for f in (430, 677, 1210, 1733)),
                at(sweep(600, 60, 0.8, "square") * env(int(SR * 0.8), 0.01, 0.6, 2) * 0.25, 0.1))
    save("robot_break", crash, 0.9)
    # coin
    c = mix(tone(1318, 0.12, "square") * env(int(SR * 0.12), 0.001, 0.08), at(tone(1760, 0.35, "square") * env(int(SR * 0.35), 0.001, 0.25), 0.07))
    save("coin", lp(c, 6000), 0.4)
    # ui
    save("ui_click", tone(880, 0.06, "tri") * env(int(SR * 0.06), 0.001, 0.03), 0.35)
    save("ui_hover", tone(1320, 0.04) * env(int(SR * 0.04), 0.001, 0.02), 0.2)
    save("ui_buy", mix(*(at(tone(f, 0.2, "tri") * env(int(SR * 0.2), 0.001, 0.12), i * 0.07) for i, f in enumerate((660, 880, 1320)))), 0.45)
    # role reveal sting
    rr = mix(*(at(tone(f, 1.6, "saw") * env(int(SR * 1.6), 0.01, 1.0, 2) * 0.3, 0.0) for f in (110, 164.8, 220, 261.6)), lp(noise(1.6), 400) * env(int(SR * 1.6), 0.4, 1.0) * 0.4)
    save("role_reveal", lp(rr, 2400), 0.8)
    # paint
    spray = hp(noise(0.6), 2500) * env(int(SR * 0.6), 0.02, 0.6, 1.2)
    save("spray", lp(spray, 9000), 0.35)
    save("eyedrop", mix(sweep(600, 1600, 0.1, "tri") * env(int(SR * 0.1), 0.001, 0.08), at(tone(2000, 0.08) * env(int(SR * 0.08), 0.001, 0.05), 0.08)), 0.4)
    save("pose", mix(sweep(300, 180, 0.2, "square") * env(int(SR * 0.2), 0.002, 0.1) * 0.3, lp(noise(0.15), 2500) * env(int(SR * 0.15), 0.001, 0.04)), 0.4)
    # hammer
    save("hammer_swing", hp(noise(0.3), 800) * np.sin(np.linspace(0, np.pi, int(SR * 0.3))) ** 2, 0.55)
    save("hammer_hit", mix(tone(180, 0.4) * env(int(SR * 0.4), 0.001, 0.1, 4), lp(noise(0.3), 2000) * env(int(SR * 0.3), 0.001, 0.05), tone(520, 0.3, "tri") * env(int(SR * 0.3), 0.001, 0.08) * 0.4), 0.75)
    boing = sweep(180, 900, 0.5, "sine") * (1 + 0.5 * np.sin(2 * np.pi * 18 * t(0.5))) * env(int(SR * 0.5), 0.002, 0.4, 2)
    save("found", mix(tone(70, 0.3) * env(int(SR * 0.3), 0.001, 0.1, 4), at(boing, 0.04), at(mix(*(at(tone(f, 0.25, "square") * env(int(SR * 0.25), 0.001, 0.15) * 0.25, i * 0.08) for i, f in enumerate((784, 988, 1318)))), 0.25)), 0.8)
    save("pulse", mix(sweep(1400, 700, 0.9) * env(int(SR * 0.9), 0.002, 0.8, 2), at(sweep(1400, 700, 0.6) * env(int(SR * 0.6), 0.002, 0.5, 2) * 0.4, 0.2)), 0.6)
    save("ping", mix(tone(2093, 0.25) * env(int(SR * 0.25), 0.001, 0.2), tone(3136, 0.25) * env(int(SR * 0.25), 0.001, 0.1) * 0.4), 0.5)
    save("taunt", mix(*(at(sweep(f, f * 1.5, 0.12, "square") * env(int(SR * 0.12), 0.002, 0.08) * 0.4, i * 0.11) for i, f in enumerate((500, 700, 600, 900)))), 0.5)
    save("beep", tone(880, 0.12, "square") * env(int(SR * 0.12), 0.002, 0.1, 2), 0.35)
    save("go", mix(tone(1320, 0.5, "square") * env(int(SR * 0.5), 0.002, 0.4, 2), tone(660, 0.5, "square") * env(int(SR * 0.5), 0.002, 0.4, 2)), 0.45)
    save("chat", mix(tone(1500, 0.05, "tri") * env(int(SR * 0.05), 0.001, 0.02), at(tone(2000, 0.05, "tri") * env(int(SR * 0.05), 0.001, 0.02), 0.05)), 0.25)
    save("pickup", mix(*(at(tone(f, 0.15, "tri") * env(int(SR * 0.15), 0.001, 0.1), i * 0.05) for i, f in enumerate((523, 659, 784, 1046)))), 0.5)
    save("scream", mix(sweep(900, 1400, 0.45, "saw") * (1 + 0.3 * np.sin(2 * np.pi * 30 * t(0.45))) * env(int(SR * 0.45), 0.01, 0.4, 2) * 0.3,
                       sweep(600, 300, 0.45, "square") * env(int(SR * 0.45), 0.01, 0.3) * 0.15), 0.5)
    # jingles
    win = mix(*(at(tone(f, 0.45, "square") * env(int(SR * 0.45), 0.002, 0.3) * 0.3, i * 0.13) for i, f in enumerate((523, 659, 784, 1046, 1318))))
    save("win", lp(win, 5000), 0.7)
    lose = mix(*(at(tone(f, 0.6, "tri") * env(int(SR * 0.6), 0.002, 0.45) * 0.4, i * 0.22) for i, f in enumerate((392, 370, 349, 262))))
    save("lose", lose, 0.7)


# ---------------- music ----------------
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name, octave):
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octave + 1) - 69) / 12)


def kick(d=0.4):
    return sweep(140, 40, d) * env(int(SR * d), 0.001, 0.12, 3)


def snare(d=0.25):
    return mix(hp(noise(d), 1200) * env(int(SR * d), 0.001, 0.08, 3) * 0.7, tone(190, d) * env(int(SR * d), 0.001, 0.05) * 0.4)


def hat(d=0.06):
    return hp(noise(d), 6000) * env(int(SR * d), 0.0005, 0.02, 3) * 0.35


def song(bpm, bars, chords, lead_pattern, bass_shape, lead_shape, drums, dark=False):
    beat = 60.0 / bpm
    total = bars * 4 * beat
    out = np.zeros(int(SR * total) + SR)

    def put(x, time):
        s = int(time * SR)
        e = min(len(out), s + len(x))
        out[s:e] += x[: e - s]

    for bar in range(bars):
        root, quality = chords[bar % len(chords)]
        r = hz(root, 2)
        third = 3 if quality == "m" else 4
        bar_t = bar * 4 * beat
        # pad chord
        for semis in (0, third, 7, 12):
            f = hz(root, 3) * 2 ** (semis / 12)
            p = (tone(f, 4 * beat, "saw") + tone(f * 1.004, 4 * beat, "saw")) * env(int(SR * 4 * beat), 0.3, 4 * beat, 1.2)
            put(lp(p, 1200 if dark else 1800) * 0.05, bar_t)
        # bass
        for b8 in range(8):
            if bass_shape[b8] == ".":
                continue
            f = r * (2 if bass_shape[b8] == "o" else 1)
            put(lp(tone(f, beat * 0.5, "square"), 700) * env(int(SR * beat * 0.5), 0.003, beat * 0.4, 2) * 0.22, bar_t + b8 * beat / 2)
        # lead
        scale = [0, 2, 3, 5, 7, 8, 10] if quality == "m" else [0, 2, 4, 5, 7, 9, 11]
        for i, step in enumerate(lead_pattern[bar % len(lead_pattern)]):
            if step is None:
                continue
            semis = scale[step % 7] + 12 * (step // 7)
            f = hz(root, 4) * 2 ** (semis / 12)
            n = tone(f, beat * 0.5, lead_shape) * env(int(SR * beat * 0.5), 0.004, beat * 0.4, 2.5)
            put(n * 0.12, bar_t + i * beat / 2)
        # drums
        for b16 in range(16):
            tt = bar_t + b16 * beat / 4
            if drums["k"][b16] == "x":
                put(kick() * 0.5, tt)
            if drums["s"][b16] == "x":
                put(snare() * 0.35, tt)
            if drums["h"][b16] == "x":
                put(hat(), tt)
    return out[: int(SR * total)]


def music():
    menu = song(112, 16, [("C", ""), ("A", "m"), ("F", ""), ("G", "")],
                [[0, None, 2, 4, None, 4, 2, None], [5, None, 4, 2, None, 0, None, None], [3, None, 5, 7, None, 5, 3, None], [4, None, 2, None, 1, None, None, None]],
                "x.o.x.o.", "tri", {"k": "x...x...x...x...", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x."})
    save("music_menu", menu, 0.6)
    murder = song(96, 16, [("D", "m"), ("A#", ""), ("G", "m"), ("A", "")],
                  [[0, None, None, 2, None, None, 4, 3], [None, 2, None, None, 0, None, None, None], [4, None, 5, None, 4, 2, None, 0], [1, None, None, None, None, None, None, None]],
                  "x..xx..x", "square", {"k": "x.....x...x.....", "s": "....x.......x...", "h": "..x...x...x...x."}, dark=True)
    save("music_murder", murder, 0.55)
    cham = song(124, 16, [("F", ""), ("D", "m"), ("A#", ""), ("C", "")],
                [[0, 2, 4, None, 4, 2, 4, None], [7, None, 5, 4, None, 2, None, None], [3, 4, 5, None, 7, None, 5, 4], [2, None, 1, None, 0, None, None, None]],
                "xoxoxoxo", "tri", {"k": "x...x...x...x...", "s": "....x.......x..x", "h": "xxx.xxx.xxx.xxx."})
    save("music_chameleon", cham, 0.6)
    tense = song(140, 8, [("E", "m"), ("C", ""), ("E", "m"), ("D#", "")],
                 [[0, 0, 2, 0, 3, 0, 2, 0], [0, 0, 2, 0, 4, 0, 2, 0], [7, 0, 5, 0, 4, 0, 3, 0], [6, None, 6, None, 6, None, 6, None]],
                 "xxxxxxxx", "square", {"k": "x.x.x.x.x.x.x.x.", "s": "....x.......x.x.", "h": "xxxxxxxxxxxxxxxx"}, dark=True)
    save("music_hunt", tense, 0.6)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sfx()
    music()
    print("audio written to", os.path.abspath(OUT))
